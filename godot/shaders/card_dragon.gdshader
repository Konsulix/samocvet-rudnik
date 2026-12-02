shader_type canvas_item;
// The dragon fire's card (CardDragon; the ammonite's legend). Something large lies behind the card.
// `part` 1 — under the info panel's words, over its slate: now and then a long scaled body slides by under the slate,
// head first — a dark round back, its scales the ammonite's own ammolite (col_a / col_b: its fire), lit from between
// like embers, a wave of light running down it. Its place comes from the script: `head` (the snout's x, card points),
// `dirx` the way it goes, `by` its line, `bw` its half width, `blen` its length.
// `part` 0 — over the card: its breath, a jet of flame out along the brass ribbon between the stone and the panel
// (from `bx0` the way `bdir`, `bfront` points long so far, `bpow` strong), and the brass it passed left glowing
// (`heat`, over `breach` points), cooling from yellow through orange to a dull red.
// (COLOR comes in already multiplied by the texture: written whole here.)

uniform int part = 1;
uniform vec2 card = vec2(360.0, 640.0);
uniform float frame_in = 7.0;
uniform float frame_r = 19.5;
uniform float win_r = 15.0;
uniform float rim_top = 400.0;
uniform float rim_bot = 406.0;
uniform float rim_l = 30.0;
uniform float rim_r = 330.0;
uniform float seed = 0.0;
uniform vec3 col_a = vec3(1.0, 0.28, 0.05);
uniform vec3 col_b = vec3(1.0, 0.7, 0.1);
uniform float k = 1.0;
uniform float t = 0.0;
// the body
uniform float head = -100.0;
uniform float dirx = 1.0;
uniform float by = 500.0;
uniform float amp = 12.0;
uniform float bw = 40.0;
uniform float blen = 520.0;
uniform float wake = 0.0;             // stirred (a tap): its embers flare
// the breath
uniform float bx0 = 0.0;
uniform float bdir = 1.0;
uniform float bfront = 0.0;
uniform float bpow = 0.0;
uniform float heat = 0.0;
uniform float breach = 200.0;

float sd_win(vec2 p, vec2 card_sz, float inset, float r) {
	vec2 q = abs(p - card_sz * 0.5) - (card_sz * 0.5 - inset) + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
// (the corners hashed as whole numbers: in float a cell's «i + 1» and its neighbour's «i» may round apart — 22.11)
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 1.9) * 0.15;
}

const float R = 0.74;
// the scale lying on top at q (rows staggered, each a disc lapping the one tailward of it — tailward is +x): its
// middle in `c`, 1 where there is one
float scale_at(vec2 q, out vec2 c) {
	float best = 1e9;
	c = vec2(0.0);
	float found = 0.0;
	for (int g = 0; g < 2; g++) {
		vec2 off = g == 0 ? vec2(0.0) : vec2(0.5);
		vec2 base = floor(q - off) + off + 0.5;
		for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
			vec2 ce = base + vec2(float(i), float(j));
			vec2 d = q - ce;
			// (a little longer than wide, its free end rounder)
			if (length(d * vec2(0.86, 1.0)) < R && ce.x < best) { best = ce.x; c = ce; found = 1.0; }
		}
	}
	return found;
}

void fragment() {
	vec2 p = UV * card;
	if (part == 1) {
		float inside = step(rim_bot, p.y) * smoothstep(0.0, 2.5, -sd_win(p, card, frame_in, win_r));
		// how far behind the snout, along the body
		float s = (head - p.x) * dirx;
		float cy = by + amp * sin(p.x / 95.0 + seed) + amp * 0.4 * sin(p.x / 41.0 + seed * 2.3);
		// its outline: a blunt snout, a neck, the thick of it, a long tail thinning away
		float prof = smoothstep(-2.0, 30.0, s) * (0.6 + 0.4 * smoothstep(34.0, 130.0, s)) * (1.0 - smoothstep(blen * 0.5, blen, s));
		float hw = bw * prof;
		float v = (p.y - cy) / max(hw, 0.5);
		if (inside <= 0.0 || s < -2.0 || s > blen || abs(v) >= 1.0 || k <= 0.0) {
			COLOR = vec4(0.0);
		} else {
			float up = sqrt(1.0 - v * v);            // the round of its back
			// the scales lie on that round: smaller toward its edges, as they turn away
			float sz = 11.5;
			vec2 q = vec2(s / sz, asin(v) * hw / (sz * 0.92));
			vec2 ce;
			float is = scale_at(q, ce);
			vec2 d = q - ce;
			float r = h2(ce + seed);
			float edge = R - length(d * vec2(0.86, 1.0));         // 0 at the scale's rim
			// between the scales, and under each one's free end: the fire inside shows
			// (only round a scale's free end, a crescent: lit all round, the body read as a honeycomb net)
			float gap = (1.0 - smoothstep(0.0, 0.13, edge)) * smoothstep(-0.25, 0.3, d.x) * is + (1.0 - is);
			// the scale's face: a keel down its middle, lighter toward its free end, each a little its own
			float keel = exp(-d.y * d.y * 40.0) * 0.5;
			float face = (0.35 + 0.65 * smoothstep(-0.6, 0.7, d.x) + keel) * (0.7 + 0.6 * r) * is;
			// light from above on the round back, a soft sheen along it
			float lit = 0.18 + 0.82 * smoothstep(0.75, -0.75, v) * up;
			float sheen = exp(-pow((v + 0.42) * 3.2, 2.0));
			// the wave of light running down the body, tailward; every scale a little out of step
			float wave = pow(0.5 + 0.5 * sin(s / 52.0 - t * 2.4 + r * 1.6), 5.0);
			// (banked low between the waves, patchy: embers, not a neon sign)
			float ember = (0.1 + 0.9 * wave) * (0.45 + 0.55 * vn(vec2(s, p.y) / 26.0 + seed)) + wake * 0.8;
			// ammolite: the colour shifts scale to scale and across the back
			vec3 fire = mix(col_a, col_b, clamp(0.5 + (r - 0.5) * 1.3 + v * 0.35 + 0.25 * sin(s / 70.0 + seed), 0.0, 1.0));
			vec3 hot = mix(fire, vec3(1.0, 0.92, 0.75), 0.35 * wave);
			// a thin shadow under each scale's free end: they lie one on another
			float under = 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.3, edge)) * smoothstep(-0.1, 0.4, d.x);
			vec3 body = vec3(0.01, 0.01, 0.014) + fire * fire * face * (0.07 + 0.42 * sheen + 0.2 * wave) * lit * under;
			vec3 col = body + hot * gap * ember * (0.55 + 0.45 * up) * 1.1;
			// it melts into the slate at its edges, at the snout and down the tail
			float soft = smoothstep(0.0, 0.5, up) * smoothstep(-2.0, 14.0, s) * (1.0 - smoothstep(blen * 0.72, blen, s));
			float a = clamp(0.74 + gap * ember * 0.3 + face * sheen * 0.2, 0.0, 0.97) * soft * inside * k;
			COLOR = vec4(col, a);
		}
	} else {
		vec2 cq = abs(p - card * 0.5) - card * 0.5 + frame_r;
		float e = -(length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - frame_r);
		float yc = (rim_top + rim_bot) * 0.5;
		float d = (p.x - bx0) * bdir;                 // along the breath
		vec3 L = vec3(0.0);
		if (bpow > 0.0 && d > -6.0 && d < bfront + 30.0) {
			float u = clamp(d / max(1.0, breach), 0.0, 1.0);
			// it widens as it goes and rolls upward (heat rises), its tip torn
			float th = (9.0 + 34.0 * smoothstep(0.0, 0.6, u)) * (0.65 + 0.35 * bpow);
			float yy = p.y - (yc - th * 0.42 * u);
			float side = yy < 0.0 ? 1.0 : 2.3;        // (more of it above the ribbon than below: the words stay clear)
			float n = fbm(vec2(d / 34.0 - t * 4.2, yy / 15.0 + seed)) * 0.65 + vn(vec2(d / 11.0 - t * 9.0, yy / 6.0)) * 0.35;
			float f = 1.0 - abs(yy) * side / th + (n - 0.5) * 1.35;
			float tip = smoothstep(bfront + 26.0 * (n - 0.3), bfront - 70.0, d) * smoothstep(-6.0, 6.0, d);
			float flame = smoothstep(0.0, 0.55, f) * tip * bpow;
			float core = smoothstep(0.55, 1.15, f) * tip * bpow;
			vec3 fc = mix(col_a * col_a * 0.7, mix(col_a, col_b, 0.55), smoothstep(0.1, 0.7, f));
			fc = mix(fc, vec3(1.0, 0.97, 0.86), core * (1.0 - 0.6 * u));
			L += fc * flame * 1.25;
		}
		// the brass it passed: the ribbon, and the frame beside the ribbon's ends, glowing — patchy, cooling
		if (heat > 0.0) {
			float ribbon = (1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.5 + 1.5, abs(p.y - yc)))
				* step(rim_l - 24.0, p.x) * step(p.x, rim_r + 24.0);
			float brass = smoothstep(1.0, 2.0, e) * smoothstep(-0.9, 0.3, sd_win(p, card, frame_in, win_r))
				* exp(-abs(p.y - yc) / 70.0);
			float reach = smoothstep(breach + 30.0, breach * 0.55, d) * step(-30.0, d);
			float hk = heat * reach * (0.55 + 0.45 * vn(p / 9.0 + seed)) * max(ribbon, brass * 0.8);
			// (hot metal's own colours, whatever the fire's: yellow-white, orange, a dull red at the last)
			vec3 hc = mix(vec3(0.55, 0.04, 0.0), mix(vec3(1.0, 0.32, 0.03), vec3(1.0, 0.85, 0.5), smoothstep(0.6, 1.0, hk)), smoothstep(0.1, 0.6, hk));
			L += hc * smoothstep(0.02, 0.5, hk) * 0.95;
		}
		L *= k;
		// (one shader, the usual blending: the light's strength is its alpha)
		float la = clamp(max(L.r, max(L.g, L.b)), 0.0, 1.0);
		COLOR = vec4(L / max(la, 0.0001), la);
	}
}
