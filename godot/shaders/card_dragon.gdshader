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

void fragment() {
	vec2 p = UV * card;
	vec2 dd = p - ctr;
	float rho = max(length(dd), 1.0);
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
	float glow = min(1.6, 0.05 + pulse + wake * 0.7);
	// the ammolite in the chamber: its colour its own, shifting slowly; plates and cracks, turning with the coil
	float cr = cos(rot * hand), sr = sin(rot * hand);
	vec2 pr = vec2(dd.x * cr - dd.y * sr, dd.x * sr + dd.y * cr);
	float plate = cracks(pr / 8.5 + seed);
	vec3 fire = mix(col_a, col_b, clamp(r + 0.3 * sin(t * 0.4 + chamber * 1.7) + (vn(pr / 30.0) - 0.5) * 0.5, 0.0, 1.0));
	vec3 film = fire * fire * (0.3 + 0.7 * plate) * (0.75 + 0.5 * vn(pr / 5.0 + 9.0));
	// brighter toward the chamber's outer wall, dying toward the inner: it has depth
	film *= 0.55 + 0.45 * smoothstep(0.0, 1.0, v);
	vec3 cream = vec3(0.9, 0.84, 0.7);
	vec3 L = film * glow * (1.0 - line) + cream * line * (0.1 + 0.55 * min(1.0, pulse + wake));
	float mask;
	if (part == 1) {
		mask = step(rim_bot, p.y) * smoothstep(0.0, 2.5, -sd_win(p, card, frame_in, win_r));
		// (quieter down the panel: the words lie over it)
		float down = clamp((p.y - rim_bot) / max(1.0, card.y - rim_bot), 0.0, 1.0);
		L *= 0.95 - 0.3 * down;
	} else {
		vec2 cq = abs(p - card * 0.5) - card * 0.5 + frame_r;
		float e = -(length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - frame_r);
		float sw = sd_win(p, card, frame_in, win_r);
		float brass = smoothstep(1.0, 2.0, e) * smoothstep(-0.9, 0.3, sw);
		float ribbon = (1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.5 + 1.0, abs(p.y - (rim_top + rim_bot) * 0.5)))
			* step(rim_l - 24.0, p.x) * step(p.x, rim_r + 24.0);
		// the stone's window, between the shell and the frame: only a breath of it, none over the shell itself
		float win = smoothstep(0.3, -0.9, sw) * step(p.y, rim_top) * smoothstep(r0 * 1.02, r0 * 1.7, rho) * 0.3;
		mask = max(max(brass, ribbon) * 0.8, win);
	}
	L *= mask * k;
	// (one shader, the usual blending: the light's strength is its alpha)
	float la = clamp(max(L.r, max(L.g, L.b)), 0.0, 1.0);
	COLOR = vec4(L / max(la, 0.0001), la);
}
