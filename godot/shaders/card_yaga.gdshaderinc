// (9.12) Yaga's fire on its card (CardYaga): the card in the dark, lit only from the skull's eye sockets; the light
// of what burns on it. Shared by the darkness (card_yaga_dark) and the coloured light added over it (card_yaga_light).
uniform vec2 card = vec2(360.0, 700.0);
uniform vec2 e1 = vec2(180.0, 200.0);    // the eyes on the card
uniform vec2 e2 = vec2(200.0, 200.0);
uniform float reach = 300.0;             // how far their light goes
uniform float flick = 1.0;               // the fire's flicker (its lights' energy)
uniform float flare = 0.0;               // the skull blazing up
uniform vec4 win = vec4(0.0);            // the stone's window
uniform float card_r = 19.5;
uniform vec4 spots[8];                   // xy, radius, strength: what burns, the end of a gaze
uniform int nspots = 0;
uniform vec3 col : source_color = vec3(0.35, 1.0, 0.4);
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.1);

float yg_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// the eyes' light at p: falling off softly, further down than up (it pours out of the sockets onto the panel)
float yg_eyes(vec2 p) {
	float r = reach * (1.0 + 0.45 * flare);
	float a = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 d = p - (k == 0 ? e1 : e2);
		d.y *= d.y < 0.0 ? 1.5 : 0.85;
		float q = length(d) / r;
		a += 0.6 / (1.0 + q * q * 5.0) + 0.25 * exp(-q * q * 6.0);
	}
	return a * (0.8 + 0.2 * flick) * (1.0 + 0.9 * flare);
}

float yg_spots(vec2 p) {
	float a = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= nspots) break;
		float q = length(p - spots[i].xy) / max(1.0, spots[i].z);
		a += spots[i].w / (1.0 + q * q * 2.5);
	}
	return a;
}

float yg_inside(vec2 p) {
	return 1.0 - smoothstep(-1.0, 1.0, yg_box(p - card * 0.5, card * 0.5, card_r));
}

float yg_window(vec2 p) {
	if (win.z <= 0.0) return 0.0;
	return 1.0 - smoothstep(-2.0, 2.0, yg_box(p - win.xy - win.zw * 0.5, win.zw * 0.5, 15.0));
}
