// Time along the active growth cycle, and two independent warm footprints.
// XY is measured in card points. Z and W are the clear and wet radii.
uniform float phase;
uniform vec4 heat_a;
uniform vec4 heat_b;
uniform sampler2D crystal_map : filter_linear_mipmap, repeat_enable;

float eroded(vec2 p, vec4 warm, float rough) {
	if (warm.w < 0.1) { return 0.0; }
	float r = length(p - warm.xy) + rough;
	return 1.0 - smoothstep(warm.z, warm.w, r);
}

float ice_noise(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

float sparkle(float u) {
	float k = max(0.0, 1.0 - abs(u));
	return k * k * k;
}
