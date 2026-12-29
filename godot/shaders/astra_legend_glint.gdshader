shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, fog_disabled;

// Most Astra minerals are unshaded. An additive pass on the existing faces
// lets the source illuminate them without replacing the optical material.
uniform vec3 light_view;
uniform vec3 tint = vec3(0.06, 0.54, 1.0);
uniform float span = 1.0;
uniform float energy = 0.0;

void vertex() {
	VERTEX += NORMAL * (0.00045 * span / max(length(MODEL_MATRIX[0].xyz), 0.0001));
}

void fragment() {
	vec3 delta = (light_view - VERTEX) / max(span, 0.0001);
	float r2 = dot(delta, delta);
	if (energy <= 0.0 || r2 >= 0.49) { discard; }
	vec3 ray = delta * inversesqrt(max(0.0001, r2));
	float incidence = dot(NORMAL, ray);
	float facing = max(incidence, 0.0) + 0.27 * max(-incidence, 0.0);
	float glint = pow(max(0.0, dot(reflect(-ray, NORMAL), VIEW)), 13.0);
	float attenuation = (1.0 - smoothstep(0.22, 0.49, r2)) / (1.0 + 14.0 * r2);
	ALBEDO = tint;
	EMISSION = mix(tint, vec3(1.0), 0.49) * glint;
	ALPHA = clamp(energy * attenuation * (0.16 + 0.76 * facing + 0.86 * glint), 0.0, 0.93);
}
