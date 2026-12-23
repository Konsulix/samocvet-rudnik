shader_type spatial;
// The flame in the interface's lantern: a card facing us. Drawn over what is behind, not added: its picture has a clear ground.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float level = 1.0;
uniform float lean = 0.0;

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);     // y: 0 at the wick, 1 at the tip
	p.x -= (lean + 0.10 * sin(TIME * 5.3 + p.y * 3.0) + 0.05 * sin(TIME * 11.7 - p.y * 5.0)) * p.y * p.y;
	float h = p.y / (0.80 + 0.16 * level);
	float w = 0.52 * sqrt(clamp(h * 3.2, 0.0, 1.0)) * pow(clamp(1.0 - h, 0.0, 1.0), 0.75);
	float d = (w - abs(p.x)) / 0.52;
	float body = smoothstep(0.0, 0.16, d) * smoothstep(0.0, 0.05, h);
	float core = smoothstep(0.12, 0.62, d) * smoothstep(1.0, 0.35, h);
	vec3 c = mix(vec3(1.0, 0.30, 0.03), vec3(1.0, 0.68, 0.20), smoothstep(0.0, 0.45, d));
	c = mix(c, vec3(1.0, 0.93, 0.72), core);
	c = mix(vec3(0.16, 0.24, 0.62), c, smoothstep(0.02, 0.20, h));
	ALBEDO = c * (0.9 + 0.7 * level);
	ALPHA = body * (0.82 + 0.18 * level);
}
