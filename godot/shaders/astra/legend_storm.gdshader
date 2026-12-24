shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, skip_vertex_transform;

// An emissive spine in the body of the crystal. The mesh contains centre
// lines in specimen space. Expand across the camera at the last moment.
uniform float extent = 1.0;
uniform float charge = 0.2;
uniform float clock_s = 0.0;
// The colour of the lightning (CardLightning.TONES); the defaults are the blue one.
uniform vec3 tone_deep = vec3(0.028, 0.002, 0.55);
uniform vec3 tone_mid = vec3(0.04, 0.50, 1.0);
uniform vec3 tone_core = vec3(0.85, 1.0, 1.0);
uniform vec3 tone_glow = vec3(0.46, 0.89, 1.0);
varying float flicker;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 tangent = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	vec2 side = normalize(vec2(tangent.y + 0.00001, -tangent.x));
	float size = extent * length(MODELVIEW_MATRIX[0].xyz);
	float id = UV2.y;
	float phase = clock_s * 8.5 + id * 1.74;
	float arc = sin(UV.y * PI);
	float shift = sin(phase + UV.y * 17.0) + 0.6 * cos(phase * 2.71 - UV.y * 41.0);
	// Groups of filaments take turns. The crown and root stay pinned.
	shift += 0.82 * sin(floor(clock_s * 4.5) * 2.17 + UV.y * 21.0 + id);
	flicker = 0.84 + 0.16 * cos(phase * 2.91 + UV.y * 6.0);
	if (id > 0.5) {
		flicker *= 0.39 + 0.61 * smoothstep(-0.74, 0.41, sin(id * 1.65 + clock_s * 3.9));
	}
	at.xy += size * side * (0.008 * arc * shift + UV.x * (0.023 + 0.024 * charge) * UV2.x);
	VERTEX = at;
}

void fragment() {
	float r = abs(UV.x);
	if (r > 0.985) { discard; }
	float arc = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.88, 1.0, UV.y));
	float runner = 1.0 - smoothstep(0.0, 0.29, abs(UV.y - (fract(clock_s * 0.87 + UV2.y * 0.132) * 1.4 - 0.2)));
	float core = 1.0 - smoothstep(0.026, 0.14, r);
	float haze = exp2(-5.4 * r);
	float power = (0.52 + 0.54 * charge + runner * 0.42) * flicker;
	vec3 blue = mix(tone_deep, tone_mid, haze * haze);
	ALBEDO = mix(blue, tone_core, core);
	EMISSION = power * (blue * haze + tone_glow * (0.52 * core + runner * 0.47));
	ALPHA = arc * min(1.0, (1.48 * haze + 0.38 * core) * power);
}
