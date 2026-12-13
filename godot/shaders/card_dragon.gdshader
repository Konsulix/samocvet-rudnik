shader_type canvas_item;
// The dragon fire's card (CardDragon; the ammonite's legend): the card is the shell's outer whorl. The ammonite's
// spiral does not end at the stone — it winds on outward round it (`ctr`, from the shell's own edge `r0`, growing
// `grow` a turn) through the whole card: its chamber walls, the same S-curved lines as on a sawn face, cross the
// frame's brass and the info panel's slate, ammolite of the stone's own fire (col_a / col_b) with its net of cracks
// lying in the chambers between them. The wave that lights the stone's chambers one after another does not die at
// the shell's edge: it runs on out along the card's chambers in the same step (`t`, `ph`). The spiral turns with the
// stone (`rot`).
// `part` 1 — under the info panel's words, over its slate; `part` 0 — over the card: the brass, and faintly the
// stone's window between the shell and the frame.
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
uniform vec2 ctr = vec2(180.0, 260.0);
uniform float r0 = 80.0;
uniform float grow = 2.0;
uniform float sept = 0.48;
uniform float hand = 1.0;             // which way it winds
uniform float rot = 0.0;
uniform float ph = 0.0;               // the wave driven on (the stone flicked round)
uniform float fh = 0.05;               // the fire's own hue (0 red .. 0.76 violet), and how far its plates stray
uniform float fspread = 0.3;
uniform float base_k = 0.0;           // the ammolite lying in the slate all the while (0: only where the wave is)
uniform float coil_k = 1.0;           // the coil: its walls and its wave (0: plain ammolite, no shell)
uniform float burst = -1.0;            // the surge: how far its ring has run out from the shell, card points (< 0: none)
uniform float burst_k = 0.0;           // and how strong it still is
uniform float wake = 0.0;             // stirred (a tap): every chamber flares

float sd_win(vec2 p, vec2 card_sz, float inset, float r) {
	vec2 q = abs(p - card_sz * 0.5) - (card_sz * 0.5 - inset) + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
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
// the ammolite's net of fine cracks (the «dragon scale»): 1 on a plate, 0 in a crack
float cracks(vec2 q) {
	vec2 c = floor(q);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = c + vec2(float(x), float(y));
		float d = distance(g + vec2(h2(g + seed), h2(g + seed + 1.7)) * 0.8 + 0.1, q);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	return smoothstep(0.02, 0.14, d2 - d1);
}

vec3 hue(float h) {
	vec3 c = clamp(abs(fract(h + vec3(1.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	return c * c * (3.0 - 2.0 * c);
}
// ammolite as it lies on the shell: big angular plates, a dark crack between them, each plate one colour of the
// stone's fire — its own, and flowing as the stone's own nacre flows (rgb; a: 1 on a plate, 0 in a crack).
// `sp`: the place in the stone's own measure (shell radii from its middle) — the stone's flow (fossil.gdshader,
// flow_k: the whole wheel drifting TIME * 0.05, a wave sin(TIME * 0.4 + place) * 0.12 over it) carried on across
// the card on the same clock, so the card turns from colour to colour with the stone, not by itself
vec4 plates(vec2 q, vec2 sp, float flash) {
	// (bent, so no edge runs straight and no two plates are alike)
	q += (vec2(vn(q * 0.6 + seed), vn(q * 0.6 + seed + 5.0)) - 0.5) * 1.3;
	vec2 c = floor(q);
	float d1 = 9.0, d2 = 9.0;
	vec2 id = vec2(0.0), pc = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = c + vec2(float(x), float(y));
		vec2 pt = g + vec2(h2(g + seed), h2(g + seed + 1.7)) * 0.8 + 0.1;
		float d = distance(pt, q);
		if (d < d1) { d2 = d1; d1 = d; id = g; pc = pt; } else if (d < d2) d2 = d;
	}
	float r = h2(id + seed + 3.0);
	vec2 dir = normalize(vec2(h2(id + 11.0) - 0.5, h2(id + 23.0) - 0.5) + 0.001);
	float wave = TIME * 0.4 + sp.x * 3.0 + sp.y * 2.0;
	float flow = TIME * 0.05 + sin(wave) * 0.12 + (vn(sp * 2.0 + vec2(TIME * 0.15, 0.0)) - 0.5) * 0.4;
	float across = dot(q - pc, dir);
	// the colour: the plate's own, the stone's flow over it, running a little across the plate
	float h = fh + (r - 0.5) * fspread + flow + across * 0.07;
	// and how bright: the same wave lights the plates as it goes over, each a little out of step
	float lit = 0.25 + 0.75 * smoothstep(0.1, 0.9, sin(wave + r * 2.6) * 0.5 + 0.5);
	float sheen = 0.6 + 0.4 * smoothstep(-0.5, 0.5, across + sin(wave) * 0.3);
	vec3 col = hue(h);
	// (2.12: «a stained-glass window» — the colour less pure, as the stone's own film is, and darker)
	col = mix(vec3(dot(col, vec3(0.3, 0.5, 0.2))), col, 0.72);
	col = col * col * lit * sheen;
	float on = smoothstep(0.03, 0.13, d2 - d1);
	// a stone, not glass: each plate lies at its own slight tilt and mirrors the light for a moment as the wave goes
	// over it — a hard, pale glint running across the plate — and its broken edge catches light on one side
	float gl = pow(max(0.0, sin(wave + r * 6.283 + across * 1.6)), 14.0);
	float rim = (1.0 - smoothstep(0.13, 0.3, d2 - d1)) * on * smoothstep(-0.2, 0.5, dot(normalize(q - pc + 0.0001), vec2(-0.6, -0.8)));
	vec3 pale = mix(vec3(1.0, 0.97, 0.9), hue(h + 0.08), 0.45);
	col += pale * (gl * 0.55 + rim * 0.22 * (0.4 + lit)) * on;
	// the surge going over: the plate blazes in its own colour, whitening
	col += (hue(h) * 0.9 + pale * 0.5) * flash * on;
	return vec4(col, on);
}

void fragment() {
	vec2 p = UV * card;
	vec2 dd = p - ctr;
	float rho = max(length(dd), 1.0);
	// (13.12) where this part lights nothing — the slate's outside the panel; the brass's off the metal and off the
	// window's ring round the shell — nothing is worked out (two card-sized copies, ~1.9 ms of GPU on a desktop; the
	// same picture: there it came out black and clear)
	float mask1 = 0.0;
	float m0 = 0.0;
	if (part == 1) {
		mask1 = step(rim_bot, p.y) * smoothstep(0.0, 2.5, -sd_win(p, card, frame_in, win_r));
	} else {
		vec2 cq0 = abs(p - card * 0.5) - card * 0.5 + frame_r;
		float e0 = -(length(max(cq0, 0.0)) + min(max(cq0.x, cq0.y), 0.0) - frame_r);
		float sw0 = sd_win(p, card, frame_in, win_r);
		float brass0 = smoothstep(1.0, 2.0, e0) * smoothstep(-0.9, 0.3, sw0);
		float ribbon0 = (1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.5 + 1.0, abs(p.y - (rim_top + rim_bot) * 0.5)))
			* step(rim_l - 24.0, p.x) * step(p.x, rim_r + 24.0);
		float win0 = smoothstep(0.3, -0.9, sw0) * step(p.y, rim_top) * smoothstep(r0 * 1.02, r0 * 1.7, rho);
		m0 = max(max(brass0, ribbon0), win0 * coil_k);
	}
	if ((part == 1 && mask1 <= 0.0) || (part != 1 && m0 <= 0.0)) {
		COLOR = vec4(0.0);
	} else {
	// where on the coil: th along it (a turn is TAU), v across the whorl (0 its inner wall, 1 its outer)
	float a = (atan(dd.y, dd.x) * hand + rot) / TAU;
	a -= floor(a + 0.5);
	float lg = log(grow);
	float u = log(rho / r0) / lg - a;
	float nw = floor(u);
	float v = u - nw;
	float th = TAU * (nw + a);
	// the chamber walls, S-curved across the whorl
	float sc = (th + sept * (0.5 * sin(v * TAU) + 0.7 * (v - 0.5))) / sept;
	float chamber = floor(sc);
	float fs = sc - chamber;
	float wall_s = min(fs, 1.0 - fs) * sept * rho;            // points to the nearest chamber wall
	float wall_w = min(v, 1.0 - v) * lg * rho;                // points to the whorl's own wall
	float line = max((1.0 - smoothstep(0.4, 1.5, wall_s)) * 0.8, 1.0 - smoothstep(0.9, 2.8, wall_w));
	// the wave: the chambers lit one after another, outward — the stone's own step (fossil.gdshader)
	float r = h2(vec2(chamber, 3.0) + seed);
	float pulse = pow(0.5 + 0.5 * sin(t * 1.3 + ph - chamber * 0.3), 6.0);
	// the ammolite: plates and cracks, turning with the coil
	float cr = cos(rot * hand), sr = sin(rot * hand);
	vec2 pr = vec2(dd.x * cr - dd.y * sr, dd.x * sr + dd.y * cr);
	// the surge: every so often the wave in the stone's chambers spills over the shell's edge — a ring running out
	// along the coil (a little ahead where the coil is ahead), through the frame and down the whole card; behind it
	// a tail dying away
	float rs = rho * pow(grow, -a * 0.6);
	float ring = 0.0, tail = 0.0;
	if (burst >= 0.0) {
		float db = burst - rs;
		ring = exp(-db * db / (2.0 * 16.0 * 16.0)) * burst_k;
		tail = step(0.0, db) * exp(-db / 110.0) * burst_k;
	}
	float flash = ring * 1.1 + tail * 0.35;
	// (quieter under the words, and in the window — there it is the walls that light, not a sheet of glass)
	vec4 pl = plates(pr / 27.0 + seed, dd / r0 * 0.45, flash * (part == 1 ? 0.4 : 0.5));
	// (a finer net of cracks inside each plate, faint)
	vec3 film = pl.rgb * (0.12 + 0.88 * pl.a) * (0.72 + 0.28 * cracks(pr / 8.5 + seed)) * (0.8 + 0.4 * vn(pr / 5.0 + 9.0));
	vec3 cream = vec3(0.9, 0.84, 0.7);
	// two layers. The ammolite lying in the card all the while (the panel's slate, the brass) —
	vec3 Lb = film * (base_k + wake * 0.5 + flash * 0.25);
	// — and the coil, only round the stone (its window, and the frame beside the window): never on the info panel
	// (2.12, asked: with the chambers' walls under the words the panel was too much). In a chamber the ammolite is
	// brighter toward its outer wall: it has depth
	vec3 Lc = film * (0.55 + 0.45 * smoothstep(0.0, 1.0, v)) * min(1.5, 0.05 + pulse + wake * 0.7 + flash * 0.5) * 1.5 * (1.0 - line)
		+ cream * line * (0.1 + 0.55 * min(1.0, pulse + wake) + ring * 1.2 + tail * 0.4);
	vec3 L;
	if (part == 1) {
		float mask = step(rim_bot, p.y) * smoothstep(0.0, 2.5, -sd_win(p, card, frame_in, win_r));
		// (quieter down the panel: the words lie over it)
		float down = clamp((p.y - rim_bot) / max(1.0, card.y - rim_bot), 0.0, 1.0);
		L = Lb * (1.0 - 0.3 * down) * mask;
	} else {
		vec2 cq = abs(p - card * 0.5) - card * 0.5 + frame_r;
		float e = -(length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - frame_r);
		float sw = sd_win(p, card, frame_in, win_r);
		float brass = smoothstep(1.0, 2.0, e) * smoothstep(-0.9, 0.3, sw);
		float ribbon = (1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.5 + 1.0, abs(p.y - (rim_top + rim_bot) * 0.5)))
			* step(rim_l - 24.0, p.x) * step(p.x, rim_r + 24.0);
		float above = 1.0 - smoothstep(rim_top - 14.0, rim_top, p.y);       // the coil dies away before the ribbon
		// the stone's window, between the shell and the frame: none of it over the shell itself
		float win = smoothstep(0.3, -0.9, sw) * step(p.y, rim_top) * smoothstep(r0 * 1.02, r0 * 1.7, rho)
			* (0.35 + 0.65 * smoothstep(60.0, 110.0, p.y));          // (fainter behind the stone's name)
		L = Lb * max(brass, ribbon) * 0.8 + Lc * coil_k * above * max(brass * 0.8, win * 0.6);
	}
	L *= k;
	// (one shader, the usual blending: the light's strength is its alpha)
	float la = clamp(max(L.r, max(L.g, L.b)), 0.0, 1.0);
	COLOR = vec4(L / max(la, 0.0001), la);
	}
}
