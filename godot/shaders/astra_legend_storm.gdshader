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

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 tangent = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	vec2 side = vec2(tangent.y, -tangent.x) / max(length(tangent), 0.0001);
	float size = extent * length(MODELVIEW_MATRIX[0].xyz);
	float id = UV2.y;
	// Each vein can kindle independently during the quiet part of a cycle.
	float frame = floor(clock_s * 9.0 + id * 1.71);
	lane = (1.0 + mod(id * 7.0 + floor(frame * 0.35) * 4.0, 15.0)) / 16.0;
	float spark = fract(frame * 0.618 + id * 0.821);
	float taper = id < 0.5 ? 1.0 : 1.0 - smoothstep(0.50, 1.0, UV.y);
	float feed = id < 0.5 ? 1.0 : (0.12 + 0.88 * smoothstep(0.42, 0.93, spark + charge * 0.47)) * taper;
	// The pulse runs from the foot into the tip, then back down
	// towards the base when the divider catches the discharge.
	float wave = 1.0 - smoothstep(0.0, 0.27, abs(UV.y - front));
	intensity = (0.20 + 0.98 * charge + 0.87 * wave) * (0.76 + 0.24 * spark) * feed;
	at.xy += size * side * UV.x * (0.016 + 0.009 * charge) * UV2.x * (0.52 + 0.48 * taper);
	VERTEX = at;
}

void fragment() {
	float r = abs(UV.x);
	if (r > 0.98 || intensity < 0.035) { discard; }
	float fil = texture(strands, vec2(lane + UV.x * (0.47 / 16.0), 0.06 + UV.y * 0.87)).a;
	float wire = smoothstep(0.45, 0.95, fil);
	float halo = exp2(-4.6 * r);
	float fade = smoothstep(0.0, 0.06, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	vec3 body = mix(tone_deep, tone_mid, clamp(halo * 0.7 + fil, 0.0, 1.0));
	ALBEDO = mix(body, tone_core, wire);
	EMISSION = intensity * (tone_glow * (0.66 * wire) + body * (0.58 * halo + 0.47 * fil));
	ALPHA = fade * min(1.0, intensity * (1.65 * fil * fil + 0.36 * halo));
}
