shader_type canvas_item;
render_mode blend_premul_alpha;
// (14.12) The alligator's lurker (CardLurker): the info panel's slate is a swamp — dark peaty water, duckweed drifting
// in rafts, the sky's pale streaks on it — and an alligator lies in it with only its eyes and nostrils above the water,
// its head a dark shape under it, a V of ripples behind it as it drifts. On the panel, over its slate, under its words.
// Everything in the panel's points (UV * size).

uniform vec2 size = vec2(360.0, 260.0);
uniform float now = 0.0;
// the head: where (between the eyes), which way its snout points, how far up it is (0 under, 1 eyes up), its speed
uniform vec2 head = vec2(-999.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float up = 0.0;
uniform float speed = 0.0;
// where the eyes look (a unit offset of the pupils), the lids (0 open, 1 shut), the pupils (0 slits, 1 round)
uniform vec2 look = vec2(0.0);
uniform float lid = 0.0;
uniform float dilate = 0.0;
uniform vec3 iris_col = vec3(0.72, 0.85, 0.22);
// ripples: x, y, born, strength (up to 10)
uniform vec4 rings[10];
// the lunge: the jaws close on (x, y); z — seconds since; w — 1 while it lasts; from — where the head came up
uniform vec4 snap = vec4(-999.0, -999.0, 9.0, 0.0);
uniform vec2 snap_from = vec2(0.0);

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
vec2 h22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float sq2(float x) { return x * x; }
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 - 3.7) * 0.15; }
// the nearest cell's distance and its own number (duckweed fronds)
vec2 cells(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float d = 9.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = h22(i + g);
		vec2 r = g + o * 0.8 + 0.1 - f;
		float dd = dot(r, r);
		if (dd < d) { d = dd; id = h21(i + g + 3.1); }
	}
	return vec2(sqrt(d), id);
}

void fragment() {
	vec2 p = UV * size;
	// --- the water: dark peat, mottled; the sky's pale streaks on it, a slow swell
	float sw = fbm(p * vec2(0.012, 0.03) + vec2(now * 0.03, now * 0.012));
	vec3 col = mix(vec3(0.028, 0.040, 0.026), vec3(0.055, 0.070, 0.040), sw);
	float sky = smoothstep(0.55, 0.85, fbm(p * vec2(0.006, 0.05) + vec2(now * 0.02, 0.0)));
	col += vec3(0.05, 0.065, 0.06) * sky * (0.5 + 0.5 * (1.0 - UV.y));
	// glints: a few points of light winking on the surface
	vec2 gq = p / 9.0 + vec2(now * 0.25, 0.0);
	float gl = step(0.985, h21(floor(gq))) * smoothstep(0.35, 0.0, length(fract(gq) - 0.5)) * (0.5 + 0.5 * sin(now * 3.0 + h21(floor(gq)) * 40.0));
	col += vec3(0.25, 0.3, 0.25) * gl;

	// --- the ripples: rings spreading from where something broke the water
	float rip = 0.0;
	float push = 0.0;      // the duckweed pushed back by a ring's front
	for (int i = 0; i < 10; i++) {
		vec4 r = rings[i];
		float age = now - r.z;
		if (r.w <= 0.0 || age < 0.0 || age > 2.6) continue;
		float d = distance(p, r.xy);
		float R = age * (28.0 + 26.0 * r.w);
		float k = r.w * exp(-age * 1.4);
		rip += k * (exp(-sq2((d - R) / 2.2)) - 0.6 * exp(-sq2((d - R + 5.0) / 2.0)) + 0.5 * exp(-sq2((d - R * 0.6) / 1.8)));
		push = max(push, k * smoothstep(R + 4.0, R - 6.0, d) * smoothstep(0.0, 0.3, age));
		// a bubble breaking at its middle
		col += vec3(0.4, 0.45, 0.4) * r.w * smoothstep(3.0, 1.5, d) * smoothstep(0.35, 0.0, age);
	}

	// --- the head: a dark shape just under the water, its eyes and nostrils up through it
	vec2 D = normalize(dir);
	vec2 S = vec2(-D.y, D.x);
	vec2 q = p - head;
	float along = dot(q, D);
	float lat = dot(q, S);
	float near_head = step(length(q), 120.0);
	float wake = 0.0;
	float clear = 0.0;     // the duckweed parted round it and along its wake
	if (near_head > 0.5 || up > 0.0) {
		// the head under the water: a long capsule, darker water over it
		float cap_a = clamp(along, -85.0, 40.0);
		float hd = length(vec2(along - cap_a, lat));
		float body = smoothstep(19.0, 8.0, hd + (along > 0.0 ? along * 0.14 : 0.0) - (along < -20.0 ? 4.0 : 0.0)) * smoothstep(-85.0, -40.0, along);
		col *= 1.0 - 0.45 * body * clamp(up * 1.6, 0.0, 1.0);
		clear = max(clear, smoothstep(34.0, 18.0, hd) * up);
	}
	// the V of ripples behind it as it drifts
	if (speed > 0.01 && along < 0.0 && along > -150.0) {
		float arm = abs(lat) - (-along) * 0.42;
		float w = sin(along * 0.45 - now * 6.0) * 0.5 + 0.5;
		wake = speed * smoothstep(5.0, 0.0, abs(arm)) * w * smoothstep(-150.0, -20.0, along);
		clear = max(clear, speed * smoothstep(-90.0, -10.0, along) * smoothstep(10.0, 0.0, abs(lat) - (-along) * 0.3));
	}
	rip += wake * 0.7;

	// --- the duckweed: rafts of tiny round fronds, drifting, parted by the head and the rings
	vec2 dp = p + vec2(now * 1.4, sin(now * 0.2) * 3.0);
	float raft = smoothstep(0.48, 0.62, fbm(dp * 0.016 + 4.0)) * (1.0 - clamp(clear + push * 0.8, 0.0, 1.0));
	if (raft > 0.0) {
		vec2 c = cells(dp / 4.2);
		float frond = smoothstep(0.42, 0.3, c.x) * step(0.25, c.y);
		vec3 dw = mix(vec3(0.14, 0.24, 0.06), vec3(0.26, 0.36, 0.09), c.y) * (0.75 + 0.5 * smoothstep(0.3, 0.0, c.x));
		col = mix(col, dw, frond * raft * 0.85);
	}
	col += vec3(0.16, 0.2, 0.17) * max(rip, 0.0) - vec3(0.02) * max(-rip, 0.0);

	// --- above the water: the flat top of its head — a wet, scaled plate just breaking the surface, wide at the eyes,
	// narrowing to the snout — the brow knobs with the eyes in them, the nostrils' knob at its tip
	if (up > 0.0 && length(q) < 70.0) {
		float hw = mix(13.0, 5.5, smoothstep(-6.0, 38.0, along));     // its half-width along it
		float inplate = step(-14.0, along) * step(along, 40.0);
		float pd = abs(lat) - hw;                                      // outside the plate where > 0
		float end_d = max(-14.0 - along, along - 40.0);
		float pe = max(pd, end_d);
		float plate = smoothstep(0.8, -0.8, pe) * up;
		vec2 sp = vec2(along, lat);
		float sc = cells((sp + vec2(now * 0.0, 0.0)) / vec2(3.4, 2.6)).x;
		vec3 skin = mix(vec3(0.05, 0.065, 0.035), vec3(0.13, 0.145, 0.07), smoothstep(0.55, 0.1, sc));
		// wet: the sky's sheen down its middle, darker at its edges where the water laps
		skin += vec3(0.06, 0.07, 0.06) * smoothstep(hw, 0.0, abs(lat)) * (0.6 + 0.4 * sin(along * 0.2 + now));
		skin *= 0.75 + 0.35 * smoothstep(0.0, -4.0, pe);
		col = mix(col, skin, plate * 0.9);
		// the water's edge round it: a bright meniscus and the dark line just outside
		col += vec3(0.16, 0.19, 0.16) * exp(-sq2((pe - 0.6) / 0.9)) * up;
		col *= 1.0 - 0.25 * exp(-sq2((pe - 2.5) / 1.5)) * up;
		// the nostrils' knob
		vec2 nq = q - D * 36.0;
		float nd = length(vec2(dot(nq, D) * 0.9, dot(nq, S)));
		float nr = 5.0 * up;
		float knob = smoothstep(nr + 0.8, nr - 0.6, nd);
		vec3 nc = skin * (0.9 + 0.5 * smoothstep(nr, -nr, dot(nq, vec2(0.7, 0.7))));
		for (int s = -1; s <= 1; s += 2) nc *= 1.0 - 0.85 * smoothstep(1.3, 0.5, length(nq - S * float(s) * 1.7 + D * 0.8));
		col = mix(col, nc, knob);
		// the eyes: a raised brow knob each, the eye set in its back half
		for (int s = -1; s <= 1; s += 2) {
			vec2 c = S * float(s) * 8.5 - D * 2.0;
			vec2 eq = q - c;
			float ea = dot(eq, D);
			float el = dot(eq, S);
			float er = 8.5 * up;
			float d = length(vec2(ea * 0.75, el));
			if (d < er + 1.0) {
				float kn = smoothstep(er + 0.6, er - 0.6, d);
				float ks = cells((eq + head) / 2.0).x;
				vec3 sk = mix(vec3(0.06, 0.075, 0.04), vec3(0.17, 0.18, 0.09), smoothstep(0.5, 0.1, ks));
				sk *= 0.7 + 0.6 * smoothstep(er, -er, ea * 0.6 - el * float(s) * 0.8);    // the knob's round, lit
				// the eye: an almond in the knob's back half, turned a little outward
				vec2 ec = eq + D * 1.6 - look * 1.1;
				float ewa = er * 0.42;
				float ewl = er * 0.3;
				float alm = length(vec2(dot(ec, D) / ewa, dot(ec, S) / ewl));
				float ball = smoothstep(1.08, 0.92, alm);
				float fib = 0.8 + 0.25 * sin(atan(dot(ec, S), dot(ec, D)) * 20.0);
				vec3 ir = iris_col * fib * (0.6 + 0.7 * smoothstep(1.0, 0.0, alm));
				ir += iris_col * 0.35 * smoothstep(1.0, 0.2, alm);
				// the pupil: a slit across the almond's short way, swelling round
				float pw = mix(0.12, 0.55, dilate);
				float pup = smoothstep(pw + 0.08, pw - 0.06, abs(dot(ec, D)) / ewa) * smoothstep(1.0, 0.7, abs(dot(ec, S)) / ewl);
				ir = mix(ir, vec3(0.005), pup);
				// the lids close from the almond's long sides
				float lidm = smoothstep((1.0 - lid) - 0.08, (1.0 - lid) + 0.08, abs(dot(ec, S)) / ewl);
				vec3 e = mix(ir, sk * 0.8, lidm);
				e += vec3(0.9) * smoothstep(0.9, 0.2, length(ec + D * 0.9 + S * 0.7)) * (1.0 - lidm) * 0.7;
				// its dark rim
				e *= 0.55 + 0.45 * smoothstep(1.05, 0.8, alm);
				col = mix(col, mix(sk, e, ball), kn);
				col += vec3(0.14, 0.17, 0.14) * exp(-sq2((d - er * 1.1) / 0.8)) * up * (1.0 - plate);
			}
		}
	}

	// --- the lunge: the jaws burst up out of the water and slam shut on (snap.xy)
	if (snap.w > 0.5 && distance(p, snap.xy) < 90.0) {
		float t = snap.z;
		vec2 J = normalize(snap.xy - snap_from + vec2(0.0001));
		vec2 Jn = vec2(-J.y, J.x);
		vec2 hinge = snap.xy - J * 40.0;
		float open_a = t < 0.16 ? smoothstep(0.0, 0.16, t) * 0.5 : 0.5 * (1.0 - smoothstep(0.16, 0.24, t));
		float vis = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.55, 0.85, t));
		for (int s = -1; s <= 1; s += 2) {
			float a = open_a * float(s);
			vec2 ax = J * cos(a) + Jn * sin(a);
			vec2 an = vec2(-ax.y, ax.x) * float(s);
			vec2 jq = p - hinge;
			float u = dot(jq, ax);
			float v = dot(jq, an);      // towards the other jaw is negative
			float L = 60.0;
			if (u < -6.0 || u > L) continue;
			float w = 13.0 * pow(clamp(1.0 - u / L, 0.0, 1.0), 0.45) + 3.0;
			float inside = smoothstep(w + 0.8, w - 0.6, abs(v + w * 0.15)) * smoothstep(L + 2.0, L - 6.0, u + abs(v) * 0.35);
			float sc = cells((jq + snap.xy) / 2.6).x;
			vec3 jc = mix(vec3(0.06, 0.08, 0.04), vec3(0.17, 0.18, 0.09), smoothstep(0.5, 0.1, sc));
			jc += vec3(0.22, 0.24, 0.16) * smoothstep(w - 2.5, w, v);          // the light on its outer edge
			// the teeth along its inner edge
			// the teeth: cones along its inner edge, sticking out past it
			float tu = fract(u / 7.0) - 0.5;
			float th = (v + w * 0.85);                 // past the inner edge where < 0
			float tooth = step(8.0, u) * step(u, L - 4.0) * step(abs(tu) * 7.0, (th + 4.5) * 0.55) * step(th, 1.5) * step(-4.5, th);
			jc = mix(jc, vec3(0.85, 0.82, 0.7), clamp(tooth, 0.0, 1.0));
			col = mix(col, jc, max(inside, clamp(tooth, 0.0, 1.0)) * vis);
		}
		// the spray: drops thrown up round it
		vec2 sq = (p - snap.xy) / 3.0;
		float drop = step(0.93, h21(floor(sq) + 11.0)) * smoothstep(0.45, 0.1, length(fract(sq) - 0.5));
		float rr = distance(p, snap.xy);
		col += vec3(0.5, 0.55, 0.5) * drop * smoothstep(60.0 * t + 10.0, 20.0 * t, rr) * (1.0 - smoothstep(0.1, 0.6, t));
	}

	COLOR = vec4(col * 0.94, 0.94);
}
