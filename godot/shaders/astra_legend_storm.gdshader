shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, skip_vertex_transform;

// An emissive spine in the body of the crystal. The mesh contains centre
// lines in specimen space. Expand across the camera at the last moment.
uniform float extent = 1.0;
uniform float charge = 0.2;
uniform float clock_s = 0.0;
uniform float front = -1.0;
// The colour of the lightning (CardLightning.TONES); the defaults are the blue one.
uniform vec3 tone_deep = vec3(0.028, 0.002, 0.55);
uniform vec3 tone_mid = vec3(0.04, 0.50, 1.0);
uniform vec3 tone_core = vec3(0.85, 1.0, 1.0);
uniform vec3 tone_glow = vec3(0.46, 0.89, 1.0);
uniform sampler2D strands : filter_linear, repeat_disable;
varying float intensity;
varying float lane;
varying float current_k;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 tangent = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	vec2 side = vec2(tangent.y, -tangent.x) / max(length(tangent), 0.0001);
	float size = extent * length(MODELVIEW_MATRIX[0].xyz);
	float id = UV2.y;
	float branch = mod(id, 16.0);
	float route = floor(id / 16.0);
	float phase = clock_s * 0.73 + 0.19 * sin(clock_s * 2.4);
	float swap = smoothstep(0.82, 1.0, fract(phase));
	current_k = mix(1.0 - step(0.5, abs(route - mod(floor(phase), 3.0))),
		1.0 - step(0.5, abs(route - mod(floor(phase) + 1.0, 3.0))), swap);
	float frame = floor(clock_s * 12.0 + id * 1.71);
	lane = (1.0 + mod(id * 7.0 + floor(frame * 0.35) * 4.0, 15.0)) / 16.0;
	float spark = fract(frame * 0.618 + id * 0.821);
	float fork = step(0.5, branch);
	float taper = 1.0 - fork * smoothstep(0.36, 1.0, UV.y);
	float feed = mix(1.0, 0.2 + 0.8 * smoothstep(0.31, 0.94, spark + charge * 0.41), fork);
	float u = mix(UV.y, UV2.x, fork);
	float wave = 1.0 - smoothstep(0.0, 0.24, abs(u - front));
	intensity = (0.77 + 0.77 * charge + 0.86 * wave) * (0.83 + 0.21 * spark);
	current_k *= feed * taper;
	float end_k = smoothstep(0.0, 0.083, min(UV.y, 1.0 - UV.y));
	float width = (0.021 + 0.008 * charge + 0.004 * wave) * mix(0.14 + 0.86 * end_k, 0.49, fork);
	at.xy += size * side * UV.x * width * (0.59 + 0.41 * taper);
	VERTEX = at;
}

void fragment() {
	float r = abs(UV.x);
	if (r > 0.99 || current_k < 0.015) { discard; }
	float fil = texture(strands, vec2(lane + UV.x * (0.47 / 16.0), 0.06 + UV.y * 0.87)).a;
	// A continuous hot thread inside a saturated sheath. The sheath takes
	// some of the face colour away even on a clear, sunlit crystal.
	float wire = max(1.0 - smoothstep(0.032, 0.18, r), smoothstep(0.41, 0.92, fil));
	float corona = exp2(-5.3 * r);
	float sheath = exp2(-2.7 * r) * (1.0 - smoothstep(0.74, 1.0, r));
	vec3 body = mix(tone_deep, tone_mid, min(1.0, corona * 1.65 + 0.46 * fil));
	ALBEDO = mix(body, tone_core, wire);
	EMISSION = intensity * (tone_glow * wire * 1.55 + body * (0.67 * corona + 0.43 * fil));
	ALPHA = current_k * min(1.0, wire + sheath * (0.89 + 0.43 * intensity) + fil * 0.69);
}
