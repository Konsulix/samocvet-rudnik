shader_type canvas_item;
render_mode blend_add;
// (11.12) The awakened trilobite's card: its deep-sea glow on the brass frame — a row of tiny cold photophores down
// the middle of the frame's band, lit by waves running round the card, as the light runs down the rings of the
// trilobite in the stone.
uniform vec2 size = vec2(360.0, 600.0);
uniform float r = 19.5;          // the card's corner
uniform float inset = 3.6;       // the middle of the brass band, in from the card's edge
uniform float now = 0.0;
uniform vec3 col : source_color = vec3(0.3, 0.9, 0.8);

float h1(float x) { return fract(sin(x * 91.7) * 43758.5); }

void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	vec2 hs = c - vec2(inset);
	float rr = max(r - inset, 1.0);
	vec2 q = p - c;
	vec2 a = abs(q) - (hs - vec2(rr));
	float d = length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - rr;
	float glow = 0.0;
	if (abs(d) < 8.0) {
		// how far round the band (clockwise from the top middle), its true length
		float lx = hs.x - rr, ly = hs.y - rr, arc = rr * 1.5707963;
		float s;
		vec2 aq = abs(q);
		float L = 4.0 * (lx + ly + arc);
		// a quarter (the top right), then mirrored round
		float sq;
		if (aq.x <= lx) sq = aq.x;
		else if (aq.y <= ly) sq = lx + arc + (ly - aq.y);
		else sq = lx + atan(aq.x - lx, aq.y - ly) * rr;
		float Q = lx + ly + arc;
		if (q.x >= 0.0 && q.y < 0.0) s = sq;
		else if (q.x >= 0.0) s = 2.0 * Q - sq;
		else if (q.y >= 0.0) s = 2.0 * Q + sq;
		else s = 4.0 * Q - sq;
		float sp = 9.0;
		float idx = floor(s / sp);
		float off = s - (idx + 0.5) * sp;
		float dot_r = length(vec2(off, d));
		float on = 0.35 + 0.65 * h1(idx);
		// two waves running round, the other way slower
		float w = pow(0.5 + 0.5 * sin((s - now * 70.0) / 38.0), 8.0) + 0.6 * pow(0.5 + 0.5 * sin((s + now * 33.0) / 61.0 + 1.3), 10.0);
		float lit = on * (0.12 + 1.2 * w) * (0.85 + 0.15 * sin(now * 3.0 + idx));
		glow = lit * ((1.0 - smoothstep(0.6, 1.5, dot_r)) * 1.0 + exp(-dot_r * dot_r / 18.0) * 0.45);
	}
	COLOR = vec4(col * glow, 1.0);
}
