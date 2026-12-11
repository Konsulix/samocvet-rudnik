// (9.12) Yaga's fire on its card (CardYaga): the skull is a lantern — its light pours out of the sockets the way the
// face looks: a cone along `aim`, wide when it looks at us, narrow turned aside, all but out turned away; a little
// glow round the sockets always. Shared by the night (card_yaga_dark), the light (card_yaga_light) and the shadows
// (card_yaga_shadow).
uniform vec2 card = vec2(360.0, 700.0);
uniform vec2 e = vec2(180.0, 200.0);     // the eyes on the card
uniform vec2 aim = vec2(0.0, 1.0);       // the way the face looks, on the card
uniform float cos_h = -1.0;              // the cone's half-angle (its cosine)
uniform float on = 1.0;                  // the lantern's light (0 turned away)
uniform float reach = 300.0;
uniform float flick = 1.0;
uniform float flare = 0.0;
uniform vec4 win = vec4(0.0);
uniform float card_r = 19.5;
uniform vec4 spots[16];                   // xy, radius, strength: what burns, where the gaze falls
uniform int nspots = 0;
uniform vec3 col : source_color = vec3(0.35, 1.0, 0.4);
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.1);

float yg_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float yg_eyes(vec2 p) {
	vec2 v = p - e;
	float d = length(v);
	float c = d > 0.001 ? dot(v / d, aim) : 1.0;
	float cone = smoothstep(cos_h - 0.22, cos_h + 0.08, c);
	float r = reach * (1.0 + 0.45 * flare);
	float q = d / r;
	float main = cone / (1.0 + q * q * 3.5);
	float glow = 0.4 * exp(-d * d / (65.0 * 65.0));
	return (main * on + glow * (0.35 + 0.65 * on)) * (0.78 + 0.22 * flick) * (1.0 + 0.9 * flare);
}

float yg_spots(vec2 p) {
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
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
