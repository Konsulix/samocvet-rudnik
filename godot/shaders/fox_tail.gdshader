shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A kitsune's tail of cold fire (SpecBeastFx.Wisps): a ribbon from the back of the fox's head of light to a fire at
// its tip. UV.x across it, UV.y along (0 where it leaves the head, 1 the tip). Flame running up it toward the tip,
// its edges licking, a pale heart down its middle, the tip breaking into tongues.

uniform vec3 col = vec3(0.1, 0.5, 1.0);
uniform float k = 1.0;               // how much of it there is (it grows out, and draws back)
uniform float seed = 0.0;

float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 1.9) * 0.15;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y;
	// the fire streams toward the tip
	float n = fbm(vec2(x * 1.5 + seed, v * 4.5 - TIME * 1.9 + seed));
	float n2 = vn(vec2(x * 3.5 + seed * 2.0, v * 11.0 - TIME * 4.2));
	// it grows out from the head: only so much of its length is there yet
	float grown = smoothstep(k * 1.15, k * 1.15 - 0.3, v);
	// the licking edge, wilder toward the tip
	float edge = 1.0 - abs(x) - (n - 0.5) * 1.1 * (0.35 + v) - (n2 - 0.5) * 0.4;
	float body = smoothstep(0.05, 0.4, edge);
	float core = smoothstep(0.6, 1.1, edge + (n - 0.5) * 0.3);
	float tip = smoothstep(1.0, 0.7, v + (n - 0.5) * 0.4);
	float base = smoothstep(0.0, 0.1, v);
	// (deep at its edge, the colour itself through most of it, pale only in the heart)
	vec3 c = mix(col * col * 1.2, mix(col, vec3(1.0), 0.55), core) * (0.55 + 0.45 * body);
	float a = body * tip * base * grown * (0.6 + 0.4 * n2) * smoothstep(0.0, 0.25, k);
	// (the light's strength in ALPHA: added with an alpha of 1 it squares off on the see-through thumbnails — 26.11)
	vec3 L = c * a * 0.5;
	float la = clamp(max(L.r, max(L.g, L.b)), 0.0, 1.0);
	ALBEDO = L / max(la, 0.0001);
	ALPHA = la;
}
