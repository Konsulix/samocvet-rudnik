shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, fog_disabled;

// Most Astra minerals are unshaded. An additive pass on the existing faces
// lets the source illuminate them without replacing the optical material.
uniform vec3 light_view;
uniform vec3 tint = vec3(0.06, 0.54, 1.0);
uniform float span = 1.0;
uniform float energy = 0.0;
uniform vec3 lower_view;
uniform float lower_energy = 0.0;

void vertex() {
	VERTEX += NORMAL * (0.00045 * span / max(length(MODEL_MATRIX[0].xyz), 0.0001));
}

// Opposite faces can light up at the same time. The two contacts
// share this one pass and never replace the stone's optical material.
vec2 reflection(vec3 delta, vec3 norm, vec3 eye) {
	float r2 = dot(delta, delta);
	if (r2 >= 0.49) { return vec2(0.0); }
	vec3 ray = delta * inversesqrt(max(0.0001, r2));
	float incidence = dot(norm, ray);
	float facing = max(incidence, 0.0) + 0.24 * max(-incidence, 0.0);
	float glint = pow(max(0.0, dot(reflect(-ray, norm), eye)), 14.0);
	float attenuation = (1.0 - smoothstep(0.21, 0.49, r2)) / (1.0 + 14.0 * r2);
	return vec2(0.16 + 0.79 * facing, glint) * attenuation;
}

void fragment() {
	vec2 top = reflection((light_view - VERTEX) / max(span, 0.0001), NORMAL, VIEW) * energy;
	vec2 base = reflection((lower_view - VERTEX) / max(span, 0.0001), NORMAL, VIEW) * lower_energy;
	vec2 light = top + base;
	if (light.x < 0.002) { discard; }
	ALBEDO = tint * light.x;
	EMISSION = mix(tint, vec3(1.0), 0.67) * light.y * 1.41;
	ALPHA = 1.0;
}
