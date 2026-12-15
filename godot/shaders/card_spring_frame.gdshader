shader_type canvas_item;
render_mode blend_premul_alpha;
// (15.12) The fern's spring (CardSpring): the card's frame turned to stone, with moss in spring.
//  - The brass band round the card (inside its rounded outline, outside the stone's window) and the ribbon over the
//    panel are stone: a scan of rock (rock_face_03, its colour and its normal map), cooled to the fern's grey shale,
//    lit from the upper left by its own relief.
//  - Along both edges of the stone, boulders of the same rock grow out of it (`stone`: discs on a jittered grid whose
//    centres lie on the stone's edge, joined to it smoothly, each a dome) — over the card's outer edge, over the
//    window's, a little down over the panel; they cast a soft shadow down and to the right.
//  - Spring cracks the stone from the clumps' roots outward (`crack_r`: a network of fissures), and moss (a scan,
//    concrete_moss) grows out of the cracks and over the boulders (`moss_r`), in raised cushions with a hairy fringe
//    hanging over the stone's edges; as the spring goes it browns (`dry`), draws back, and the cracks close.
// Premultiplied. Lengths in the card's points; the layer is `pad` larger than the card on every side.

uniform vec2 size = vec2(360.0, 600.0);
uniform float pad = 12.0;
uniform float r = 19.5;
uniform float frame_in = 7.0;
uniform float win_r = 15.0;
uniform float now = 0.0;
uniform vec4 panel = vec4(0.0);    // the info panel in the card's points: x, y, width
uniform float panel_r = 22.0;
uniform vec2 rim_x = vec2(9.0, 351.0);
uniform float rim_w = 5.6;
uniform float rim_up = 46.0;
uniform vec4 flags[2];             // the ribbons' boxes: nothing over them
uniform vec2 roots[10];            // where the clumps come from (card points)
uniform int n_roots = 0;
uniform float crack_r = 0.0;       // the cracks this far round each root
uniform float moss_r = 0.0;        // the moss this far round each root
uniform float dry = 0.0;           // the moss browning, 0..1
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_nrm : filter_linear_mipmap, repeat_enable;

const float CELL = 13.0;           // the boulders' grid

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 3.1) * 0.15;
}
float sd_box(vec2 p, vec2 b, float rr) {
	vec2 q = abs(p) - b + rr;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;
}
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// the ribbon over the panel (as the lurker's frame: Reveal.rim_path, an ellipse round each of the panel's corners):
// signed distance, < 0 on it
float rib_sd(vec2 p) {
	vec2 pq = p - vec2(panel.x, panel.y);
	float pr = panel_r;
	float rw = rim_w;
	float rd;
	float yc = pr;
	if (pq.y < yc && (pq.x < pr || pq.x > panel.z - pr)) {
		bool left = pq.x < pr;
		vec2 cc2 = left ? vec2(pr, yc) : vec2(panel.z - pr, yc);
		float ax = left ? cc2.x - (rim_x.x - panel.x) : (rim_x.y - panel.x) - cc2.x;
		float ay = pr + rw * 0.5;
		vec2 q = (pq - cc2) / vec2(ax, ay);
		float e = length(q);
		vec2 dir = q / max(e, 0.0001);
		rd = (e - 1.0) * length(dir * vec2(ax, ay));
	} else if (pq.x < pr || pq.x > panel.z - pr) {
		rd = min(abs(p.x - rim_x.x), abs(p.x - rim_x.y));
	} else {
		rd = -pq.y - rw * 0.5;
	}
	float d = abs(rd) - rw * 0.5;
	// down the card's sides it thins away
	if (pq.y > yc) d += smoothstep(yc, yc + rim_up, pq.y) * (rw + 8.0);
	for (int i = 0; i < 2; i++) {
		vec4 f = flags[i];
		if (f.z > 0.0 && p.x > f.x - 3.0 && p.x < f.x + f.z + 3.0 && p.y > f.y - 3.0 && p.y < f.y + f.w + 3.0) d = 99.0;
	}
	return d;
}
// the stone band and ribbon, before the boulders: signed distance, < 0 on it
float base_sd(vec2 p) {
	vec2 c = size * 0.5;
	float out_d = sd_box(p - c, c, r);                       // < 0 inside the card
	// (the stone is thicker than the brass under it: it creeps a few points over the window's edge)
	float win = sd_box(p - c, c - vec2(frame_in + 3.0), win_r + 3.0) + (vn(p * 0.09) - 0.5) * 3.0;
	float band = max(out_d, -win);
	return min(band, rib_sd(p));
}
// how much a boulder may stand out here: less over the panel's words
float room(vec2 p) {
	vec2 pq = p - vec2(panel.x, panel.y);
	bool over_panel = pq.y > rim_w && pq.x > panel_r * 0.6 && pq.x < panel.z - panel_r * 0.6;
	return over_panel ? 0.4 : 1.0;
}
// the stone with its boulders: x — signed distance (< 0 on the stone), y — the boulders' dome height (0..1),
// z — pits worn in its face (0..1). (15.12, «more variety in the shapes: something elongated here, a hollow there»)
// Each boulder cell is one of: a chunk of 5..7 broken faces (as before); a long slab lying along the edge; a small
// chip; or a bite — a piece broken out of the stone's edge.
vec4 stone_bare(vec2 p, float b0) {
	float d = b0;
	float dome = 0.0;
	float tone = 0.5;   // (the boulder on top here: its own shade, 0..1; 0.5 for the band itself)
	vec2 c0 = size * 0.5;
	vec2 g = floor(p / CELL);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 cell = g + vec2(float(i), float(j));
		vec2 o = h22(cell);
		if (o.x < 0.05) continue;                              // (below the threshold however crowded)
		vec2 cp0 = (cell + 0.15 + 0.7 * o) * CELL;
		vec2 cp = cp0;
		float cb = base_sd(cp);
		if (cb > 2.0 || cb < -6.0) continue;                   // only along the stone's edges
		// (a rhythm: calm stretches of bare band, then clusters where the boulders crowd and grow bigger)
		float crowd = smoothstep(0.38, 0.62, fbm(cp0 * 0.011 + 23.0));
		if (o.x < mix(0.92, 0.05, crowd)) continue;
		float kind = h2(cell + 11.3);
		float rad = mix(4.0, 11.0, h2(cell + 4.1) * h2(cell + 4.1) * 0.6 + h2(cell + 4.1) * 0.4) * room(cp) * mix(0.8, 1.25, crowd);
		float ang = h2(cell + 8.7) * 6.283;
		vec2 stretch = vec2(mix(0.7, 1.35, h2(cell + 2.3)), 1.0);
		if (kind < 0.24) {
			// a long slab along the edge: turned to lie along the band, three or four times as long as it is thick
			vec2 ap = abs(cp - c0) / c0;
			ang = (ap.x > ap.y ? 1.5708 : 0.0) + (h2(cell + 9.1) - 0.5) * 0.3;
			stretch = vec2(1.0, mix(0.28, 0.42, h2(cell + 3.9)));
			rad = mix(9.0, 16.0, h2(cell + 4.7)) * room(cp);
		} else if (kind < 0.36) {
			// a small chip
			rad *= 0.45;
		}
		vec2 v = p - cp;
		v = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * v;
		v /= stretch;
		// a chunk of rock, not a bead: a polygon of 5..7 broken faces, its outline warped a little
		float ns = floor(mix(5.0, 8.0, h2(cell + 5.9)));
		float an = 6.283 / ns;
		float aa0 = atan(v.y, v.x);
		float lv = length(v) * (1.0 + (vn(p * 0.22 + cell) - 0.5) * 0.18);
		float poly = cos(floor(0.5 + aa0 / an) * an - aa0) * lv;
		float dd = (poly - rad) * min(stretch.x, stretch.y);
		if (kind > 0.36 && kind < 0.5 && cb > -3.0) {
			// a bite: a piece broken out of the edge, its rim sharp
			d = max(d, -(dd + 1.0));
			continue;
		}
		d = smin(d, dd, 2.2);
		// faceted: planes rising to a ridge, a flattish top (the slabs lower and flatter)
		float top = kind < 0.24 ? 0.6 : 1.0;
		float dm = min(clamp(1.0 - poly / rad, 0.0, 1.0) * 1.6, 1.0) * mix(0.6, 1.0, h2(cell + 1.7)) * top;
		if (dm > dome) { dome = dm; tone = h2(cell + 19.0); }
		if (dd < 0.0 && dome <= 0.0) tone = h2(cell + 19.0);
	}
	return vec4(d, dome, 0.0, tone);
}
// (one boulder's mark on one point: the same reckoning as in stone_bare, shared by the two gradient points)
void boulder_at(vec2 q, vec2 cell, vec2 cp, float cb, float kind, float rad, float ang, vec2 stretch, float mixv,
		inout float d, inout float dome) {
	vec2 v = q - cp;
	v = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * v;
	v /= stretch;
	float ns = floor(mix(5.0, 8.0, h2(cell + 5.9)));
	float an = 6.283 / ns;
	float aa0 = atan(v.y, v.x);
	float lv = length(v) * (1.0 + (vn(q * 0.22 + cell) - 0.5) * 0.18);
	float poly = cos(floor(0.5 + aa0 / an) * an - aa0) * lv;
	float dd = (poly - rad) * min(stretch.x, stretch.y);
	if (kind > 0.36 && kind < 0.5 && cb > -3.0) {
		d = max(d, -(dd + 1.0));
		return;
	}
	d = smin(d, dd, 2.2);
	float top = kind < 0.24 ? 0.6 : 1.0;
	float dm = min(clamp(1.0 - poly / rad, 0.0, 1.0) * 1.6, 1.0) * mixv * top;
	if (dm > dome) dome = dm;
}
// (15.12) the stone's height a little to the right and a little below p, for its relief: stone_bare at both, but each
// boulder cell worked out once for the two (their 3x3 neighbourhoods overlap) — each point still sees its own nine
// cells in the same order, so the result is the same
vec4 stone_pair(vec2 px, vec2 py, float bx, float by) {
	float dx = bx, dmx = 0.0, dy = by, dmy = 0.0;
	vec2 c0 = size * 0.5;
	vec2 gx = floor(px / CELL), gy = floor(py / CELL);
	vec2 g = min(gx, gy);
	for (int j = -1; j <= 2; j++) for (int i = -1; i <= 2; i++) {
		vec2 cell = g + vec2(float(i), float(j));
		bool in_x = abs(cell.x - gx.x) <= 1.0 && abs(cell.y - gx.y) <= 1.0;
		bool in_y = abs(cell.x - gy.x) <= 1.0 && abs(cell.y - gy.y) <= 1.0;
		if (!in_x && !in_y) continue;
		vec2 o = h22(cell);
		if (o.x < 0.05) continue;
		vec2 cp0 = (cell + 0.15 + 0.7 * o) * CELL;
		vec2 cp = cp0;
		float cb = base_sd(cp);
		if (cb > 2.0 || cb < -6.0) continue;
		float crowd = smoothstep(0.38, 0.62, fbm(cp0 * 0.011 + 23.0));
		if (o.x < mix(0.92, 0.05, crowd)) continue;
		float kind = h2(cell + 11.3);
		float rad = mix(4.0, 11.0, h2(cell + 4.1) * h2(cell + 4.1) * 0.6 + h2(cell + 4.1) * 0.4) * room(cp) * mix(0.8, 1.25, crowd);
		float ang = h2(cell + 8.7) * 6.283;
		vec2 stretch = vec2(mix(0.7, 1.35, h2(cell + 2.3)), 1.0);
		if (kind < 0.24) {
			vec2 ap = abs(cp - c0) / c0;
			ang = (ap.x > ap.y ? 1.5708 : 0.0) + (h2(cell + 9.1) - 0.5) * 0.3;
			stretch = vec2(1.0, mix(0.28, 0.42, h2(cell + 3.9)));
			rad = mix(9.0, 16.0, h2(cell + 4.7)) * room(cp);
		} else if (kind < 0.36) {
			rad *= 0.45;
		}
		float mixv = mix(0.6, 1.0, h2(cell + 1.7));
		if (in_x) boulder_at(px, cell, cp, cb, kind, rad, ang, stretch, mixv, dx, dmx);
		if (in_y) boulder_at(py, cell, cp, cb, kind, rad, ang, stretch, mixv, dy, dmy);
	}
	return vec4(dx, dmx, dy, dmy);
}
// pits and hollows worn in its face, here and there (0..1)
float pits(vec2 p) {
	float pit = 0.0;
	vec2 g2 = floor(p / 9.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 cell = g2 + vec2(float(i), float(j));
		if (h2(cell + 51.0) > 0.5) continue;
		vec2 cp = (cell + 0.2 + 0.6 * h22(cell + 52.0)) * 9.0;
		float rr = mix(1.0, 3.2, h2(cell + 53.0));
		vec2 dv = (p - cp) * vec2(1.0, mix(0.6, 1.4, h2(cell + 54.0)));
		float t = clamp(1.0 - length(dv) / rr, 0.0, 1.0);
		pit = max(pit, sqrt(t));
	}
	return pit;
}
vec4 stone(vec2 p, float b0) {
	vec4 st = stone_bare(p, b0);
	st.z = pits(p);
	return st;
}
// the stone's height (points-ish): a low plateau rounded at its edges, the boulders' faceted domes, the pits
// (15.12, lighter: the same picture, less work — the cells cheaply rejected first; the pits apart, the shadow needs
// none; the height at p is the stone already known; the two gradient points share their cells (stone_pair); the
// cracks and moss not worked out where they cannot reach; no gradient where neither stone nor moss shows)
float hgt_of(vec4 st) {
	return sqrt(clamp(-st.x / 4.0, 0.0, 1.0)) * 2.2 + st.y * 5.5 - st.z * 2.4;
}
// the cracks: the edges of a coarse cellular pattern, how near (points)
float crack_line(vec2 p) {
	vec2 q = p / 22.0 + (vec2(vn(p * 0.08), vn(p * 0.08 + 5.0)) - 0.5) * 0.9;
	vec2 g = floor(q);
	float f1 = 9.0, f2 = 9.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 cell = g + vec2(float(i), float(j));
		float dd = length(q - cell - h22(cell + 17.0));
		if (dd < f1) { f2 = f1; f1 = dd; } else if (dd < f2) { f2 = dd; }
	}
	return (f2 - f1) * 11.0;
}

void fragment() {
	vec2 p = UV * (size + 2.0 * pad) - pad;
	float b0 = base_sd(p);
	// (the ribbons — record, last example — always lie on top: no stone, moss or shadow over them)
	bool on_flag = false;
	for (int i = 0; i < 2; i++) {
		vec4 f = flags[i];
		if (f.z > 0.0 && p.x > f.x && p.x < f.x + f.z && p.y > f.y && p.y < f.y + f.w) on_flag = true;
	}
	if (b0 > 16.0 || on_flag) { COLOR = vec4(0.0); }
	else {
		vec4 st = stone(p, b0);
		// the boulders' warped edge: no ruler lines
		// (a clean chipped edge: only a slow waver, no fuzz)
		float sd = st.x + (vn(p * 0.12) - 0.5) * 1.0;
		float aa = max(fwidth(sd), 0.4);
		float a_st = smoothstep(aa, -aa, sd);
		// how far from the nearest root, a little ragged
		float dr = 1e6;
		for (int i = 0; i < 10; i++) {
			if (i >= n_roots) break;
			dr = min(dr, distance(p, roots[i]));
		}
		// (rag lies in [-30, 30): beyond these the cracks and the moss are nothing here — none of it is worked out)
		bool crack_on = dr - 30.0 < crack_r + 8.0;
		bool moss_on = dr - 24.0 < moss_r + 4.0;
		float crk = 0.0, a_m = 0.0, mfield = 0.0, cush = 0.0;
		vec2 cid = vec2(0.0);
		if (crack_on || moss_on) {
		float rag = (fbm(p * 0.045 + 3.0) - 0.5) * 60.0;
		// ---- the cracks in the stone (spring), round each root
		float cr = 9.0, cracked = 0.0;
		if (crack_on) {
			cr = crack_line(p);
			cracked = 1.0 - smoothstep(crack_r - 14.0, crack_r + 8.0, dr + rag);
			float crack_w = 0.5 + 0.6 * vn(p * 0.2);
			crk = smoothstep(crack_w + 0.7, crack_w - 0.3, cr) * cracked * a_st;
		}
		// ---- the moss: cushions grown from the cracks, over the stone and hanging over its edge in a hairy fringe.
		// It is made of little round cushions (a cellular pattern, each a dome), in patches, not a coat of paint.
		if (moss_on) {
		float grow_k = 1.0 - smoothstep(moss_r - 22.0, moss_r + 4.0, dr + rag * 0.8);
		float cl = fbm(p * 0.05 + 29.0);
		float near_crack = smoothstep(6.0, 0.5, cr) * cracked;
		float hair = (vn(p * 1.4 + 5.0) - 0.5) * 0.1 + (vn(p * vec2(3.3, 1.0) + 9.0) - 0.5) * 0.07;
		// (it settles on the boulders' crowns and in the hollows at their feet, not flat over everything)
		float foot = smoothstep(4.0, 0.0, abs(st.x + 1.5)) * step(st.y, 0.05);
		mfield = cl + near_crack * 0.3 + hair + grow_k * 0.06 + st.y * 0.28 + foot * 0.08 - 0.8;
		vec2 cq = p / mix(3.2, 6.5, vn(p * 0.04 + 70.0));
		vec2 cg = floor(cq);
		float f1 = 9.0;
		cid = cg;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			vec2 cell = cg + vec2(float(i), float(j));
			float dd = length(cq - cell - h22(cell + 61.0)) * mix(0.8, 1.2, h2(cell + 7.0));
			if (dd < f1) { f1 = dd; cid = cell; }
		}
		cush = clamp(1.0 - f1 * 1.15, 0.0, 1.0);
		a_m = smoothstep(-0.012, 0.012, mfield) * grow_k * smoothstep(3.0 + hair * 25.0, -1.0, sd);
		}
		}
		// ---- the stone's relief and colour
		vec2 tq = p / 95.0;
		vec3 rc = texture(rock_tex, tq).rgb;
		// cooled to the fern's dark grey shale, its own mottling kept
		float lum = dot(rc, vec3(0.3, 0.5, 0.2));
		// more contrast than the scan: pale grains, dark pits
		float lc = clamp(pow(lum * 1.6, 1.25), 0.0, 1.3);
		rc = mix(vec3(lc) * vec3(0.84, 0.88, 0.92), rc * lc / max(lum, 0.01), 0.3) * 0.8;
		rc *= 0.75 + 0.5 * fbm(p * 0.02 + 17.0);
		// (each boulder a shade of its own — warmer or cooler, lighter or darker — so they read as stones apart)
		float tw = st.w - 0.5;
		rc *= mix(vec3(1.0), mix(vec3(0.84, 0.88, 0.95), vec3(1.12, 1.05, 0.95), st.w) * mix(0.85, 1.15, h2(vec2(st.w * 57.0))), step(0.001, abs(tw)));
		vec3 tn = texture(rock_nrm, tq).rgb * 2.0 - 1.0;
		// height: a low plateau, the boulders' domes, rounded down at every edge
		float edge_round = clamp(-sd / 4.0, 0.0, 1.0);
		// the relief by differences of the height itself (smooth: no 2x2 steps), the moss and cracks on top
		// (flat on the plateau away from the edges and the boulders: no need to look round)
		vec2 gH = vec2(0.0);
		if ((st.y > 0.0 || st.z > 0.0 || sd > -4.5) && (a_st > 0.0 || a_m > 0.0)) {   // (nothing shows off the stone and moss)
			float H0 = hgt_of(st);
			vec2 pxx = p + vec2(0.7, 0.0), pyy = p + vec2(0.0, 0.7);
			vec4 sp2 = stone_pair(pxx, pyy, base_sd(pxx), base_sd(pyy));
			gH = vec2(hgt_of(vec4(sp2.x, sp2.y, pits(pxx), 0.0)) - H0, hgt_of(vec4(sp2.z, sp2.w, pits(pyy), 0.0)) - H0) / 0.7;
		}
		float Hm = - crk * 1.2 + (min(mfield, 0.1) * 30.0 + sqrt(cush) * 2.2) * a_m;
		vec2 px = vec2(max(fwidth(p.x), 0.001), max(fwidth(p.y), 0.001));
		gH += vec2(dFdx(Hm), dFdy(Hm)) / px;
		vec3 n = normalize(vec3(-gH * 0.9 + tn.xy * vec2(1.0, -1.0) * 0.7, 1.0));
		vec3 L = normalize(vec3(-0.55, -0.7, 0.75));
		float dif = clamp(dot(n, L), 0.0, 1.0);
		float shade = 0.3 + 1.0 * dif;
		// a little occlusion at the stone's foot and deep in the cracks
		shade *= mix(0.6, 1.0, edge_round) * (1.0 - crk * 0.8);
		// (the pits darker in their depth)
		shade *= 1.0 - st.z * 0.55;
		vec3 sc = rc * shade;
		// a cold glint on the boulders' crowns
		sc += vec3(0.75, 0.8, 0.85) * pow(clamp(dot(reflect(-L, n), vec3(0, 0, 1)), 0.0, 1.0), 12.0) * 0.2 * (0.3 + st.y);
		// the moss's colour, lit by the same relief and by its own normal map
		vec3 mc = vec3(0.0);
		if (a_m > 0.0) {
			vec2 mq = p / 55.0;
			mc = texture(moss_tex, mq).rgb;
			mc = pow(mc, vec3(1.1)) * 1.35;
			vec3 mn = texture(moss_nrm, mq).rgb * 2.0 - 1.0;
			vec3 nn = normalize(n + vec3(mn.xy * vec2(1.0, -1.0) * 0.9, 0.0));
			float crown = smoothstep(0.0, 0.14, mfield);
			mc *= (0.25 + 1.0 * clamp(dot(nn, L), 0.0, 1.0)) * mix(0.55, 1.1, crown);
			// each cushion: dark in the gaps between, a bright yellow-green top
			mc *= mix(0.3, 1.15, smoothstep(0.0, 0.8, cush));
			mc = mix(mc * vec3(0.55, 0.85, 0.45), mc * vec3(0.95, 1.08, 0.55), smoothstep(0.55, 0.95, cush) * crown);
			// (15.12, «shades, more natural») patches of a different moss: fresh yellow-green, deep green, a cool
			// bluish green, an olive going rusty; and each cushion a shade apart from its neighbours
			float zone = fbm(p * 0.018 + 88.0);
			float zone2 = fbm(p * 0.03 + 140.0);
			vec3 tint = mix(vec3(1.3, 1.15, 0.5), vec3(0.5, 0.82, 0.55), smoothstep(0.38, 0.62, zone));
			tint = mix(tint, vec3(0.6, 0.9, 1.1), smoothstep(0.52, 0.68, zone2) * 0.9);
			tint = mix(tint, vec3(1.3, 0.85, 0.42), smoothstep(0.58, 0.74, fbm(p * 0.025 + 210.0)) * 0.85);
			float hc = h2(cid + 33.0);
			tint *= mix(vec3(0.78, 0.86, 0.88), vec3(1.18, 1.12, 0.82), hc);
			mc *= tint;
			// fine hairs catching the light
			mc *= 0.85 + 0.3 * vn(p * vec2(2.6, 0.7) + 40.0);
			// (not acid green: an olive, greyed moss, as on old stone)
			mc = mix(vec3(dot(mc, vec3(0.35, 0.5, 0.15))) * vec3(1.02, 1.0, 0.86), mc, 0.55);
			mc = mix(mc, vec3(dot(mc, vec3(0.5, 0.4, 0.1))) * vec3(1.15, 0.82, 0.45), dry);
			// dew here and there while it is fresh
			vec2 dc = floor(p / 2.5);
			float dew = step(0.985, h2(dc)) * (0.5 + 0.5 * sin(now * 2.0 + h2(dc + 3.0) * 6.28)) * (1.0 - dry) * crown;
			mc += vec3(0.75, 0.85, 0.75) * dew * 0.7;
		}
		// the moss lies on the stone, then hangs past it
		vec3 col = mix(sc * a_st, mc, a_m);
		float A = a_m + a_st * (1.0 - a_m);
		// the shadow they cast down and to the right
		float sh = 0.0;
		if (A < 0.99) {
			vec2 sp = p - vec2(2.0, 2.8);
			sh = smoothstep(2.5, -2.0, stone_bare(sp, base_sd(sp)).x) * (1.0 - A) * 0.5;
		}
		COLOR = vec4(col, A + sh);
	}
}
