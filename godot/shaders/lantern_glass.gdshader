shader_type spatial;
// The lantern's globe: hardly there face on, gathering the flame's warmth and a pale edge where it turns away; one long
// light of the window down its left side.
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float level = 1.0;
varying vec3 v_p;
void vertex() { v_p = VERTEX; }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec3 n = normalize(NORMAL);
	float streak = smoothstep(0.10, 0.0, abs(n.x + 0.62)) * smoothstep(0.95, 0.6, abs(n.y) + 0.45);
	float edge = f * f * f;
	vec3 warm = mix(vec3(1.0, 0.56, 0.20), vec3(1.0, 0.80, 0.50), f);
	ALBEDO = mix(warm * (0.5 + 0.6 * level), vec3(1.0, 0.95, 0.86), clamp(streak + edge * 0.4, 0.0, 1.0));
	ALPHA = clamp(0.15 * level + 0.42 * edge + 0.5 * streak, 0.0, 0.8);
}
