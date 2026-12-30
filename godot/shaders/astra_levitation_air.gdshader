shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint;
uniform vec2 window_size;
uniform vec2 foot;
uniform float span;
uniform float lift;
uniform float time;
uniform float density;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 k = fract(p);
	k *= k * (3.0 - 2.0 * k);
	return mix(mix(grain(cell), grain(cell + vec2(1,0)), k.x),
		mix(grain(cell + vec2(0,1)), grain(cell + 1.0), k.x), k.y);
}

float soft(vec2 p) { return exp(-dot(p,p)); }

void fragment() {
	vec2 p = (SCREEN_UV - vec2(0.5, 0.51)) * window_size;
	vec2 floor_p = SCREEN_UV * window_size - foot;
	vec2 drift = vec2(15.0 * sin(time * 0.4), time * 6.0);
	float veil = cloud((p + drift) * vec2(0.017, 0.023));
	float dust = cloud((p - drift) * vec2(0.034, 0.046) + veil * 1.7);
	float air = soft((p + vec2(13.0,-11.0)) / vec2(144.0,195.0));
	vec3 dye = mix(vec3(0.85, 0.72, 0.64), tint, 0.76);
	vec3 sky = vec3(0.003,0.003,0.005);
	sky += dye * (0.039 + 0.065 * lift) * air * (0.71 + 0.41 * veil + 0.18 * dust);
	vec2 floor_uv = vec2(floor_p.x, floor_p.y - floor_p.x * 0.027);
	float haze = soft((floor_uv + vec2(11.0,31.0)) / vec2(116.0, 63.0));
	float grit = grain(floor(SCREEN_UV * window_size * 1.45));
	float surface = soft(floor_uv / vec2(164.0, 35.0));
	vec3 reflected = mix(dye, vec3(1.0,0.78,0.51), 0.40);
	sky += reflected * surface * (0.018 + 0.018 * grit * grit + 0.024 * dust);
	sky += reflected * haze * lift * (0.035 + 0.092 * dust * veil);
	// A contact patch softens, widens and shifts away from the key.
	vec2 shadow = floor_uv - vec2(lift * 9.0, 0.0);
	shadow.y += 1.8 * (dust - 0.5);
	float penumbra = soft(shadow / vec2(span * (0.78 + 0.35 * lift), 8.0 + 10.0 * lift));
	float contact = soft(floor_uv / vec2(span * 0.6, 3.2 + 3.0 * lift));
	sky *= (1.0 - penumbra * (0.91 - 0.21 * lift)) * (1.0 - contact * 0.94 * (1.0 - lift));
	ALBEDO = sky;
	ALPHA = density;
}
