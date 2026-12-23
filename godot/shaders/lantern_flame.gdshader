shader_type spatial;
// The flame in the interface's lantern: a card facing us, a flat wick's flame — broad, soft at the edges, its lower part
// clear and blue, a tongue that wavers and now and then parts. Not added but laid over: its picture has a clear ground.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float level = 1.0;
uniform float lean = 0.0;

float h1(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float n1(float p) { float i = floor(p), f = fract(p); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);     // y: 0 at the wick, 1 at the tip
	float y = p.y - 0.06;
	float t = TIME;
	p.x -= (lean + (n1(t * 2.1 - y * 1.6) - 0.5) * 0.44 + (n1(t * 6.3 - y * 4.0) - 0.5) * 0.16) * y * y;
	float top = 0.70 + 0.16 * level + 0.05 * (n1(t * 4.7) - 0.5);
	float h = clamp(y / top, 0.0, 1.0);
	// the outline: up from the wick's width, widest at a third, drawn to a point
	float w = mix(0.20, 0.36, smoothstep(0.0, 0.30, h)) * pow(1.0 - h * h, 0.9) * (1.0 - 0.35 * smoothstep(0.45, 1.0, h));
	w *= 1.0 + 0.10 * (n1(y * 6.0 - t * 5.0) - 0.5);
	float d = (w - abs(p.x)) / 0.36;                  // 0 on the edge, 1 deep inside
	float body = smoothstep(-0.10, 0.22, d) * smoothstep(-0.01, 0.03, y) * smoothstep(1.0, 0.94, h);
	float deep = smoothstep(0.18, 0.62, d + 0.14 * (1.0 - h));
	vec3 c = mix(vec3(0.95, 0.24, 0.02), vec3(1.0, 0.56, 0.12), smoothstep(-0.05, 0.30, d));
	c = mix(c, vec3(1.0, 0.84, 0.46), smoothstep(0.10, 0.42, d));
	c = mix(c, vec3(1.0, 0.97, 0.84), deep * smoothstep(0.08, 0.30, h));
	// the clear blue foot, the dark cone round the wick
	float foot = smoothstep(0.20, 0.02, h);
	c = mix(c, vec3(0.20, 0.26, 0.72), foot * 0.6);
	float cone = smoothstep(0.24, 0.0, h) * smoothstep(0.30, 0.75, d);
	float a = body * mix(1.0, 0.80, foot) * (1.0 - 0.25 * cone);
	c = mix(c, vec3(0.62, 0.26, 0.07), cone * 0.6);
	// the wick itself, its edge alive
	float wick = smoothstep(0.03, 0.0, abs(p.x) - 0.15) * smoothstep(0.075, 0.055, p.y);
	float ember = wick * smoothstep(0.035, 0.065, p.y);
	c = mix(c, mix(vec3(0.03, 0.02, 0.015), vec3(1.0, 0.36, 0.06), ember), wick);
	a = max(a, wick);
	// air glowing round it
	float air = exp(-max(-d, 0.0) * 3.4) * smoothstep(1.25, 0.2, h) * smoothstep(-0.06, 0.12, y) * 0.26 * level;
	air *= smoothstep(1.0, 0.7, abs(UV.x * 2.0 - 1.0));
	c = mix(vec3(1.0, 0.50, 0.14), c, clamp(a / max(a + air, 0.001), 0.0, 1.0));
	ALBEDO = c * (0.95 + 0.35 * level);
	ALPHA = clamp(a + air * (1.0 - a), 0.0, 1.0);
}
