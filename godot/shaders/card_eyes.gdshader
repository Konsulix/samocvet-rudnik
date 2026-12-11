shader_type canvas_item;
// (11.12) The watching eyes' card (CardEyes): clusters of eyes packed close on the card — trypophobic. Each eye its
// own quad of a MultiMesh (QuadMesh 2.7 wide: the eye 2 of it, the wet dark round it the rest), its state in the
// instance's colour (how open 0..1, where it looks x, y: -1..1, its pupil 0.6 tight .. 1.7 wide) and custom data (a
// seed, a squint 0..1, a flinch 0..1, how round 0 almond .. 1 round). The eye is the skull's own: a man's (a sickly
// bloodshot white, a burning iris, a slit pupil), a bird's (all black and wet, a dark gold ring), a beast's.
// (11.12, first: lone eyes scattered over the free places of the card — «stuck on, a scattered mess»)

uniform vec3 iris = vec3(1.0, 0.3, 0.1);
uniform float glow = 1.0;          // how much the iris burns
uniform int pupil = 0;             // 0 slit, 1 round, 2 a bar across
uniform int bird = 0;              // all black, a gold ring

varying vec4 st;
varying vec4 cu;

void vertex() {
	st = COLOR;
	cu = INSTANCE_CUSTOM;
}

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

// one eye at q (its own frame: x -1..1 across, y down), its state; returns premultiplied colour + alpha
vec4 eye(vec2 q, float px, vec4 s, vec4 x) {
	// x: seed, squint, flinch, round
	float open = s.x;
	float sd = x.x * 17.0;
	float rnd = x.w;
	// the slit in the skin: the almond the lids part into (a little ragged, as torn flesh)
	float xx = clamp(abs(q.x), 0.0, 1.0);
	float shape = pow(max(1.0 - xx * xx, 0.0), mix(0.75, 0.5, rnd));
	float rag = (vn(vec2(q.x * 6.0 + sd, sd)) - 0.5) * 0.06;
	float hu = mix(0.58, 0.9, rnd) * shape * open * (1.0 - 0.55 * x.y) + rag;   // upper lid
	float hd = mix(0.42, 0.86, rnd) * shape * open * (1.0 - 0.25 * x.y) + rag;   // lower lid
	float lid_d = (q.y < 0.0) ? (-q.y - hu) : (q.y - hd);      // < 0 inside the opening
	float in_eye = 1.0 - smoothstep(-px, px, lid_d);
	in_eye *= step(abs(q.x), 1.0);
	// the lids: a fleshy rim round the opening, pale and bruised, puffed — there even while it sleeps, a scar shut;
	// and round them a wet dark shadow, the wound in whatever the card is
	float ext = 1.0 + 0.12 * (1.0 - open);
	float lid_w = (0.1 + 0.16 * shape) * mix(1.0, 0.45, rnd);
	float in_lid = (1.0 - smoothstep(lid_w - px, lid_w + px, lid_d)) * (1.0 - smoothstep(ext, ext + 0.05 + px, abs(q.x)));
	float shade_w = lid_w + mix(0.22, 0.3, rnd);
	float in_shade = (1.0 - smoothstep(lid_w, shade_w, lid_d)) * (1.0 - smoothstep(ext, ext + 0.3, abs(q.x)));
	if (in_shade <= 0.001 && in_eye <= 0.001) return vec4(0.0);
	float lt = clamp(lid_d / lid_w, 0.0, 1.0);
	// (a puffed lid: lit over its top, dark in the fold at the lash line and at its outer edge)
	float puff = sin(lt * 3.14159);
	vec3 flesh = mix(vec3(0.2, 0.12, 0.12), vec3(0.42, 0.3, 0.28), puff * (q.y < 0.0 ? 1.0 : 0.6));
	flesh *= 0.75 + 0.5 * vn(q * vec2(14.0, 30.0) + sd);
	// wrinkles along the lid
	flesh *= 0.8 + 0.25 * smoothstep(0.3, 0.7, vn(vec2(q.x * 5.0 + sd, lt * 9.0)));
	flesh = mix(flesh, vec3(0.35, 0.06, 0.06), smoothstep(0.35, 0.0, lt) * 0.6);
	vec3 skin = mix(vec3(0.0), flesh, in_lid);
	float crease_a = max(in_lid, in_shade * 0.7);
	// the eyeball, looking: its iris slides with the look
	vec2 lk = s.yz * vec2(0.42, mix(0.18, 0.4, rnd));
	vec2 e = q - lk;
	float ball = 1.0 - dot(q * vec2(0.85, 1.4), q * vec2(0.85, 1.4)) * 0.35;
	vec3 col;
	float ir = bird == 1 ? 0.62 : (pupil == 0 && glow > 1.5 ? 0.44 : 0.58);
	float r = length(e * vec2(1.0, 1.05));
	float ang = atan(e.y, e.x);
	// the white: a man's sickly cream, bloodshot to its corners; a beast's a dark brown; a bird's none — all black
	vec3 white = bird == 1 ? vec3(0.015, 0.012, 0.01) : (glow > 1.5 ? vec3(0.62, 0.55, 0.42) : vec3(0.2, 0.12, 0.07));
	float veins = smoothstep(0.62, 0.95, vn(vec2(ang * 3.0 + sd, r * 14.0)) * vn(vec2(ang * 9.0, r * 5.0 + sd)) * 2.0);
	veins *= smoothstep(ir, 1.0, abs(q.x));
	white = mix(white, vec3(0.55, 0.05, 0.04), veins * (bird == 1 ? 0.0 : 0.85));
	col = white * ball;
	// the iris: fibres out from the pupil, a dark ring at its edge; it burns (a man's, a beast's), or is a gold ring
	float fib = 0.65 + 0.55 * vn(vec2(ang * 11.0 + sd, r * 30.0)) * vn(vec2(ang * 23.0, r * 7.0));
	vec3 ic = iris * fib;
	if (bird == 1) ic = mix(vec3(0.02), iris * 1.3, smoothstep(ir * 0.62, ir * 0.72, r) * (1.0 - smoothstep(ir * 0.85, ir * 0.95, r)));
	ic *= mix(1.0, 0.25, smoothstep(ir * 0.78, ir, r));
	float in_iris = 1.0 - smoothstep(ir - px, ir + px, r);
	col = mix(col, ic * (0.6 + glow * 0.55), in_iris);
	// the pupil: its own shape, wider or tighter
	float dil = s.w;
	float pd;
	if (pupil == 0) pd = max(abs(e.x) / (0.075 * dil), abs(e.y) / (ir * 0.92)) - 1.0;
	else if (pupil == 2) pd = max(abs(e.x) / (ir * 0.75), abs(e.y) / (0.07 * dil)) - 1.0;
	else pd = r / (0.17 * dil * (bird == 1 ? 1.6 : 1.0)) - 1.0;
	float in_pupil = 1.0 - smoothstep(-px * 3.0, px * 3.0, pd);
	col = mix(col, vec3(0.0), in_pupil * in_iris);
	// a burning iris glows out a little round the pupil
	col += iris * glow * 0.25 * in_iris * (1.0 - in_pupil) * smoothstep(ir, 0.0, r);
	// wet: the lids' shadow over it, a hard highlight that stays put as the eye rolls
	col *= mix(0.35, 1.0, smoothstep(0.0, 0.22, -lid_d));
	vec2 hl = q - vec2(-0.22, -0.16);
	col += vec3(1.0) * (1.0 - smoothstep(0.035, 0.07, length(hl * vec2(1.0, 1.4)))) * 0.85;
	col += vec3(0.6) * (1.0 - smoothstep(0.02, 0.04, length(q - vec2(0.18, 0.12)))) * 0.4;
	// hit: it flinches — a red flush
	col = mix(col, vec3(0.5, 0.02, 0.02), x.z * 0.5);
	// the wet pink rim at the lids
	col = mix(col, vec3(0.55, 0.16, 0.14), (1.0 - smoothstep(0.0, 0.05, -lid_d)) * in_eye * 0.7);
	vec3 outc = mix(skin, col, in_eye);
	float a = max(crease_a, in_eye);
	return vec4(outc * a, a);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.7;
	float px = max(fwidth(q.x), 0.002) * 1.2;
	vec4 o = eye(q, px, st, cu);
	COLOR = o.a > 0.0 ? vec4(o.rgb / o.a, o.a) : vec4(0.0);
}
