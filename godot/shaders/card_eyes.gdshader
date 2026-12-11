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

// one eye at q (its own frame: the ball r 1, y down), its state; returns premultiplied colour + alpha.
// (by the reference the user chose, art/card_eyes_ref: a round wet ball in a pit of flesh — not a slit with lids on
// the card; the flesh round it is CardEyes' own layer, card_eyes_flesh.gdshader)
// s: open, look x, look y, pupil; x: seed, squint, flinch, round (here: how far the ball bulges)
vec4 eye(vec2 q, float px, vec4 s, vec4 x) {
	float open = s.x;
	float sd = x.x * 17.0;
	float r0 = length(q);
	// its setting: a swollen ring of the card's brass round the ball, lumpy, lit from above left, as if the metal had
	// grown round it (the reference: every eye in its own socket); a dark wet crease between it and the ball
	float ang0 = atan(q.y, q.x);
	// (the great eye, x.w 2: a thinner setting, and round it a soft dark wet halo of flesh, its own — it is drawn over
	// everything, its cluster's flesh under the darkness)
	float great = step(1.5, x.w);
	float r_out = mix(1.31, 1.12, great) + 0.035 * (vn(vec2(ang0 * 2.5 + sd, sd)) - 0.5);
	if (great > 0.5 && r0 > r_out - px) {
		float hk = 1.0 - smoothstep(r_out, 1.35, r0);
		vec3 hc = mix(vec3(0.02, 0.0, 0.0), vec3(0.16, 0.02, 0.02), hk) * (0.7 + 0.6 * vn(q * 7.0 + sd));
		if (r0 > r_out + px) return vec4(hc * hk, hk);
	}
	float ring = 1.0 - smoothstep(r_out - px * 1.5, r_out + px, r0);
	if (ring <= 0.001) return vec4(0.0);
	float u = clamp((r0 - 1.0) / (r_out - 1.0), 0.0, 1.0);
	vec2 dir = r0 > 0.0001 ? q / r0 : vec2(0.0);
	float bump = 0.15 * (vn(vec2(ang0 * 9.0 + sd, u * 3.0)) - 0.5);
	vec3 rn = normalize(vec3(dir * (-cos(u * 3.14159) * 0.95 + bump), 0.62));
	vec3 Lr = normalize(vec3(-0.45, -0.6, 0.66));
	float rd = max(dot(rn, Lr), 0.0);
	vec3 brass = mix(vec3(0.16, 0.1, 0.04), vec3(0.78, 0.58, 0.3), rd);
	brass *= 0.8 + 0.4 * vn(vec2(ang0 * 14.0 + sd, r0 * 20.0));
	brass += vec3(0.95, 0.8, 0.5) * pow(max(dot(reflect(vec3(0.0, 0.0, -1.0), rn), Lr), 0.0), 18.0) * 0.6;
	// rusted red where it meets the flesh, dark in the crease
	brass = mix(brass, vec3(0.3, 0.06, 0.03), smoothstep(0.75, 1.0, u) * 0.5);
	brass *= mix(0.15, 1.0, smoothstep(0.0, 0.18, u));
	// the burning iris lights its own setting, warm
	brass += iris * glow * 0.12 * (1.0 - u) * (0.4 + 0.6 * smoothstep(0.2, -0.8, dir.y));
	vec4 o = vec4(brass, ring);
	// the lids, of the same flesh: they close from above and below (a blink, a squint, asleep)
	float xx = clamp(abs(q.x), 0.0, 1.0);
	float arc = sqrt(max(1.0 - xx * xx, 0.0));
	float up = mix(-0.08, -1.05, open * (1.0 - 0.6 * x.y)) * arc;
	float dn = mix(0.08, 1.05, open * (1.0 - 0.3 * x.y)) * arc;
	float ball = 1.0 - smoothstep(1.0 - px, 1.0 + px, r0);
	float seen = ball * smoothstep(up - px, up + px, q.y) * (1.0 - smoothstep(dn - px, dn + px, q.y));
	float lid = ball * (1.0 - seen);
	// the lid: fleshy, lit on its edge
	if (lid > 0.001) {
		// a puffed fold of flesh: lit on its crest just back from the edge, dark into the lash line and toward the
		// setting; fine veins across it
		bool upper = q.y < (up + dn) * 0.5;
		float edge = upper ? (up - q.y) : (q.y - dn);
		float span_l = upper ? (up + arc) : (arc - dn);
		float tl = clamp(edge / max(span_l, 0.05), 0.0, 1.0);
		float crest = sin(clamp(tl * 1.6, 0.0, 1.0) * 3.14159);
		vec3 lc = mix(vec3(0.07, 0.01, 0.01), vec3(0.46, 0.13, 0.1), crest * (upper ? 1.0 : 0.65));
		lc *= mix(0.35, 1.0, smoothstep(0.0, 0.08, edge));
		lc *= mix(1.0, 0.45, smoothstep(0.6, 1.0, tl));
		lc *= 0.8 + 0.35 * vn(q * vec2(9.0, 26.0) + sd);
		float lv = 1.0 - smoothstep(0.0, 0.03, abs(vn(vec2(q.x * 4.0 + sd, q.y * 9.0)) - 0.5));
		lc = mix(lc, vec3(0.2, 0.02, 0.03), lv * 0.5);
		o = mix(o, vec4(lc, 1.0), lid);
	}
	if (seen <= 0.001) return vec4(o.rgb * o.a, o.a);
	// the ball, round: lit from above left
	float z = sqrt(max(1.0 - r0 * r0, 0.0));
	vec3 n = normalize(vec3(q.x, q.y, z));
	vec3 L = normalize(vec3(-0.45, -0.6, 0.66));
	float dif = 0.35 + 0.75 * max(dot(n, L), 0.0);
	// where it looks: the iris slides over the ball
	vec2 lk = s.yz * 0.38;
	vec2 e = q - lk;
	float ir = bird == 1 ? 0.8 : (glow > 1.5 ? 0.62 : 0.7);
	float r = length(e);
	float ang = atan(e.y, e.x);
	// the white: a man's sickly cream, bloodshot to its rim; a beast's dark amber-brown; a bird's black
	vec3 white = bird == 1 ? vec3(0.02, 0.015, 0.012) : (glow > 1.5 ? vec3(0.55, 0.2, 0.14) : vec3(0.32, 0.12, 0.06));
	// (thin branching vessels in from the rim, not blotches: a crease of noise along the angle)
	float vw = 0.035 + px * 0.5;
	float veins = (1.0 - smoothstep(0.0, vw, abs(vn(vec2(ang * 5.0 + sd, r * 2.5)) - 0.5))) * smoothstep(ir, 1.0, r);
	veins = max(veins, (1.0 - smoothstep(0.0, vw * 0.7, abs(vn(vec2(ang * 11.0 + sd * 2.0, r * 5.0)) - 0.5))) * smoothstep(ir + 0.1, 1.0, r) * 0.7);
	veins = max(veins, smoothstep(0.75, 1.0, r0) * 0.55);
	white = mix(white, vec3(0.42, 0.02, 0.02), veins * (bird == 1 ? 0.0 : 0.9));
	white = mix(white, vec3(0.25, 0.02, 0.02), smoothstep(0.6, 1.0, r0) * (bird == 1 ? 0.0 : 0.6));
	vec3 col = white * dif;
	// the iris: fire — bright about the pupil, fibres out, a dark ring at its edge; it burns on its own
	float fib = 0.55 + 0.65 * vn(vec2(ang * 13.0 + sd, r * 26.0)) * vn(vec2(ang * 29.0, r * 6.0));
	vec3 ic = iris * fib * mix(1.6, 0.55, smoothstep(0.0, ir, r));
	ic = mix(ic, vec3(1.0, 0.85, 0.5), smoothstep(ir * 0.55, 0.0, r) * 0.35 * min(glow, 2.0) * 0.5);
	if (bird == 1) ic = mix(vec3(0.02), iris * 1.4, smoothstep(ir * 0.6, ir * 0.7, r) * (1.0 - smoothstep(ir * 0.84, ir * 0.94, r)));
	ic *= mix(1.0, 0.12, smoothstep(ir * 0.82, ir, r));
	float in_iris = 1.0 - smoothstep(ir - px, ir + px, r);
	col = mix(col, ic * (0.55 + glow * 0.45) * (0.6 + 0.4 * dif), in_iris);
	// the pupil
	// (it breathes a little on its own)
	float dil = s.w * (1.0 + 0.07 * sin(TIME * 1.7 + sd));
	float pd;
	// (tapering to points at its ends, as a cat's: a straight-sided slit read as a stripe)
	float dl = min(dil, 1.35);
	if (pupil == 0) pd = abs(e.x) / (0.09 * dl * pow(max(1.0 - pow(e.y / (ir * 0.95), 2.0), 0.0), 0.75) + 0.0001) - 1.0;
	else if (pupil == 2) pd = abs(e.y) / (0.085 * dl * pow(max(1.0 - pow(e.x / (ir * 0.78), 2.0), 0.0), 0.75) + 0.0001) - 1.0;
	else pd = r / (0.2 * dil * (bird == 1 ? 1.6 : 1.0)) - 1.0;
	// (11.12, «the pupil lacks something»: a cut-out of flat black) the iris gathers toward the pupil — its fibres
	// brighter, a pale collar round it, a dark ring tight at its edge; the pupil soft-edged, deep: dark red at its rim,
	// black at its heart, a glint of the iris's own fire in it
	if (bird == 0) {
		col += iris * glow * 0.12 * (1.0 - smoothstep(0.3, 2.6, pd)) * in_iris;
		col += iris * 0.3 * smoothstep(0.35, 0.8, pd) * (1.0 - smoothstep(0.9, 1.7, pd)) * in_iris;
		col *= mix(1.0, 0.45, (1.0 - smoothstep(0.0, 0.45, pd)) * in_iris);
	}
	float in_pupil = 1.0 - smoothstep(-px * 5.0, px * 3.0, pd);
	vec3 pc = mix(vec3(0.0), vec3(0.17, 0.02, 0.015), smoothstep(-0.8, 0.0, pd)) + iris * 0.04;
	col = mix(col, pc, in_pupil * in_iris);
	// the lids' shadow over the ball, the rim darker
	float lidd = min(q.y - up, dn - q.y);
	col *= mix(0.25, 1.0, smoothstep(0.0, 0.3, lidd));
	col *= mix(1.0, 0.45, smoothstep(0.7, 1.0, r0));
	// wet: a hard highlight (a window), a soft one, and a little one low right
	vec3 rf = reflect(vec3(0.0, 0.0, -1.0), n);
	float spec = pow(max(dot(rf, L), 0.0), 60.0);
	col += vec3(1.0, 0.95, 0.9) * spec * 1.4;
	// (the window over the pupil itself, where it looks at you: the eye reads wet and round)
	col += vec3(1.0) * (1.0 - smoothstep(0.06, 0.1, length((q - vec2(-0.14, -0.2)) * vec2(1.0, 1.25)))) * 0.95;
	col += vec3(1.0) * (1.0 - smoothstep(0.02, 0.045, length(q - vec2(-0.02, -0.08)))) * 0.6;
	col += vec3(0.7) * (1.0 - smoothstep(0.03, 0.06, length(q - vec2(0.3, 0.42)))) * 0.35;
	// hit: it flinches — a red flush
	col = mix(col, vec3(0.5, 0.02, 0.02), x.z * 0.5);
	o = mix(o, vec4(col, 1.0), seen);
	return vec4(o.rgb * o.a, o.a);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.7;
	float px = max(fwidth(q.x), 0.002) * 1.2;
	vec4 o = eye(q, px, st, cu);
	COLOR = o.a > 0.0 ? vec4(o.rgb / o.a, o.a) : vec4(0.0);
}
