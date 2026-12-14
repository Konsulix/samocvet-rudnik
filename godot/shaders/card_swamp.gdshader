shader_type canvas_item;
// (14.12) The alligator's lurker (CardLurker), second way: the info panel lies under shallow swamp water. A layer over
// the panel's words, reading the screen under it (a BackBufferCopy over the card): the slate and the words seen
// through the water — wavering with its swell and its rings, peat-tinted, dimmer with depth; the stone's window over
// the panel mirrored in its surface near its top edge (the skull and its head of light, broken by the ripples);
// rafts of duckweed drifting where there are no words; a dark shape under the water behind the head (its body).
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
uniform vec4 strider_v[3];                // their velocity (points/s), and how long since the last push
uniform vec4 mud = vec4(-999.0, -999.0, -99.0, 0.0);   // silt churned up by the lunge: x, y, born, strength
uniform float corner = 22.0;              // the panel's round top corners, points

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 - 3.7) * 0.15; }
float pow2(float x) { return x * x; }
float sw(vec2 p) { return fbm(p * vec2(0.035, 0.05) + vec2(now * 0.12, now * 0.05)) + 0.6 * fbm(p * 0.07 - vec2(now * 0.09, -now * 0.07)); }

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
	// the swell: a slope from a slow noise; the rings add their own
	float h0 = sw(p);
	vec2 g = vec2(sw(p + vec2(1.5, 0.0)) - h0, sw(p + vec2(0.0, 1.5)) - h0) / 1.5;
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
	// behind the head, a V of ripples as it drifts
	vec2 D = normalize(dir);
	vec2 S = vec2(-D.y, D.x);
	vec2 q = p - head;
	float along = dot(q, D);
	float lat = dot(q, S);
	if (speed > 0.01 && along < -10.0 && along > -160.0) {
		float arm = abs(lat) - (-along) * 0.42;
		float z = arm / 2.5;
		float wv = exp(-z * z) * sin(along * 0.4 - now * 6.0);
		g += S * sign(lat) * wv * speed * 0.15;
		rip += wv * speed * 0.6;
	}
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
	vec3 refl = textureLod(screen, ru, 0.0).rgb;
	float rk = 0.7 * (1.0 - smoothstep(10.0, 80.0, depth)) * (1.0 - smoothstep(0.3, 0.65, lum));
	col = mix(col, refl * vec3(0.85, 0.95, 0.85) * 1.3, rk);
	// --- the duckweed (14.12, «it does not read»: sparse dim dots — now a mat): a carpet of bright fronds over most of
	// the water, dark leads of open water through it; cleared round the words (they float in windows of dark water);
	// a channel cut through it where the lurker swam, closing up again; the mat heaving over it where it is now; a
	// lunge blasts it away in a ring
	// (14.12) it flows: a slow drift and a swirl that changes, the mat turning in it
	vec2 fl = vec2(fbm(p * 0.008 + vec2(now * 0.02, 3.0)), fbm(p * 0.008 + vec2(7.0, -now * 0.025))) - 0.5;
	vec2 dp = p + vec2(now * 0.6, sin(now * 0.13) * 2.0) + fl * 26.0 + g * 6.0;
	float cov = fbm(dp * 0.011 + 4.0) + 0.3 * fbm(dp * 0.045 + 9.0);
	float mat = smoothstep(0.42, 0.5, cov);
	float wn = fbm(p * 0.09 + 2.0) - 0.5;
	float wclear = 1.0;            // 0 in the words' windows: nothing floats over them
	for (int i = 0; i < 8; i++) {
		vec4 w = words[i];
		if (w.z <= 0.0) continue;
		vec2 c = w.xy + w.zw * 0.5;
		vec2 dq = abs(p - c) - w.zw * 0.5;
		float d = length(max(dq, 0.0)) + min(max(dq.x, dq.y), 0.0);
		mat *= smoothstep(4.0, 12.0, d + wn * 8.0);
		wclear *= smoothstep(2.0, 9.0, d);
	}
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
		mat *= smoothstep(r - 4.0, r + 3.0, d + wn * 6.0);
	}
	float heave = 0.0;
	if (up > 0.0) {
		float d = length(q);
		mat *= mix(1.0, smoothstep(6.0, 16.0, d + wn * 5.0), up);
		heave = up * exp(-pow2((d - 18.0) / 7.0));
	}
	float ba = now - burst.z;
	if (burst.w > 0.0 && ba > 0.0 && ba < 8.0) {
		float R = 85.0 * (1.0 - exp(-ba * 3.5));
		float d = distance(p, burst.xy) + wn * 10.0;
		float held = 1.0 - smoothstep(2.5, 8.0, ba);
		mat *= 1.0 - (1.0 - smoothstep(R - 14.0, R, d)) * held;
		heave += exp(-pow2((d - R) / 6.0)) * held;
	}
	// (14.12, «let the striders push the duckweed aside») each strider pushes the fronds off round its legs, and its
	// glide leaves a short lane of open water behind it that closes up again
	for (int i = 0; i < 3; i++) {
		vec4 st = striders[i];
		if (st.w <= 0.0) continue;
		vec2 sq = p - st.xy;
		if (dot(sq, sq) > 2500.0) continue;
		vec2 v = strider_v[i].xy;
		float sp = length(v);
		vec2 bk = sp > 1.0 ? -v / sp : -vec2(cos(st.z), sin(st.z));
		float along = clamp(dot(sq, bk), 0.0, 10.0 + sp * 0.25);
		float lane = length(sq - bk * along);
		float rr = mix(10.0, 6.0, along / (10.0 + sp * 0.25 + 0.001));
		mat *= smoothstep(rr * 0.65, rr * 1.25, lane);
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
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 ci = ci0 + vec2(float(x), float(y));
			if (h21(ci + 11.0) > mat * 1.08) continue;
			vec2 c = ci + 0.5 + (vec2(h21(ci), h21(ci + 7.0)) - 0.5) * 0.95;
			float rr = mix(0.3, 0.7, pow2(h21(ci + 3.0)));
			float an = h21(ci + 5.0) * 6.283;
			vec2 fq = cq - c;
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
	// scum: a brownish film on the open water, in drifting patches
	float scum = smoothstep(0.58, 0.72, fbm(dp * 0.03 + 31.0)) * (1.0 - mat) * 0.35;
	col = mix(col, vec3(0.16, 0.13, 0.06), scum);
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
	// water striders: a slim body in three parts (head, thorax, the long abdomen), the short front legs held forward,
	// the long middle pair rowing out to the sides, the hind pair trailing; each foot dents the surface — a dimple with
	// a bright rim and its shadow — and only the feet touch the water
	for (int i = 0; i < 3; i++) {
		vec4 st = striders[i];
		if (st.w <= 0.0) continue;
		vec2 sq = p - st.xy;
		if (dot(sq, sq) > 2600.0) continue;
		vec2 hd = vec2(cos(st.z), sin(st.z));
		vec2 sd = vec2(-hd.y, hd.x);
		// (bigger: at its first size it was lost against the dark water)
		vec2 lq = vec2(dot(sq, hd), dot(sq, sd)) / 1.9;
		float since = strider_v[i].z;
		// the stroke: the middle legs sweep back on a push and come forward again as it glides
		float row = exp(-since * 5.0);
		// the body's shadow on the silt, off to one side, and the body
		float shb = smoothstep(1.0, 0.3, length((lq - vec2(-1.0, 2.2)) / vec2(4.5, 1.4)));
		col *= 1.0 - 0.25 * shb;
		float eh = length((lq - vec2(3.7, 0.0)) / vec2(1.05, 0.85));
		float et = length((lq - vec2(1.7, 0.0)) / vec2(1.6, 1.05));
		float ea = length((lq - vec2(-2.3, 0.0)) / vec2(3.2, 0.85));
		float e3 = min(eh, min(et, ea));
		float body = smoothstep(1.0, 0.82, e3);
		// a dark edge round a brown-grey body, lit from above-left, a glint along the back
		vec3 bc = mix(vec3(0.36, 0.31, 0.22), vec3(0.14, 0.12, 0.08), smoothstep(-0.6, 0.7, lq.y));
		bc = mix(bc, vec3(0.04, 0.035, 0.03), smoothstep(0.62, 0.95, e3));
		bc += vec3(0.4, 0.38, 0.32) * smoothstep(0.3, 0.0, abs(lq.y + 0.3)) * smoothstep(4.0, 0.0, abs(lq.x - 0.6)) * 0.55;
		// the eyes: two dark beads on the head
		bc = mix(bc, vec3(0.02), smoothstep(0.45, 0.25, length(vec2(lq.x - 4.0, abs(lq.y) - 0.55))));
		col = mix(col, bc, body);
		// the legs: two joints each, thin, a little bent — and the dimple under each foot
		for (int k = 0; k < 6; k++) {
			float side = (k % 2 == 0) ? 1.0 : -1.0;
			int pair = k / 2;
			vec2 hip = pair == 0 ? vec2(2.6, 0.4) : (pair == 1 ? vec2(1.4, 0.6) : vec2(0.8, 0.5));
			vec2 knee;
			vec2 foot;
			if (pair == 0) { knee = vec2(4.6, 1.6); foot = vec2(5.4, 1.4); }
			else if (pair == 1) { knee = vec2(2.6 - row * 1.5, 5.0); foot = vec2(1.5 - row * 4.5, 11.5); }
			else { knee = vec2(-1.0, 3.6); foot = vec2(-7.5, 6.5); }
			hip.y *= side; knee.y *= side; foot.y *= side;
			float lw = pair == 0 ? 0.32 : 0.26;
			vec2 a1 = knee - hip;
			float h1 = clamp(dot(lq - hip, a1) / dot(a1, a1), 0.0, 1.0);
			vec2 a2 = foot - knee;
			float h2l = clamp(dot(lq - knee, a2) / dot(a2, a2), 0.0, 1.0);
			float dl = min(length(lq - hip - a1 * h1), length(lq - knee - a2 * h2l));
			col = mix(col, vec3(0.16, 0.14, 0.1), smoothstep(lw + 0.3, lw, dl));
			if (pair > 0) {
				// the dent: the water pressed down round the foot — dark inside, a bright ring, a shadow on the silt
				float dd = length(lq - foot);
				float dr = pair == 1 ? 1.7 : 1.4;
				// (a lens, not a ring: bright on the side towards the light, dark on the other — it read as a bubble)
				vec2 fd = (lq - foot) / max(dd, 0.001);
				float lit = 0.5 + 0.5 * dot(fd, vec2(-0.6, -0.8));
				col *= 1.0 - 0.3 * smoothstep(dr, dr * 0.2, dd);
				col += vec3(0.4, 0.45, 0.4) * exp(-pow2((dd - dr) / 0.45)) * lit * 0.8;
				col *= 1.0 - 0.25 * exp(-pow2((dd - dr) / 0.5)) * (1.0 - lit);
				col *= 1.0 - 0.2 * smoothstep(dr * 1.6, dr * 0.5, length(lq - foot - vec2(-0.8, 2.6)));
			}
		}
	}
	// the surface: a lamp's glint on the swell's slopes, the rings bright
	float sp = pow(clamp(0.5 + dot(g, normalize(vec2(-0.6, -0.8))) * 6.0, 0.0, 1.0), 6.0);
	col += vec3(0.16, 0.18, 0.15) * sp * (1.0 - frond);
	col += vec3(0.12, 0.14, 0.12) * max(rip, 0.0);
	// the panel's own shape: its top corners round
	vec2 cq2 = vec2(min(p.x, size.x - p.x), p.y);
	float outside = (cq2.x < corner && cq2.y < corner) ? smoothstep(corner - 0.8, corner + 0.8, length(vec2(corner) - cq2)) : 0.0;
	COLOR = vec4(col, 1.0) * (1.0 - dryk) * (1.0 - outside);
}
