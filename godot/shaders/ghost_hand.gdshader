shader_type spatial;
// The ghost hand turning the lapidary's crank (Lapidary): a pale cold glow, bright at its edges (fresnel), faint in the
// middle, its light breathing and a slow mist drifting through it.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.62, 0.85, 1.0);
uniform float power = 1.4;
varying vec3 v_p;

float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_p = VERTEX;
}

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float mist = n3(v_p * 9.0 + vec3(0.0, TIME * 0.6, 0.0));
	float breathe = 0.85 + 0.15 * sin(TIME * 2.1);
	// the forearm fades out away from the hand (its origin is the grip)
	float fade = smoothstep(0.42, 0.12, length(v_p));
	// (mixed, not added: over the transparent 3D layer an added glow would leave the empty wall black)
	float k = clamp((0.05 + 1.1 * f + 0.1 * mist) * breathe * fade * power, 0.0, 1.0);
	ALBEDO = mix(tint, vec3(0.92, 0.97, 1.0), f);
	ALPHA = k * 0.85;
}
