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
uniform vec4 hollows[4];           // where one lay buried and rose: x, y, heading
uniform vec4 hollow_k = vec4(0.0);
// (the cover pass: the same floor drawn again over the crawlers where one is burying itself or rising — the silt
// closing over it, heaped in a little mound, a puff of it round)
uniform bool cover_pass = false;
uniform vec4 digs[4];              // x, y, heading
uniform vec4 dig_k = vec4(0.0);    // how far under it is
uniform vec4 puff = vec4(-99.0);   // the puff's age (s)
uniform vec4 puff_at[4];           // where each puffed
uniform vec4 tap = vec4(-999.0, -999.0, -99.0, 0.0);   // the last tap: x, y, when
uniform vec4 hunt = vec4(-999.0);  // the hunter's shadow: x, y, heading x, heading y
uniform float hunt_k = 0.0;
uniform float hunt_len = 150.0;
// (15.12) a Cambrian night (SpecLegend.PAIRS "cambrian"): the jellies drifting over — x, y, radius (pt), how far out —
// their glow a soft pool on the silt, the plankton under them waking
uniform vec4 jel[4];
uniform sampler2D hunt_tex : filter_linear;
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

// the hunter's shadow at p: its own silhouette (the stone's anomalocaris seen from above), softened as a shadow come
// down through water (11.12, the user: the drawn one's arms curled like tentacles)
float hunt_sil(vec2 p) {
	vec2 hd = normalize(hunt.zw + vec2(0.0001));
	vec2 q = p - hunt.xy;
	float al2 = dot(q, hd) / hunt_len;                 // -0.5 tail .. 0.5 head
	float ac = dot(q, vec2(hd.y, -hd.x)) / hunt_len;
	vec2 uv = vec2(0.5 + ac, 0.5 - al2);
	if (uv.x < -0.05 || uv.x > 1.05 || uv.y < -0.05 || uv.y > 1.05) return 0.0;
	float sil = 0.0;
	for (int k = 0; k < 9; k++) {
		vec2 o = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0) * 0.008;
		sil += texture(hunt_tex, uv + o).a;
	}
	sil /= 9.0;
	return sil * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
}

void fragment() {
	vec2 p = UV * size;
	vec4 outc = vec4(0.0);
	vec4 cov_out = vec4(0.0);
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
		if (cover_pass) {
			float cov = 0.0;
			float cloud = 0.0;
			for (int b = 0; b < 4; b++) {
				vec4 dg = digs[b];
				if (dg.x < -900.0) continue;
				vec2 hd = normalize(dg.zw + vec2(0.0001));
				vec2 q = p - dg.xy;
				vec2 lq = vec2(dot(q, vec2(hd.y, -hd.x)), dot(q, hd)) / vec2(bug_r * 0.7, bug_r * 1.05);
				float r = length(lq);
				// the silt closes in from its edges, raggedly, as it sinks
				float k = dig_k[b];
				// (covered: what lies further out than the edge, the edge closing in toward its middle as it sinks)
				float edge = 1.1 - k * 1.25 + 0.2 * (vn(p * 0.35) - 0.5);
				cov = max(cov, smoothstep(edge - 0.07, edge + 0.07, r) * (1.0 - smoothstep(1.3, 1.6, r)) * smoothstep(0.0, 0.05, k));
				// a little mound over it once under
				float mound = (1.0 - smoothstep(0.3, 1.1, r)) * k;
				outc.rgb *= 1.0 + 0.6 * mound * clamp(0.5 - lq.x * 0.6 - lq.y * 0.4, 0.0, 1.0);
				// the puff: a soft cloud of silt rising and spreading, thinning
				float pa = puff[b];
				if (pa >= 0.0 && pa < 3.0) {
					float rr = length(q) / (bug_r * (0.9 + pa * 1.1));
					cloud = max(cloud, (1.0 - smoothstep(0.2, 1.0, rr)) * (0.55 + 0.45 * vn(p * 0.12 + pa)) * (1.0 - smoothstep(0.6, 3.0, pa)));
				}
			}
			cov_out = vec4(mix(outc.rgb, vec3(0.42, 0.43, 0.38), cloud * 0.75), max(cov, cloud * 0.85));
		}
	}
	float stir = 0.0;      // how hard the floor here is stirred: its plankton lights
	if (!cover_pass) {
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
	// (11.12, the user: the furrows looked silly) a walking trace, as Diplichnites: no ploughed furrow, only its
	// legs' prints in the silt — two rows of little dimples either side of its path, each a short slanted dab, a dark
	// pit with its rim lit; fresh and sharp, slowly softening back into the silt
	if (best < tw * 1.3) {
		float age = now - max(born, 0.0);
		float x = side / tw;
		float ax = abs(x);
		stir += (1.0 - smoothstep(0.0, 2.2, age)) * (1.0 - smoothstep(0.7, 1.3, ax)) * 0.9;
		float row = 1.0 - smoothstep(0.12, 0.3, abs(ax - 0.62));
		// the prints along each row: the rows out of step, each print its own (some missing, some smudged)
		float per = 2.4;
		float sa = al / per + (x > 0.0 ? 0.5 : 0.0);
		float sid = floor(sa) + (x > 0.0 ? 101.0 : 0.0);
		float f = fract(sa) - 0.5 - (h2(vec2(sid, 2.1)) - 0.5) * 0.3;
		float along = 1.0 - smoothstep(0.12, 0.3, abs(f + (ax - 0.62) * 0.8 * sign(x)));
		float keep = step(0.2, h2(vec2(sid, 5.5)));
		float pit = row * along * keep;
		float lit = clamp(0.5 - 0.6 * pit + 0.35 * row * (1.0 - along) * keep * step(0.0, f), 0.0, 1.0);
		vec3 tc = mix(vec3(0.07, 0.075, 0.07), vec3(0.42, 0.42, 0.37), lit);
		float a = max(pit * 0.85, row * keep * 0.18) * smoothstep(0.0, 0.5, age + 0.5) * (1.0 - smoothstep(18.0, 30.0, age));
		outc.rgb = mix(outc.rgb, tc, a / max(outc.a + a * (1.0 - outc.a), 0.001));
		outc.a = outc.a + a * (1.0 - outc.a);
	}
	// where one lay buried and rose again: its resting hollow, as Rusophycus — two shallow lobes side by side with a
	// groove between, scratched across, the silt heaped round, slowly filling in
	for (int h = 0; h < 4; h++) {
		vec4 ho = hollows[h];
		float hk = hollow_k[h];
		if (hk <= 0.0) continue;
		vec2 hd = normalize(ho.zw + vec2(0.0001));
		vec2 q = p - ho.xy;
		vec2 lq = vec2(dot(q, vec2(hd.y, -hd.x)), dot(q, hd)) / vec2(bug_r * 0.62, bug_r * 0.95);
		float r = length(lq);
		if (r > 1.5) continue;
		float lobe = (1.0 - smoothstep(0.6, 1.0, r)) * smoothstep(0.0, 0.2, abs(lq.x));
		float bank = smoothstep(1.4, 1.05, r) * smoothstep(0.85, 1.05, r);
		float scr = 0.5 + 0.5 * sin(lq.y * 26.0 + abs(lq.x) * 8.0);
		float lit = clamp(0.5 - 0.35 * lobe * sign(lq.x) - 0.2 * lobe * scr + 0.3 * bank, 0.0, 1.0);
		vec3 tc = mix(vec3(0.07, 0.075, 0.07), vec3(0.44, 0.43, 0.38), lit);
		float a = max(lobe * 0.8, bank * 0.5) * hk;
		outc.rgb = mix(outc.rgb, tc, a / max(outc.a + a * (1.0 - outc.a), 0.001));
		outc.a = outc.a + a * (1.0 - outc.a);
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
	// the hunter's shadow sliding over: here only the plankton it stirs; the shadow itself is laid by the cover pass,
	// over the crawlers and the silt they burrow under (12.12, the user: it lay under the silt of a burrowed one)
	if (hunt_k > 0.0) {
		float sil = hunt_sil(p);
		stir += hunt_k * (sil * 0.7 + smoothstep(0.05, 0.3, sil) * (1.0 - smoothstep(0.4, 0.8, sil)) * 1.2);
	}
	float pool = 0.0;
	for (int j = 0; j < 4; j++) {
		vec4 q = jel[j];
		if (q.w <= 0.0) continue;
		float jr = length(p - q.xy) / max(q.z, 1.0);
		if (jr > 3.0) continue;
		stir += q.w * (1.0 - smoothstep(0.2, 1.6, jr)) * 1.3;
		pool += q.w * exp(-jr * jr * 0.9);
	}
	// a puff of silt as one burrows or rises, and a finger's tap: the plankton round them stirred
	for (int b = 0; b < 4; b++) {
		float pa = puff[b];
		if (pa < 0.0 || pa > 3.0) continue;
		float rr = length(p - puff_at[b].xy) / (bug_r * (1.0 + pa * 1.2));
		stir += (1.0 - smoothstep(0.3, 1.2, rr)) * (1.0 - smoothstep(0.5, 3.0, pa)) * 1.2;
	}
	float ta = now - tap.z;
	if (ta >= 0.0 && ta < 2.5) {
		float tr = length(p - tap.xy);
		// a ring running out from the finger, the middle lit too
		stir += (1.0 - smoothstep(0.0, 9.0, abs(tr - ta * 45.0))) * (1.0 - smoothstep(0.8, 2.5, ta)) * 1.4;
		stir += (1.0 - smoothstep(0.0, 22.0, tr)) * (1.0 - smoothstep(0.0, 1.5, ta)) * 0.8;
	}
	// (11.12, the deep-sea glow moved here from the frame and the stone, with the user) the plankton in the silt:
	// cold sparks where it is stirred, each its own flicker, a soft haze round them; a rare idle twinkle
	vec2 pc = floor(p / 3.6);
	vec2 pq = p / 3.6 - pc - (vec2(h2(pc + 1.7), h2(pc + 5.3)) * 0.7 + 0.15);
	float fl = 0.5 + 0.5 * sin(now * (5.0 + 6.0 * h2(pc + 9.9)) + h2(pc) * 6.28);
	float spk = (1.0 - smoothstep(0.03, 0.14, length(pq))) * step(0.45, h2(pc + 3.3));
	float idle = step(0.985, h2(pc + floor(now * 0.7) * 0.37)) * 0.25;
	float lit = clamp(stir, 0.0, 1.5);
	vec3 glow_c = vec3(0.3, 1.0, 0.85);
	vec3 add = glow_c * (spk * (lit * 1.6 + idle) * fl + lit * 0.07);
	add += vec3(0.42, 0.55, 1.0) * pool * 0.3;
	outc.rgb += add / max(outc.a, 0.001) * step(0.001, outc.a);
	}
	if (cover_pass && hunt_k > 0.0) {
		// the shadow over all of it: the floor, the crawlers, the silt closed over one; the words stay above
		float sh = hunt_sil(p) * 0.6 * hunt_k;
		cov_out.rgb = mix(cov_out.rgb, vec3(0.0), sh / max(cov_out.a + sh * (1.0 - cov_out.a), 0.001));
		cov_out.a = cov_out.a + sh * (1.0 - cov_out.a);
	}
	COLOR = cover_pass ? cov_out : outc;
}
