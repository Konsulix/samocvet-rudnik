shader_type canvas_item;
// (14.12) The alligator's lurker (CardLurker), second way: the info panel lies under shallow swamp water. A layer over
// the panel's words, reading the screen under it (a BackBufferCopy over the card): the slate and the words seen
// through the water — wavering with its swell and its rings, peat-tinted, dimmer with depth; the stone's window over
// the panel mirrored in its surface near its top edge (the skull and its head of light, broken by the ripples);
// rafts of duckweed drifting where there are no words.
// The head itself is a layer of its own over this (the same head of light as in the window). The panel's buttons
// stay dry: rectangles where the water is not.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec2 size = vec2(360.0, 260.0);   // the panel, points
uniform vec2 spx = vec2(0.002, 0.001);    // the screen's UV a point
uniform float now = 0.0;
uniform vec4 rings[10];                   // x, y (points), born, strength
uniform vec4 dry[4];                      // the buttons: x, y, w, h (points)
uniform vec4 flag[2];                     // the ribbons' boxes: dry where their own colour is
uniform vec2 head = vec2(-999.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float up = 0.0;
uniform float speed = 0.0;
uniform float sink_k = 0.0;               // a word going under: the water there churned
uniform vec2 sink_at = vec2(-999.0);
uniform vec4 words[8];                    // the words' boxes (points): the mat keeps off them
uniform vec4 trail[24];                   // where it swam: x, y, when, 1
uniform vec4 burst = vec4(-999.0, -999.0, -99.0, 0.0);   // the lunge: the mat blasted away
uniform vec4 bubs[12];                    // bubbles: x, y, born, radius (points) — rising, then popping
uniform float bub_life = 1.6;
uniform vec4 striders[3];                 // water striders: x, y, heading, 1
// (14.12, the user: «just as from a strider — what is hard?») a finger on the water: x, y, strength 0..1 — it shoves
// the fronds off round itself, whole, as a strider does, only wider; gone, they drift back
uniform vec4 finger = vec4(-999.0, -999.0, 0.0, 0.0);
// (14.12, «a long drop — not a circle, not a sausage… let it bend, the duckweed closing more slowly») its way: points
// 5 pt apart (x, y, when) — the drop's tail runs along it, bending as the finger went, narrowing as it ages
uniform vec4 fpath[32];
uniform int fpath_n = 0;
uniform vec4 fpath_box = vec4(1.0, 1.0, -1.0, -1.0);
uniform float fpath_age = 5.0;
uniform vec4 strider_v[3];                // their velocity (points/s), how long since the last push, the sprite's frame
// (14.12, the user: «find it on Sketchfab») the striders are ffishAsia's CC0 scans rendered from above into one strip
// of 256 px frames: 0–6 the giant strider's stroke (its middle legs forward, swept back, forward again), 7 the common
// strider; the head to the left (−x)
uniform sampler2D strider_tex : filter_linear_mipmap, repeat_disable;
uniform float strider_n = 8.0;
uniform float strider_pt = 41.0;          // a frame's side, in points
// (14.12, «eyes from the depth… not clumsy») its head: the RISD Nature Lab's alligator head scan (CC BY) rendered from
// above — rgb its skin, a its height (0 outside, 1 the eyes' tops; corrected so both eyes stand level). The water cuts
// it at a level that drops as it rises: the eye bumps first, then the nostrils and the ridges, then the wet head with
// duckweed draped on it; below the level only a darkness through the peat — and its eyes' shine
uniform sampler2D head_tex : filter_linear_mipmap, repeat_disable;
uniform float head_pt = 110.0;            // the picture's side, in points
uniform vec2 eye1 = vec2(0.612, 0.359);  // the eyes' tops, in the picture
uniform vec2 eye2 = vec2(0.643, 0.552);
uniform float blink = 0.0;                // 1 lids shut
// (14.12, «the head is cut off at the skull») its body under the water: the Darwin Museum's black caiman scan (CC0)
// from above, only its outline — a darkness through the peat behind the head: neck, shoulders, legs, the long tail
// swinging with the beats. Fitted so its eyes are the head's eyes (its snout-to-eyes as the head's)
uniform sampler2D body_tex : filter_linear_mipmap, repeat_disable;
uniform vec2 body_eyes = vec2(0.15, 0.635);   // the caiman's eyes in its picture
uniform float body_len = 480.0;              // the picture's width, in points
uniform float body_asp = 0.375;              // its height / width
uniform float beat = 0.0;                    // the tail's beats
uniform vec4 mud = vec4(-999.0, -999.0, -99.0, 0.0);   // silt churned up by the lunge: x, y, born, strength
uniform float corner = 22.0;
// (15.12) a swamp night (SpecLegend.PAIRS "swamp"): the fireflies over the water — x, y (points), brightness, 1 —
// their lights in it, broken by the swell; and a snapped one's light going out under the water (x, y, when, 1)
uniform vec4 ffs[6];
uniform vec3 ff_col = vec3(0.72, 1.0, 0.3);
uniform vec4 drown = vec4(-999.0, -999.0, -99.0, 0.0);              // the panel's round top corners, points

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 - 3.7) * 0.15; }
float pow2(float x) { return x * x; }
float sw(vec2 p) { return fbm(p * vec2(0.035, 0.05) + vec2(now * 0.12, now * 0.05)) + 0.6 * fbm(p * 0.07 - vec2(now * 0.09, -now * 0.07)); }
// (15.12, lighter) vn at three points at once: the same as three vn(), but the corners' hashes are shared where the
// points lie in one cell (the swell's slope is read 1.5 pt apart — mostly the same cell)
vec3 vn3(vec2 a, vec2 b, vec2 c) {
	vec2 ia = floor(a); vec2 ib = floor(b); vec2 ic = floor(c);
	vec4 ha = vec4(h21(ia), h21(ia + vec2(1, 0)), h21(ia + vec2(0, 1)), h21(ia + vec2(1, 1)));
	vec4 hb = ib == ia ? ha : vec4(h21(ib), h21(ib + vec2(1, 0)), h21(ib + vec2(0, 1)), h21(ib + vec2(1, 1)));
	vec4 hc = ic == ia ? ha : vec4(h21(ic), h21(ic + vec2(1, 0)), h21(ic + vec2(0, 1)), h21(ic + vec2(1, 1)));
	vec2 fa = fract(a); fa = fa * fa * (3.0 - 2.0 * fa);
	vec2 fb = fract(b); fb = fb * fb * (3.0 - 2.0 * fb);
	vec2 fc = fract(c); fc = fc * fc * (3.0 - 2.0 * fc);
	return vec3(mix(mix(ha.x, ha.y, fa.x), mix(ha.z, ha.w, fa.x), fa.y),
		mix(mix(hb.x, hb.y, fb.x), mix(hb.z, hb.w, fb.x), fb.y),
		mix(mix(hc.x, hc.y, fc.x), mix(hc.z, hc.w, fc.x), fc.y));
}
vec3 fbm3(vec2 a, vec2 b, vec2 c) {
	return vn3(a, b, c) * 0.55 + vn3(a * 2.03 + 7.1, b * 2.03 + 7.1, c * 2.03 + 7.1) * 0.3
		+ vn3(a * 4.1 - 3.7, b * 4.1 - 3.7, c * 4.1 - 3.7) * 0.15;
}
// sw at p, p + (1.5, 0) and p + (0, 1.5)
vec3 sw3(vec2 p) {
	vec2 p1 = p + vec2(1.5, 0.0);
	vec2 p2 = p + vec2(0.0, 1.5);
	vec2 s1 = vec2(0.035, 0.05);
	vec2 o1 = vec2(now * 0.12, now * 0.05);
	vec2 o2 = vec2(now * 0.09, -now * 0.07);
	return fbm3(p * s1 + o1, p1 * s1 + o1, p2 * s1 + o1) + 0.6 * fbm3(p * 0.07 - o2, p1 * 0.07 - o2, p2 * 0.07 - o2);
}

// how far a frond whose centre is at q (panel points) is shoved by the striders: out from each, the most at its legs,
// none past ~20 pt; ahead of its glide (the bow) harder
vec2 strider_push(vec2 q, int seg) {
	vec2 d = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		vec4 st = striders[i];
		if (st.w <= 0.0) continue;
		vec2 sq = q - st.xy;
		float r = length(sq);
		if (r > 28.0) continue;
		vec2 v = strider_v[i].xy;
		float sp = length(v);
		vec2 sdir = r > 0.01 ? sq / r : vec2(1.0, 0.0);
		float bow = 1.0 + 0.6 * max(dot(sdir, sp > 1.0 ? v / sp : vec2(0.0)), 0.0) * smoothstep(5.0, 60.0, sp);
		d += sdir * 6.5 * bow * exp(-pow2(r / (10.0 * bow)));
	}
	// the finger: round where it is now…
	vec2 fd = vec2(0.0);
	if (finger.z > 0.0) {
		vec2 sq = q - finger.xy;
		float r = length(sq);
		if (r < 40.0) fd = (r > 0.01 ? sq / r : vec2(1.0, 0.0)) * 9.0 * finger.z * exp(-pow2(r / 13.0));
	}
	// …and its tail along the way it came, the nearest stretch of it (a sum of points made beads)
	if (seg >= 0) {
		float best = 1e9;
		vec2 bd = vec2(0.0);
		for (int j = seg - 1; j <= seg + 1; j++) {
			if (j < 0 || j >= fpath_n - 1) continue;
			vec4 a = fpath[j];
			vec4 b = fpath[j + 1];
			vec2 ab = b.xy - a.xy;
			float h = clamp(dot(q - a.xy, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
			vec2 m = a.xy + ab * h;
			float r = length(q - m);
			if (r < best) {
				best = r;
				float age = clamp((now - mix(a.z, b.z, h)) / fpath_age, 0.0, 1.0);
				float w = 13.0 * pow(1.0 - age, 0.7);
				bd = w > 0.5 ? (r > 0.01 ? (q - m) / r : vec2(1.0, 0.0)) * 9.0 * (1.0 - age * 0.6) * exp(-pow2(r / w)) : vec2(0.0);
			}
		}
		if (length(bd) > length(fd)) fd = bd;
	}
	d += fd;
	return d;
}

// the picture's uv of a panel point: its eyes' middle at the head point, its snout (−x) ahead
vec2 head_uv(vec2 q) {
	vec2 hd = normalize(dir + vec2(0.0001));
	vec2 sd = vec2(-hd.y, hd.x);
	vec2 e = (eye1 + eye2) * 0.5;
	vec2 l = q - head;
	return e + vec2(-dot(l, hd), dot(l, sd)) / head_pt;
}
float head_h(vec2 q) {
	vec2 u = head_uv(q);
	if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return 0.0;
	// (the scan ends in a cut at the neck: the back of the head sinks away so it is never seen)
	return textureLod(head_tex, u, 0.0).a * (1.0 - 0.3 * smoothstep(0.74, 0.97, u.x));
}

void fragment() {
	vec2 p = UV * size;
	// the buttons stay dry
	float dryk = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 b = dry[i];
		// (14.12, a grey frame round the buttons: cut 3 pt wide of them, a square cut round their bevelled corners —
		// the bare slate showed) exactly the button's own shape: a little inside it, its corners cut at 45°
		if (b.z > 0.0) {
			vec2 c = b.xy + b.zw * 0.5;
			vec2 hd = b.zw * 0.5 - 1.5;
			vec2 d = abs(p - c);
			float cham = 8.0;
			if (d.x < hd.x && d.y < hd.y && (d.x - (hd.x - cham)) + (d.y - (hd.y - cham)) < cham) dryk = 1.0;
		}
	}
	// the panel's own shape: its top corners round
	vec2 cq2 = vec2(min(p.x, size.x - p.x), p.y);
	float outside = (cq2.x < corner && cq2.y < corner) ? smoothstep(corner - 0.8, corner + 0.8, length(vec2(corner) - cq2)) : 0.0;
	// (15.12, lighter) a dry button or outside the corner: nothing to draw (the end multiplies all by 0)
	if (dryk >= 1.0 || outside >= 1.0) {
		COLOR = vec4(0.0);
	} else {
		// the swell: a slope from a slow noise; the rings add their own
		vec3 s3 = sw3(p);
		float h0 = s3.x;
		vec2 g = vec2(s3.y - h0, s3.z - h0) / 1.5;
		float rip = 0.0;
		for (int i = 0; i < 10; i++) {
			vec4 r = rings[i];
			float age = now - r.z;
			if (r.w <= 0.0 || age < 0.0 || age > 2.6) continue;
			vec2 dv = p - r.xy;
			float d = length(dv);
			float R = age * (30.0 + 24.0 * r.w);
			float k = r.w * exp(-age * 1.3);
			float z = (d - R) / 3.0;
			float wv = exp(-z * z) * sin(z * 3.0);
			rip += k * wv;
			g += normalize(dv + vec2(0.001)) * wv * k * 0.12;
		}
		// (14.12, the user: «a triangle under the water now and then — left from the ghost») no V of ripples behind it any
		// more: it bent the slate into a wedge; it is seen by its channel in the duckweed
		g *= 1.0 + sink_k * 1.2 * smoothstep(70.0, 20.0, distance(p, sink_at));
		// what is under the water: the slate and the words, bent by its slope
		vec2 bend = g * 14.0;
		vec3 under = textureLod(screen, SCREEN_UV + bend * spx, 0.0).rgb;
		float lum = dot(under, vec3(0.3, 0.55, 0.15));
		// the ribbons: dry by their pixels — coloured silk and brass, where the slate is grey
		for (int i = 0; i < 2; i++) {
			vec4 f = flag[i];
			if (f.z > 0.0 && p.x > f.x && p.x < f.x + f.z && p.y > f.y && p.y < f.y + f.w) {
				vec3 u0 = textureLod(screen, SCREEN_UV, 0.0).rgb;
				float chroma = max(u0.r, max(u0.g, u0.b)) - min(u0.r, min(u0.g, u0.b));
				dryk = max(dryk, smoothstep(0.06, 0.14, chroma));
			}
		}
		// peat: it tints and dims what is under it, the words a little less (they are just under the surface)
		vec3 col = under * mix(vec3(0.42, 0.52, 0.36), vec3(0.78, 0.86, 0.7), smoothstep(0.25, 0.6, lum)) + vec3(0.008, 0.016, 0.008);
		// (14.12, «floating words») the words lie on the water: each throws a soft shadow down onto the silt, off to the
		// lower right (the screen's own copy, a little back up the light, where it is a word's bright letters)
		vec3 sh_u = textureLod(screen, SCREEN_UV - vec2(2.2, 3.2) * spx, 1.5).rgb;
		float sh_l = dot(sh_u, vec3(0.3, 0.55, 0.15));
		col *= 1.0 - 0.45 * smoothstep(0.32, 0.6, sh_l) * (1.0 - smoothstep(0.3, 0.55, lum));
		// the silt the lunge churned up: a brown murk billowing out from the bite, settling over some seconds
		float ma = now - mud.z;
		if (mud.w > 0.0 && ma > 0.0 && ma < 7.0) {
			float mr = 26.0 + 40.0 * (1.0 - exp(-ma * 0.9));
			float md = distance(p, mud.xy) / mr;
			float cloud = smoothstep(1.1, 0.2, md + (fbm(p * 0.06 + vec2(now * 0.2, -now * 0.1)) - 0.5) * 0.9);
			float mk = cloud * smoothstep(0.0, 0.3, ma) * (1.0 - smoothstep(2.5, 7.0, ma));
			col = mix(col, vec3(0.09, 0.075, 0.04) + col * 0.25, mk * 0.75);
		}
		// the window mirrored near the top: the screen above the panel's top edge, turned over, broken by the swell
		float depth = p.y;
		// (squeezed: the skull stands well above the panel — mirrored true, only the dark under it came into the water)
		vec2 ru = vec2(SCREEN_UV.x + bend.x * spx.x * 2.0, SCREEN_UV.y - (1.0 + 3.6) * depth * spx.y - bend.y * spx.y * 6.0);
		float rk = 0.7 * (1.0 - smoothstep(10.0, 80.0, depth)) * (1.0 - smoothstep(0.3, 0.65, lum));
		if (rk > 0.0) {
			vec3 refl = textureLod(screen, ru, 0.0).rgb;
			col = mix(col, refl * vec3(0.85, 0.95, 0.85) * 1.3, rk);
		}
		// --- the duckweed (14.12, «it does not read»: sparse dim dots — now a mat): a carpet of bright fronds over most of
		// the water, dark leads of open water through it; cleared round the words (they float in windows of dark water);
		// a channel cut through it where the lurker swam, closing up again; the mat heaving over it where it is now; a
		// lunge blasts it away in a ring
		// (14.12) it flows: a slow drift and a swirl that changes, the mat turning in it
		vec2 fl = vec2(fbm(p * 0.008 + vec2(now * 0.02, 3.0)), fbm(p * 0.008 + vec2(7.0, -now * 0.025))) - 0.5;
		vec2 dp = p + vec2(now * 0.6, sin(now * 0.13) * 2.0) + fl * 26.0 + g * 6.0;
		// (14.12, «they push the duckweed aside unrealistically» — erased in a circle, then bent into crescents by a warp
		// of the field) the fronds are pushed whole: each frond's own centre is moved out from a strider near it
		// (strider_push), its leaf drawn round the moved centre — open water where it stands, the fronds crowding round
		bool near_strider = finger.z > 0.0 && distance(p, finger.xy) < 40.0;
		// the finger's way: the stretch of it nearest this point (the fronds round here are shoved off it)
		int fseg = -1;
		if (fpath_n > 1 && p.x > fpath_box.x && p.y > fpath_box.y && p.x < fpath_box.z && p.y < fpath_box.w) {
			float best = 1e9;
			for (int j = 0; j < 31; j++) {
				if (j >= fpath_n - 1) break;
				vec2 a = fpath[j].xy;
				vec2 ab = fpath[j + 1].xy - a;
				float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
				float r = length(p - a - ab * h);
				if (r < best) { best = r; fseg = j; }
			}
			if (best < 30.0) near_strider = true; else fseg = -1;
		}
		for (int i = 0; i < 3; i++) {
			if (striders[i].w > 0.0 && distance(p, striders[i].xy) < 32.0) near_strider = true;
		}

		float cov = fbm(dp * 0.011 + 4.0) + 0.3 * fbm(dp * 0.045 + 9.0);
		float mat = smoothstep(0.42, 0.5, cov);
		// (15.12, lighter) the edges' wobble, reckoned only where it can matter: |wn| < 0.5, so past a word's 16 pt or a
		// trail's r + 6 its factor is exactly 1; the lunge's burst wants it everywhere while it lasts
		float ba = now - burst.z;
		bool burst_on = burst.w > 0.0 && ba > 0.0 && ba < 8.0;
		float wn = burst_on ? fbm(p * 0.09 + 2.0) - 0.5 : 0.0;
		bool wn_ok = burst_on;
		float wclear = 1.0;            // 0 in the words' windows: nothing floats over them
		for (int i = 0; i < 8; i++) {
			vec4 w = words[i];
			if (w.z <= 0.0) continue;
			vec2 c = w.xy + w.zw * 0.5;
			vec2 dq = abs(p - c) - w.zw * 0.5;
			float d = length(max(dq, 0.0)) + min(max(dq.x, dq.y), 0.0);
			if (d < 16.0) {
				if (!wn_ok) { wn = fbm(p * 0.09 + 2.0) - 0.5; wn_ok = true; }
				mat *= smoothstep(4.0, 12.0, d + wn * 8.0);
			}
			wclear *= smoothstep(2.0, 9.0, d);
		}
		float wclear_inv = 1.0 - wclear;
		for (int i = 0; i < 23; i++) {
			vec4 a = trail[i];
			vec4 b = trail[i + 1];
			if (a.w <= 0.0 || b.w <= 0.0) continue;
			float age = now - max(a.z, b.z);
			if (age > 16.0) continue;
			vec2 ab = b.xy - a.xy;
			float hh = clamp(dot(p - a.xy, ab) / max(dot(ab, ab), 1e-3), 0.0, 1.0);
			float d = length(p - a.xy - ab * hh);
			float r = 15.0 * (1.0 - smoothstep(3.0, 16.0, age));
			if (d >= r + 6.0) continue;
			if (!wn_ok) { wn = fbm(p * 0.09 + 2.0) - 0.5; wn_ok = true; }
			mat *= smoothstep(r - 4.0, r + 3.0, d + wn * 6.0);
		}
		float heave = 0.0;
		// its head: cut by the water at a level dropping as it rises
		float lvl = mix(1.08, 0.875, up);
		float hh = 0.0;
		float emerge = 0.0;
		float drape = 0.0;
		if (up > 0.0 && distance(p, head) < head_pt * 0.75) {
			hh = head_h(p);
			emerge = hh > 0.0 ? smoothstep(lvl, lvl + 0.012, hh) : 0.0;
			// duckweed left lying on the wet skin: in patches, mostly near the waterline
			// (as on the photo: specks of it all over the head, thicker low down by the water)
			drape = smoothstep(0.38, 0.62, fbm(dp * 0.11 + 5.0)) * (0.5 + 0.5 * (1.0 - smoothstep(lvl + 0.01, lvl + 0.1, hh)));
			mat *= 1.0 - emerge * (1.0 - drape);
			// the mat heaves up round it, just under the surface along its outline
			heave = up * exp(-pow2((hh - lvl + 0.03) / 0.03)) * step(0.001, hh);
			// and shoved off a little round it
			mat *= 1.0 - 0.6 * up * smoothstep(lvl - 0.12, lvl - 0.02, hh) * (1.0 - emerge);
		}
		if (burst_on) {
			float R = 85.0 * (1.0 - exp(-ba * 3.5));
			float d = distance(p, burst.xy) + wn * 10.0;
			float held = 1.0 - smoothstep(2.5, 8.0, ba);
			mat *= 1.0 - (1.0 - smoothstep(R - 14.0, R, d)) * held;
			heave += exp(-pow2((d - R) / 6.0)) * held;
		}
		// bubbles: each pushes the duckweed aside as it comes up
		vec3 bub_c = vec3(0.0);
		float bub_a = 0.0;
		for (int i = 0; i < 12; i++) {
			vec4 b = bubs[i];
			float a = now - b.z;
			if (b.w <= 0.0 || a < 0.0 || a > bub_life + 0.5) continue;
			float d = distance(p, b.xy);
			if (d > b.w * 3.5 + 4.0) continue;
			float grow = smoothstep(0.0, 0.35, a);
			float r = b.w * grow;
			if (a < bub_life) {
				mat *= smoothstep(r * 0.9, r * 1.6 + 1.5, d);
				// a dome of skin: dark rim, the sky in it, a bright point, a thin film of colour
				float k = smoothstep(r + 0.6, r - 0.4, d);
				float rim = smoothstep(r * 0.55, r, d);
				vec3 bc = mix(vec3(0.05, 0.07, 0.05), vec3(0.35, 0.4, 0.36), rim * 0.6) + vec3(0.12, 0.08, 0.16) * rim * rim;
				bc += vec3(1.0) * smoothstep(r * 0.35, 0.0, distance(p, b.xy + vec2(-r, -r) * 0.35)) * 0.9;
				bub_c = mix(bub_c, bc, k);
				bub_a = max(bub_a, k * 0.85);
			} else {
				// popped: a thin ring running out, a few droplets of the film
				float pa = (a - bub_life) / 0.5;
				float R = b.w * (1.0 + pa * 2.5);
				bub_c = mix(bub_c, vec3(0.55, 0.6, 0.55), exp(-pow2((d - R) / 0.6)) * (1.0 - pa));
				bub_a = max(bub_a, exp(-pow2((d - R) / 0.6)) * (1.0 - pa) * 0.8);
			}
		}
		// the fronds: oval leaves scattered irregularly (each cell of 3.2 pt holds one, thrown well off its middle; the
		// nearest of the 3x3 round — not a grid), of all sizes and turns, in the mat densely, thinning at its edge
		vec2 cq = dp / 3.2 + bend * 0.04;
		vec2 ci0 = floor(cq);
		float frond = 0.0;
		vec3 dw = vec3(0.0);
		if (mat > 0.02) {
			int rg = near_strider ? 2 : 1;
			for (int y = -rg; y <= rg; y++) for (int x = -rg; x <= rg; x++) {
				vec2 ci = ci0 + vec2(float(x), float(y));
				// (15.12, lighter) a leaf's middle lies in ci + 0.025..0.975 and it reaches 0.735 at most (rr <= 0.7,
				// e < 1.05): a cell farther than that from here draws nothing — unless a strider or the finger shoves it
				if (!near_strider && length(cq - clamp(cq, ci + 0.025, ci + 0.975)) > 0.74) continue;
				if (h21(ci + 11.0) > mat * 1.08) continue;
				vec2 c = ci + 0.5 + (vec2(h21(ci), h21(ci + 7.0)) - 0.5) * 0.95;
				// shoved by a strider: its centre (in panel points, as near as the flow lets) moved, the leaf with it
				if (near_strider) c += strider_push(p + (c - cq) * 3.2, fseg) / 3.2;
				float rr = mix(0.3, 0.7, pow2(h21(ci + 3.0)));
				vec2 fq = cq - c;
				// (the leaf is no wider than rr: past 1.05 rr from its middle, e >= 1.05 — nothing drawn)
				if (dot(fq, fq) >= pow2(1.05 * rr)) continue;
				float an = h21(ci + 5.0) * 6.283;
				fq = vec2(fq.x * cos(an) - fq.y * sin(an), fq.x * sin(an) + fq.y * cos(an));
				float e = length(fq / vec2(rr, rr * 0.72));
				float on = smoothstep(1.05, 0.7, e);
				if (on > frond) {
					frond = on;
					float sh = h21(ci + 13.0);
					dw = mix(vec3(0.27, 0.43, 0.06), vec3(0.52, 0.62, 0.13), sh) * (1.12 - 0.42 * e);
					dw += vec3(0.25, 0.28, 0.15) * smoothstep(0.45, 0.0, length(fq / rr + vec2(0.25, 0.3))) * 0.6;
				}
			}
		}
		dw *= 1.0 + heave * 0.5;
		// between the fronds of the mat the water is in their shade
		col *= 1.0 - 0.45 * smoothstep(0.2, 0.8, mat);
		col = mix(col, dw, frond);
		// its head: under the level a darkness through the peat; over it the wet scanned skin, lit by its own relief, the
		// draped duckweed staying on top; its eyes gold with a slit, shining up through the water before they break it
		// its body: a long darkness under the peat behind its head, the tail swinging
		if (up > 0.0) {
			vec2 hd2 = normalize(dir + vec2(0.0001));
			vec2 sd2 = vec2(-hd2.y, hd2.x);
			vec2 l2 = p - head;
			vec2 bu = body_eyes + vec2(-dot(l2, hd2) / body_len, dot(l2, sd2) / (body_len * body_asp));
			float tl = clamp((bu.x - 0.3) / 0.7, 0.0, 1.0);
			bu.y += sin(beat * 6.2832 - bu.x * 9.0) * 0.06 * tl * tl;
			if (bu.x > 0.0 && bu.x < 1.0 && bu.y > 0.0 && bu.y < 1.0) {
				// deeper behind the head: neck and shoulders plain, the body sinking away past them (the whole of it,
				// longer than the panel, read as one more dark wedge)
				float back = max(0.0, bu.x - body_eyes.x - 0.06);
				float deep = exp(-back / 0.16);
				float sil = textureLod(body_tex, bu, mix(3.6, 1.8, deep)).r;   // (a grey picture: its outline is its brightness — read as .a it was 1 all over, a dark box)
				col *= 1.0 - 0.5 * sil * up * deep * (1.0 - emerge);
			}
		}
		if (hh > 0.0) {
			float under_k = (1.0 - emerge) * smoothstep(lvl - 0.35, lvl, hh) * up;
			col *= 1.0 - 0.55 * under_k;
			vec2 u = head_uv(p);
			vec3 skin = textureLod(head_tex, u, 0.0).rgb;
			float hx = head_h(p + vec2(1.0, 0.0)) - head_h(p - vec2(1.0, 0.0));
			float hy = head_h(p + vec2(0.0, 1.0)) - head_h(p - vec2(0.0, 1.0));
			vec3 n = normalize(vec3(-hx * 26.0, -hy * 26.0, 1.0));
			vec3 L = normalize(vec3(-0.5, -0.6, 0.62));
			float dif = 0.4 + 0.75 * max(dot(n, L), 0.0);
			float spe = pow(max(dot(reflect(-L, n), vec3(0.0, 0.0, 1.0)), 0.0), 28.0);
			vec3 hc = skin * 1.7 * dif + vec3(0.75, 0.8, 0.7) * spe * 0.55;
			// wet just over the line, a thin bright meniscus where it breaks the water
			hc *= 1.0 - 0.25 * (1.0 - smoothstep(lvl, lvl + 0.04, hh));
			float men = exp(-pow2((hh - lvl) / 0.008));
			// (the words float on the water: they stay on top, riding on its back)
			float wordk = smoothstep(0.33, 0.55, lum) * wclear_inv;
			col = mix(col, hc, emerge * (1.0 - frond * drape) * (1.0 - wordk));
			col += vec3(0.25, 0.3, 0.25) * men * up * 0.6;
		}
		if (up > 0.0) {
			vec2 u = head_uv(p);
			for (int k = 0; k < 2; k++) {
				vec2 ec = k == 0 ? eye1 : eye2;
				vec2 d = (u - ec) * head_pt;          // points from the eye's top
				float r = length(d);
				if (r > 9.0) continue;
				float eh = textureLod(head_tex, ec, 0.0).a;
				float out_k = smoothstep(lvl, lvl + 0.01, eh);
				// (14.12, the user: «the eyes look very clumsy — from this angle it does not look up») from above an alligator's
				// eye looks out sideways: the dome under its heavy lid, and of the iris only a narrow gold crescent on its outer
				// flank, long along the head, its slit pupil a dark stroke across it; a wet glint on the dome
				vec2 hdir = vec2(1.0, 0.0);                     // along the head, in the picture (snout to −x)
				float outs = ec.y < (eye1.y + eye2.y) * 0.5 ? -1.0 : 1.0;
				vec2 lq = vec2(d.x, d.y * outs);                // x along, y outward
				float R = 3.4;
				// the crescent: an ellipse set out on the flank, cut by the lid above (towards the dome's top)
				vec2 cq = (lq - vec2(-0.3, R * 0.62)) / vec2(R * 0.95, R * 0.34);
				float cres = smoothstep(1.0, 0.75, length(cq)) * smoothstep(R * 0.32, R * 0.52, lq.y);
				cres *= 1.0 - blink;
				vec3 ic = mix(vec3(0.62, 0.45, 0.12), vec3(0.85, 0.66, 0.24), smoothstep(-1.0, 1.0, cq.y));
				// the slit: a thin dark stroke across the crescent
				ic = mix(ic, vec3(0.02, 0.015, 0.01), smoothstep(0.38, 0.15, abs(lq.x + 0.3)));
				// the lid's edge: a dark line along the top of the crescent
				ic *= 1.0 - 0.5 * smoothstep(0.35, 0.0, abs(cq.y + 0.75));
				col = mix(col, ic, cres * out_k);
				// the dome: a wet glint high on it
				col += vec3(0.8, 0.85, 0.8) * smoothstep(0.9, 0.0, length(lq - vec2(-0.6, -0.4))) * 0.35 * out_k;
				// from the depth: their shine through the peat, before they break the surface
				float deep = (1.0 - out_k) * smoothstep(lvl - 0.3, lvl, eh) * up * (1.0 - blink);
				col += vec3(0.6, 0.45, 0.12) * exp(-r * r / 9.0) * deep * 0.9;
			}
		}
		// scum: a brownish film on the open water, in drifting patches
		if (mat < 1.0) {
			float scum = smoothstep(0.58, 0.72, fbm(dp * 0.03 + 31.0)) * (1.0 - mat) * 0.35;
			col = mix(col, vec3(0.16, 0.13, 0.06), scum);
		}
		// frogbit: now and then a big round leaf with its notch, glossy, sitting in the mat or at its edge
		{
			vec2 bq = dp / 15.0;
			vec2 bi = floor(bq);
			if (h21(bi + 41.0) < 0.22 * smoothstep(0.1, 0.6, mat + 0.3)) {
				vec2 bc = bi + 0.5 + (vec2(h21(bi + 43.0), h21(bi + 47.0)) - 0.5) * 0.5;
				float br = mix(0.22, 0.34, h21(bi + 53.0));
				vec2 lq = (bq - bc) / br;
				float ba2 = h21(bi + 59.0) * 6.283;
				lq = vec2(lq.x * cos(ba2) - lq.y * sin(ba2), lq.x * sin(ba2) + lq.y * cos(ba2));
				float notch = step(0.0, lq.y) * smoothstep(0.1, 0.0, abs(lq.x) - lq.y * 0.12);
				float leaf = smoothstep(1.0, 0.93, length(lq)) * (1.0 - notch);
				vec3 lc = vec3(0.16, 0.3, 0.07) * (0.8 + 0.4 * (0.5 - lq.y * 0.5));
				lc += vec3(0.35, 0.4, 0.3) * smoothstep(0.5, 0.0, length(lq + vec2(0.35, 0.4))) * 0.5;
				lc *= 1.0 - 0.35 * smoothstep(0.6, 1.0, length(lq));
				col = mix(col * (1.0 - 0.4 * wclear * smoothstep(1.25, 1.0, length(lq - vec2(0.08, -0.1)))), lc, leaf * wclear);
			}
		}
		// the bubbles
		col = mix(col, bub_c, bub_a);
		// water striders: the scan's sprite, turned to its heading; its shadow on the silt below (blurred — the water's
		// depth), its legs catching the light (on the dark water the scan's own dark legs were lost)
		for (int i = 0; i < 3; i++) {
			vec4 st = striders[i];
			if (st.w <= 0.0) continue;
			vec2 sq = p - st.xy;
			float S = strider_pt * (i == 2 ? 0.8 : 1.0);
			if (dot(sq, sq) > S * S * 0.6) continue;
			vec2 hd = vec2(cos(st.z), sin(st.z));
			vec2 sd = vec2(-hd.y, hd.x);
			// the sprite's own frame: its head to −x
			vec2 lq = vec2(dot(sq, hd), dot(sq, sd));
			float fr = floor(strider_v[i].w + 0.5);
			vec2 su = vec2(0.5 - lq.x / S, 0.5 + lq.y / S);
			// the shadow: the same picture a little off and soft, on the bottom
			vec2 so = vec2(dot(vec2(-2.5, 4.0), hd), dot(vec2(-2.5, 4.0), sd));
			vec2 su2 = vec2(0.5 - (lq.x - so.x) / S, 0.5 + (lq.y - so.y) / S);
			if (su2.x > 0.0 && su2.x < 1.0 && su2.y > 0.0 && su2.y < 1.0) {
				float sa = textureLod(strider_tex, vec2((fr + su2.x) / strider_n, su2.y), 1.6).a;
				col *= 1.0 - 0.45 * clamp(sa * 2.5, 0.0, 1.0);
			}
			if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
				vec4 t = texture(strider_tex, vec2((fr + su.x) / strider_n, su.y));
				float a2 = clamp(t.a * 1.6, 0.0, 1.0);
				// thin legs (faint alpha) lit pale; the body keeps its own brown, a little lifted
				float leg = 1.0 - smoothstep(0.35, 0.8, t.a);
				vec3 tc = mix(t.rgb * 1.5 + 0.04, vec3(0.42, 0.44, 0.38), leg * 0.7);
				col = mix(col, tc, a2);
			}
		}
		// the surface: a lamp's glint on the swell's slopes, the rings bright
		float sp = pow(clamp(0.5 + dot(g, normalize(vec2(-0.6, -0.8))) * 6.0, 0.0, 1.0), 6.0);
		col += vec3(0.16, 0.18, 0.15) * sp * (1.0 - frond);
		col += vec3(0.12, 0.14, 0.12) * max(rip, 0.0);
		// (15.12) the fireflies' lights in the open water: a little below each (it hovers over the surface), drawn out
		// down the swell and broken by it — not on the duckweed, which takes their light flat (their own light layer)
		for (int i = 0; i < 6; i++) {
			vec4 f = ffs[i];
			if (f.w <= 0.0) continue;
			vec2 rq = p - (f.xy + vec2(0.0, 13.0)) - g * 70.0 - vec2(0.0, rip * 6.0);
			if (abs(rq.x) > 14.0 || abs(rq.y) > 30.0) continue;
			float glim = exp(-rq.x * rq.x / 6.0 - rq.y * rq.y / 90.0);
			// (breaking into bits along the swell's crests)
			glim *= 0.55 + 0.45 * sin(rq.y * 0.9 + now * 3.0 + g.x * 60.0);
			col += ff_col * glim * f.z * 0.55 * (1.0 - frond);
		}
		// the snapped one: its light down under the water, spreading and dying, flickering
		{
			float age = now - drown.z;
			if (drown.w > 0.0 && age > 0.0 && age < 3.5) {
				vec2 dq = p - drown.xy - vec2(0.0, age * 3.0) - g * 30.0;
				float R = 6.0 + age * 7.0;
				float lk = exp(-dot(dq, dq) / (R * R)) * exp(-age * 1.2) * (0.75 + 0.25 * sin(age * 21.0));
				col += ff_col * lk * 0.9 * (1.0 - 0.55 * frond);
			}
		}
		COLOR = vec4(col, 1.0) * (1.0 - dryk) * (1.0 - outside);
	}
}
