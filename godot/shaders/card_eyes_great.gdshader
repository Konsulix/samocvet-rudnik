shader_type canvas_item;
// (11.12) The watching eyes' great eye (CardEyes): the card itself is its lids. A red crack runs across the card where
// the stone's window meets the panel; the card splits along it — all above pushed up as an upper lid, all below down as
// a lower one (the card as it is on the screen, read under this rect and moved), their torn edges flesh and brass — and
// in the gap, the eye: the whole width of the card. Over everything (after a BackBufferCopy); lengths in card points.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 card = vec2(360.0, 640.0);
uniform float pad = 20.0;
uniform float pt_px = 1.0;          // screen pixels a card point
uniform float split = 400.0;        // where it opens, y
uniform float crack = 0.0;          // the crack across, 0..1 (how far it has run from the left)
uniform float open = 0.0;           // the lids apart, 0..1
uniform float hmax = 140.0;         // the opening's half-height, open
uniform vec2 look = vec2(0.0);      // the iris, -1..1
uniform float dil = 1.0;
uniform float focus = 1.0;          // 0: milky, unseeing .. 1: sharp
uniform float strain = 0.0;         // the stare held: veins swell, it waters, trembles
uniform float flinch = 0.0;         // poked: a red flush
uniform vec3 iris = vec3(1.0, 0.3, 0.1);
uniform float glow = 1.0;
uniform int pupil = 0;
uniform int bird = 0;
uniform float dark = 0.0;           // the card darkened round it
uniform float t = 0.0;

float h21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 2.1) * 0.15;
}

// the opening's half-height at x: an almond across the card, its corners at the card's sides; ragged
float half_h(float x) {
	float u = clamp((x - card.x * 0.5) / (card.x * 0.52), -1.0, 1.0);
	float h = hmax * pow(max(1.0 - u * u, 0.0), 0.7) * open;
	return max(h + (vn(vec2(x * 0.12, 3.0)) - 0.5) * 5.0 * open, 0.0);
}

void fragment() {
	vec2 p = UV * (card + 2.0 * pad) - pad;
	bool on_card = p.x >= 0.0 && p.x <= card.x && p.y >= 0.0 && p.y <= card.y;
	vec4 outc = vec4(0.0);
	float hh = half_h(p.x);
	float dy = p.y - split;
	// the lids: the card above pushed up, below pushed down — read from where it was
	if (on_card && open > 0.0 && abs(dy) > hh) {
		float shift = dy < 0.0 ? hh : -hh;
		vec3 c = textureLod(screen_tex, SCREEN_UV + vec2(0.0, shift) * pt_px * SCREEN_PIXEL_SIZE, 0.0).rgb;
		// (what slid off the card past its edge is gone: dark)
		float sy = p.y + shift;
		if (sy < 0.0 || sy > card.y) c = vec3(0.0);
		c *= 1.0 - dark;
		// the lid's torn edge: flesh, a wet rim, brass curled back along it
		float e = abs(dy) - hh;
		float band = 14.0 * open;
		if (e < band) {
			float k = e / max(band, 0.001);
			float crest = sin(k * 3.14159);
			vec3 flesh = mix(vec3(0.35, 0.06, 0.05), vec3(0.08, 0.01, 0.01), k) * (0.75 + 0.5 * fbm(p * 0.25));
			vec3 brass = mix(vec3(0.2, 0.12, 0.05), vec3(0.85, 0.62, 0.32), crest);
			vec3 lip = mix(flesh, brass, smoothstep(0.45, 0.8, k) * (1.0 - smoothstep(0.85, 1.0, k)));
			// wet, at the lash line
			lip += vec3(0.9, 0.6, 0.5) * (1.0 - smoothstep(0.0, 0.15, k)) * 0.3;
			c = mix(lip, c, smoothstep(0.85, 1.0, k));
		}
		outc = vec4(c, 1.0);
	} else if (on_card && open > 0.0) {
		// the eye in the gap: one great ball, the whole card wide; dark in the corners, bloodshot
		vec2 cen = vec2(card.x * 0.5, split);
		float R = card.x * 0.5;
		vec2 q = (p - cen) / R;
		float tr = strain * strain * 0.012;
		q += vec2(vn(vec2(t * 23.0, 1.0)) - 0.5, vn(vec2(t * 19.0, 5.0)) - 0.5) * tr;
		float r0 = length(q * vec2(1.0, 1.6));
		vec3 white = bird == 1 ? vec3(0.02) : (glow > 1.5 ? vec3(0.5, 0.3, 0.24) : vec3(0.28, 0.13, 0.06));
		float ang = atan(q.y, q.x);
		float vw = 0.02 + 0.02 * strain;
		float veins = (1.0 - smoothstep(0.0, vw, abs(fbm(vec2(ang * 4.0, r0 * 3.0)) - 0.5))) * smoothstep(0.25, 0.9, r0);
		veins = max(veins, (1.0 - smoothstep(0.0, vw * 0.7, abs(fbm(vec2(ang * 9.0 + 3.0, r0 * 6.0)) - 0.5))) * smoothstep(0.35, 1.0, r0) * 0.7);
		white = mix(white, vec3(0.5, 0.03, 0.02), veins * (0.5 + 0.5 * strain) * (bird == 1 ? 0.0 : 1.0));
		white = mix(white, vec3(0.45, 0.05, 0.04), strain * smoothstep(0.3, 1.0, r0) * 0.5);
		// a ball: lit from above left, falling away to the corners
	float bz = sqrt(max(1.0 - dot(q, q) * 0.8, 0.0));
	vec3 bn = normalize(vec3(q, bz + 0.2));
	float bd = 0.3 + 0.85 * max(dot(bn, normalize(vec3(-0.4, -0.55, 0.7))), 0.0);
	vec3 col = white * bd * (1.0 - 0.6 * smoothstep(0.35, 1.1, r0));
		// the iris, where it looks
		vec2 e = q - look * vec2(0.42, 0.25);
		float ir = bird == 1 ? 0.62 : 0.44;
		float r = length(e);
		float a = atan(e.y, e.x);
		float fib = 0.55 + 0.65 * vn(vec2(a * 15.0, r * 30.0)) * vn(vec2(a * 31.0, r * 7.0));
		vec3 ic = iris * fib * mix(1.6, 0.5, smoothstep(0.0, ir, r));
		if (bird == 1) ic = mix(vec3(0.02), iris * 1.4, smoothstep(ir * 0.6, ir * 0.7, r) * (1.0 - smoothstep(ir * 0.84, ir * 0.94, r)));
		ic *= mix(1.0, 0.12, smoothstep(ir * 0.84, ir, r));
		float px = 1.5 / R;
		float in_iris = 1.0 - smoothstep(ir - px, ir + px, r);
		col = mix(col, ic * (0.55 + glow * 0.45), in_iris);
		float pd;
		// (a slit that tapers to points at its ends, as a cat's — a straight-sided slit read as a black stripe — the user;
		// and it widens less than it would: a wide one read as a bar)
		float dl = min(dil, 1.35);
		if (pupil == 0) pd = abs(e.x) / (0.075 * dl * pow(max(1.0 - pow(e.y / (ir * 0.95), 2.0), 0.0), 0.75) + 0.0001) - 1.0;
		else if (pupil == 2) pd = abs(e.y) / (0.075 * dl * pow(max(1.0 - pow(e.x / (ir * 0.8), 2.0), 0.0), 0.75) + 0.0001) - 1.0;
		else pd = r / (0.17 * dil * (bird == 1 ? 1.6 : 1.0)) - 1.0;
		// the iris gathers toward the pupil — fibres brighter, a pale collar, a dark ring tight at its edge — and the
		// pupil soft-edged and deep: dark red at its rim, black at its heart, the iris's fire glinting in it
		if (bird == 0) {
			col += iris * glow * 0.14 * (1.0 - smoothstep(0.3, 2.6, pd)) * in_iris;
			col += iris * 0.32 * smoothstep(0.35, 0.8, pd) * (1.0 - smoothstep(0.9, 1.8, pd)) * in_iris;
			col *= mix(1.0, 0.42, (1.0 - smoothstep(0.0, 0.45, pd)) * in_iris);
			// (the fibres drawn in toward it)
			col += iris * 0.2 * smoothstep(0.55, 0.9, vn(vec2(a * 40.0, pd * 3.0))) * (1.0 - smoothstep(0.5, 3.0, pd)) * in_iris;
		}
		float in_pupil = 1.0 - smoothstep(-px * 6.0, px * 4.0, pd);
		vec3 pc = mix(vec3(0.0), vec3(0.2, 0.025, 0.02), smoothstep(-0.8, 0.0, pd)) + iris * 0.05;
		col = mix(col, pc, in_pupil * in_iris);
		// unseeing at first: a milky film over it
		col = mix(col, vec3(0.55, 0.5, 0.48), (1.0 - focus) * 0.65);
		// the lids' shadow on it
		float edge = hh - abs(dy);
		col *= mix(0.08, 1.0, smoothstep(0.0, 40.0, edge));
		// wet: a window's highlight, and a tear welling along the lower lid as the stare goes on
		// a window reflected over the pupil itself (four panes), and a small glint below
		// (curved over the cornea, soft, half over the pupil: a plain square of panes read as a window icon)
		vec2 wq0 = q - vec2(-0.045, -0.1);
		wq0.x += wq0.y * wq0.y * 0.9;
		vec2 wq = wq0 / vec2(0.05, 0.07);
		float wbox = 1.0 - smoothstep(0.6, 1.0, length(pow(abs(wq), vec2(2.5))) );
		float bars = mix(1.0, 0.35, (1.0 - smoothstep(0.04, 0.1, abs(wq.x))) + (1.0 - smoothstep(0.04, 0.1, abs(wq.y + 0.1))));
		col = mix(col, vec3(1.0, 0.97, 0.93), clamp(wbox * bars, 0.0, 1.0) * 0.7);
		col += vec3(1.0) * (1.0 - smoothstep(0.012, 0.025, length(q - vec2(0.06, 0.1)))) * 0.6;
	col += vec3(1.0, 0.95, 0.9) * pow(max(dot(reflect(vec3(0.0, 0.0, -1.0), bn), normalize(vec3(-0.4, -0.55, 0.7))), 0.0), 120.0) * 0.6;
		col += vec3(0.8, 0.85, 0.9) * strain * (1.0 - smoothstep(0.0, 10.0, edge)) * step(0.0, dy) * 0.5;
		col = mix(col, vec3(0.6, 0.02, 0.02), flinch * 0.6);
		outc = vec4(col, 1.0);
	}
	// the crack before it opens: a red line run across, glowing
	if (on_card && crack > 0.0 && open < 0.05) {
		float cx = p.x / card.x;
		float line_y = split + (vn(vec2(p.x * 0.08, 1.0)) - 0.5) * 6.0 + (vn(vec2(p.x * 0.3, 7.0)) - 0.5) * 2.0;
		float d = abs(p.y - line_y);
		float run = step(cx, crack);
		float lk = (1.0 - smoothstep(0.6, 1.6, d)) * run;
		float gl = (1.0 - smoothstep(0.0, 9.0, d)) * run * 0.6;
		vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb * (1.0 - dark);
		c = mix(c, vec3(1.0, 0.25, 0.08), gl * 0.5);
		c = mix(c, vec3(0.15, 0.0, 0.0), lk);
		outc = vec4(c, max(gl, lk));
		if (outc.a < 0.01) outc = vec4(0.0);
	}
	// the rest of the card: darkened while it comes
	if (outc.a < 0.01 && on_card) outc = vec4(0.0, 0.0, 0.0, dark);
	COLOR = outc;
}
