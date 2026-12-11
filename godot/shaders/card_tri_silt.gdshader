shader_type canvas_item;
// (11.12) The awakened trilobite's card (CardTrilobite): the info panel's slate gone to soft sea-floor silt (over the
// slate, under the words), the furrow a living trilobite ploughs through it — two lobes of scratches in chevrons,
// as the trace fossils Cruziana — fresh and pale, then turning to stone as you watch; its own shadow on the silt
// under it, and the shadow of a hunter gliding over it now and then.
uniform vec2 size = vec2(300.0, 200.0);
uniform float silt = 0.0;
uniform float now = 0.0;
uniform int n = 0;
uniform vec4 pts[128];       // x, y, born (negative, -t - 1: a fresh path starts here), the length along the path so far
uniform vec4 cbox[16];       // each eight points' box (min xy, max xy), widened by the furrow
uniform float tw = 10.0;     // the furrow's half width (pt)
uniform vec4 bugs[4];              // each crawler: x, y, heading x, heading y (x < -900: none)
uniform vec4 bug_up = vec4(0.0);   // how high each is off the silt (rolled up: a ball, its shadow rounder)
uniform float bug_r = 20.0;
uniform vec4 hunt = vec4(-999.0);  // the hunter's shadow: x, y, heading x, heading y
uniform float hunt_k = 0.0;
uniform float hunt_len = 150.0;
uniform sampler2D sand_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_c : source_color, filter_linear_mipmap, repeat_enable;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

// asymmetric ripple marks: a long gentle stoss side, a short steep lee, crests bent by the current
float ripple(vec2 p) {
	float w = vn(p * 0.018) * 34.0 + vn(p * 0.05) * 6.0;
	float ph = fract((p.x * 0.8 + p.y * 0.3 + w) / 24.0);
	return ph < 0.75 ? smoothstep(0.0, 0.75, ph) * 2.0 - 1.0 : 1.0 - 2.0 * smoothstep(0.75, 1.0, ph);
}
float floor_h(vec2 p) {
	float h = texture(sand_h, p / 170.0).r * 1.2 + texture(sand_h, p / 61.0 + 0.37).r * 0.5;
	h += ripple(p) * 0.32 * (0.5 + 0.5 * vn(p * 0.01));
	h += vn(p * 0.012) * 1.5;
	// burrows: a hole with a little raised rim, here and there
	vec2 c = floor(p / 26.0);
	vec2 o = (c + vec2(h2(c), h2(c + 2.3)) * 0.7 + 0.15) * 26.0;
	float r = length(p - o);
	float on = step(0.72, h2(c + 9.1));
	h += on * (exp(-pow((r - 2.6) / 1.1, 2.0)) * 0.5 - exp(-pow(r / 1.6, 2.0)) * 1.6);
	return h;
}
float caust(vec2 q) {
	vec2 a = q, b = q * 1.3 + 2.0;
	return 0.5 + 0.25 * (sin(a.x + sin(a.y * 1.3)) + sin(b.y + sin(b.x * 0.9)));
}

void fragment() {
	vec2 p = UV * size;
	vec4 outc = vec4(0.0);
	// (11.12) the floor of a deep sea: fine silt over a sand scan's grain, in asymmetric ripple marks bent by the
	// current, a soft heave, little burrows with their rims, shell grit gathered in the troughs; lit from above
	// through the water, a slow faint play of light over it, motes of marine snow drifting down
	if (silt > 0.0) {
		float h0 = floor_h(p);
		vec2 gr = vec2(floor_h(p + vec2(0.7, 0.0)) - h0, floor_h(p + vec2(0.0, 0.7)) - h0) / 0.7;
		vec3 nrm = normalize(vec3(-gr * 1.6, 1.0));
		vec3 L = normalize(vec3(-0.45, -0.55, 0.7));
		float dif = clamp(dot(nrm, L), 0.0, 1.0);
		float lum = dot(texture(sand_c, p / 170.0).rgb, vec3(0.33));
		vec3 sc = mix(vec3(0.09, 0.105, 0.1), vec3(0.27, 0.29, 0.26), clamp(lum * 1.4 - 0.2, 0.0, 1.0));
		sc *= 0.45 + 0.85 * dif;
		// the troughs hold the shell grit: pale specks, a few bigger flakes
		float trough = 1.0 - smoothstep(-0.2, 0.3, ripple(p));
		// (round, each its own size, not pixels)
		vec2 gcell = floor(p / 3.2);
		vec2 gq = p / 3.2 - gcell - (vec2(h2(gcell + 4.1), h2(gcell + 8.3)) * 0.6 + 0.2);
		float gr_r = 0.1 + 0.18 * h2(gcell + 6.6);
		float grit = step(0.93 - 0.05 * trough, h2(gcell)) * (1.0 - smoothstep(gr_r * 0.6, gr_r, length(gq * vec2(1.0, 1.4))));
		sc = mix(sc, vec3(0.55, 0.55, 0.5), grit * 0.6);
		// the play of light from above
		float cs = caust(p * 0.045 + vec2(now * 0.05, now * 0.03)) * caust(p * 0.031 - vec2(now * 0.04, -now * 0.02));
		sc += vec3(0.1, 0.18, 0.2) * pow(cs, 2.0) * 0.6;
		// marine snow: motes sinking, swaying
		for (int k = 0; k < 2; k++) {
			float sp = 3.0 + float(k) * 2.0;
			vec2 q = p / (14.0 + float(k) * 9.0) + vec2(sin(now * 0.3 + float(k)) * 0.2, -now / sp * 0.6);
			vec2 cid = floor(q);
			vec2 f = fract(q) - vec2(h2(cid), h2(cid + 1.7)) * 0.8 - 0.1;
			float on = step(0.7, h2(cid + 5.3));
			sc += vec3(0.5, 0.55, 0.55) * on * (1.0 - smoothstep(0.02, 0.07, length(f))) * (0.25 - 0.08 * float(k));
		}
		// deeper toward the edges and the bottom
		float ed = min(min(p.x, size.x - p.x), min(p.y, size.y - p.y));
		sc *= mix(0.55, 1.0, smoothstep(0.0, 28.0, ed)) * mix(1.0, 0.8, smoothstep(0.4, 1.0, UV.y));
		outc = vec4(sc, silt);
	}
	// the furrow it ploughed: the nearest stretch of its path
	float best = 1e9;
	float al = 0.0;
	float side = 0.0;
	float born = 0.0;
	for (int c = 0; c < 16; c++) {
		if (c * 8 >= n - 1) break;
		vec4 b = cbox[c];
		if (p.x < b.x || p.y < b.y || p.x > b.z || p.y > b.w) continue;
		for (int k = 0; k < 8; k++) {
			int i = c * 8 + k;
			if (i + 1 >= n) break;
			vec4 a = pts[i];
			vec4 e = pts[i + 1];
			if (e.z < 0.0) continue;    // a fresh path starts at e: no stretch from a to it
			vec2 d = e.xy - a.xy;
			float L = max(length(d), 0.001);
			vec2 t = d / L;
			float s = clamp(dot(p - a.xy, t), 0.0, L);
			vec2 q = p - (a.xy + t * s);
			float dd = length(q);
			if (dd < best) {
				best = dd;
				al = a.w + s;
				side = q.x * t.y - q.y * t.x;
				// (a path's first point carries its time as -t - 1: its own age still)
				born = mix(a.z < 0.0 ? -a.z - 1.0 : a.z, e.z, s / L);
			}
		}
	}
	if (best < tw * 2.0) {
		float age = now - max(born, 0.0);
		// (its width wanders as it went, deeper and shallower)
		float wk = 0.8 + 0.35 * vn(vec2(al * 0.05, 3.7)) + 0.1 * vn(vec2(al * 0.3, 9.1));
		float x = side / (tw * wk);     // -1 .. 1 across
		float ax = abs(x);
		// a Cruziana: two rounded lobes side by side, a thin furrow down their middle, the silt heaped at the edges;
		// each lobe scored with the legs' scratches in a V, its point forward
		float u = (ax - 0.52) / 0.44;
		float ridge = max(0.0, 1.0 - u * u);
		float mid = 1.0 - smoothstep(0.0, 0.12, ax);
		float bank = smoothstep(1.3, 1.02, ax) * smoothstep(0.88, 1.02, ax);
		float per = 3.2;
		// each scratch its own: some missing, some short, a little askew
		float sa = (al - ax * tw * (0.75 + 0.2 * sign(x))) / per;
		float sid = floor(sa) + (x > 0.0 ? 101.0 : 0.0);
		float sc = fract(sa + (h2(vec2(sid, 1.3)) - 0.5) * 0.25);
		float keep = step(0.22, h2(vec2(sid, 7.7))) * smoothstep(0.95, 0.6 + 0.35 * h2(vec2(sid, 3.1)), ax);
		float scratch = (1.0 - smoothstep(0.0, 0.16, min(sc, 1.0 - sc))) * ridge * keep;
		// light from the upper left, across: the slope of the lobe toward it lit, away from it dark
		float slope = -2.0 * u / 0.44 * sign(x);           // d(height)/d(across)
		float lit = clamp(0.55 + 0.22 * slope * ridge - 0.5 * mid - 0.35 * scratch + 0.25 * bank, 0.0, 1.0);
		// fresh: pale stirred silt; turning to stone over a few seconds: dark slate, crisp, a warm rust in its furrow
		float stone = smoothstep(2.0, 7.0, age);
		vec3 fresh = mix(vec3(0.14, 0.13, 0.1), vec3(0.58, 0.54, 0.44), lit);
		vec3 rock = mix(vec3(0.06, 0.06, 0.065), vec3(0.44, 0.42, 0.39), lit) + vec3(0.1, 0.05, 0.0) * mid;
		vec3 tc = mix(fresh, rock, stone);
		float a = clamp(max(max(ridge, mid), bank * 0.8) * mix(0.85, 0.95, stone), 0.0, 1.0);
		a *= smoothstep(0.0, 0.6, age + 0.6) * smoothstep(tw * 2.0, tw * 1.5, best) * (1.0 - smoothstep(30.0, 45.0, age));
		outc.rgb = mix(outc.rgb, tc, a / max(outc.a + a * (1.0 - outc.a), 0.001));
		outc.a = outc.a + a * (1.0 - outc.a);
		float rim = bank;
		// a thin bright line where the hardened edge catches the light
		outc.rgb += vec3(0.2, 0.18, 0.15) * stone * rim * step(0.0, -side) * 0.6;
	}
	// each one's own shadow under it
	for (int b = 0; b < 4; b++) {
		vec4 bug = bugs[b];
		if (bug.x < -900.0) continue;
		float up = bug_up[b];
		vec2 hd = normalize(bug.zw + vec2(0.0001));
		vec2 q = p - bug.xy - vec2(2.0, 3.5) * (1.0 + up * 1.5);
		vec2 lq = vec2(dot(q, vec2(hd.y, -hd.x)), dot(q, hd));
		float r = length(lq / vec2(bug_r * mix(0.62, 0.8, up), bug_r * mix(1.0, 0.8, up)));
		float sh = (1.0 - smoothstep(0.55, 1.15, r)) * mix(0.55, 0.38, up);
		outc.rgb = mix(outc.rgb, vec3(0.0), sh / max(outc.a + sh * (1.0 - outc.a), 0.001));
		outc.a = outc.a + sh * (1.0 - outc.a);
	}
	// the hunter's shadow sliding over: a long body fringed with flaps, two arms curled out in front, soft
	if (hunt_k > 0.0) {
		vec2 hd = normalize(hunt.zw + vec2(0.0001));
		vec2 q = p - hunt.xy;
		float al2 = dot(q, hd) / hunt_len;                 // -0.5 tail .. 0.5 head
		float ac = dot(q, vec2(hd.y, -hd.x)) / hunt_len;
		// (soft, as a shadow come down through water: a flapping body, a tail fan, two arms curled before it)
		float wob = 0.06 * sin(al2 * 18.0 - now * 5.0);
		float w = 0.19 * sqrt(max(0.0, 1.0 - pow(al2 / 0.5, 2.0))) * (1.0 + wob);
		float body = 1.0 - smoothstep(w - 0.05, w + 0.08, abs(ac));
		float fan = 1.0 - smoothstep(0.02, 0.14, length(vec2(al2 + 0.56, ac * 0.7)));
		float arms = 0.0;
		for (int s = -1; s <= 1; s += 2) {
			vec2 aq = vec2(al2, ac) - vec2(0.58, float(s) * 0.05);
			arms = max(arms, (1.0 - smoothstep(0.01, 0.05, abs(length(aq) - 0.08))) * step(0.0, aq.x + 0.02));
		}
		float sh = max(max(body, fan), arms * 0.8) * 0.42 * hunt_k;
		outc.rgb = mix(outc.rgb, vec3(0.0), sh / max(outc.a + sh * (1.0 - outc.a), 0.001));
		outc.a = outc.a + sh * (1.0 - outc.a);
	}
	COLOR = outc;
}
