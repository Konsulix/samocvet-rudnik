shader_type spatial;
render_mode cull_back, depth_draw_always;
// Amber (SpecFlower): a polished pebble of clear resin. Light comes through it from behind: thin it is pale, thick
// it deepens (red, green, blue swallowed at their own rates — lemon, honey, cognac, cherry), so its rim glows bright
// and its middle burns deep. Inside, a march along the line of sight to the far side (or to what it holds — opaque,
// found by the depth buffer, so the insect shows dark against the glow): flow lines where the resin ran in layers,
// specks of bark and dust, small bubbles, milky clouds; sun spangles — flat disc cracks with radiating ridges that
// mirror the lamps in gold. The skin: polished glass-hard, or in patches a weathered crust, dull and crazed.

#include "res://shaders/opal.gdshaderinc"
#include "res://shaders/studio.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sigma = vec3(0.06, 0.5, 2.3);   // absorption of r, g, b per unit of the way through
uniform vec3 axes = vec3(1.0, 1.0, 0.6);      // the pebble as an ellipsoid, for the way through it
uniform float back_k = 0.85;                  // the light behind it
uniform float flow_k = 0.6;
uniform float debris_k = 0.6;
uniform float bubble_k = 0.5;
uniform float spangle_k = 0.0;
uniform float crust_k = 0.0;
uniform vec3 crust_lo = vec3(0.07, 0.025, 0.008);   // the crust's dark and light (amber's red-brown; a jade boulder's ochre)
uniform vec3 crust_hi = vec3(0.18, 0.07, 0.02);
uniform float cloud_k = 0.0;
uniform float dirt_k = 0.5;
uniform float base_k = 0.3;     // the even light behind (resin glows; clear quartz shows the dark room through it)
uniform float held_k = 0.3;     // how much of what it holds shows through (dark through amber, clear through quartz)
uniform vec3 light_col = vec3(1.0, 0.86, 0.6);    // the light behind (warm for resin, white for quartz)
uniform vec3 spangle_col = vec3(1.0, 0.55, 0.12); // what the disc cracks shine (gold in amber, white in quartz)           // brown smoke of fine dirt
uniform float seed = 0.0;
uniform sampler2D crack_tex : source_color, filter_linear_mipmap, repeat_enable;   // a scan of crazed dry crust
uniform float crack_k = 0.0;
uniform float hold_k = 1.0;    // 0: nothing behind counts as held — the light always comes through (an Apache tear's window)
uniform float blue_k = 0.0;     // simetite: a blue glow on its skin, strongest at the grazing edges, drifting in patches
// the legendary dragon fire (27.11: it rolled on amber and showed nothing): the resin wakes molten — tongues of flame
// curling up through it, its flow sheets running with fire, embers rising, all of it breathing
uniform float fire_k = 0.0;
// (7.12) the triceratops's drop melts off its skull (SpecBeastFx.Thaw). Every vertex carries where its ray from the
// drop's middle meets the skull and all that is on it (UV.x: how far in along the ray; UV.y, UV2.x: the normal there;
// COLOR.r: 1 where the ray met nothing — an eye socket, the open underside: a pool). It is one skin all the way, and
// every part of it a number of the thaw's clock (`mt_tau`), so that run back it all comes back:
// - the skin sinks onto the bone from the top down (`mt_wrap`) and lies on it as a thick coat; the coat thins with the
//   time it has lain there — slower in runnels — and goes under the bone's own surface: the bone comes up through it
//   by itself (the depth test), its high places first; a pool drains last, inward;
// - what has not come down yet hangs under the skull as a heavy bag, lower as the rest runs into it;
// - the drips (`mt_da`, `mt_db`, `mt_dc`): a small cap of the skin round each is drawn out — a trumpet mouth, a
//   thread, a bead at its end; the thread thins as the bead sinks, parts, the bead falls. The skin is cut finer in
//   those caps (SpecBeastFx._refine);
// - its normals are taken from the moved skin itself (two more points of it beside each vertex).
// (Before: the drop's foot was one fat hanging drop — a vase the skull stood on — and the film was torn by noise.)
uniform float mt_on = 0.0;
uniform vec3 mt_c = vec3(0.0);                  // the drop's middle
uniform vec3 mt_down = vec3(0.0, -1.0, 0.0);    // the world's down, in the drop's own space
uniform float mt_size = 1.0;                    // the drop's half width
uniform float mt_half = 1.0;                    // its half height
uniform float mt_tau = 0.0;                     // the thaw's clock, seconds
uniform float mt_wrap = 0.0;
uniform float mt_film = 1.0;                    // what the shake leaves of it
uniform float mt_heat = 0.0;
uniform int mt_drips = 0;
uniform vec4 mt_da[5];                          // a drip: its ray from the middle; its cap's half angle
uniform vec4 mt_db[5];                          // the drop's skin along that ray, the bone's; when it starts, when it parts
uniform vec4 mt_dc[5];                          // its size; how far it hangs before it parts (in sizes); how long a second one takes (0: none); pool

const float MT_T0 = 0.35;      // (Thaw.T_WRAP: when the sinking starts, how long it takes)
const float MT_T = 1.65;

varying vec3 v_op;
varying vec3 v_cam;
varying float v_film;   // 0 the set drop … 1 run resin
varying float v_th;     // how deep it is to look through, where nothing stands behind it
varying float v_lie;    // 0 still the drop's own skin (deep as the drop) … 1 lying on the bone, or a drip
varying float v_drip;   // 1 a drip

vec3 oct_dec(vec2 e) {
	e = e * 2.0 - 1.0;
	vec3 v = vec3(e.x, e.y, 1.0 - abs(e.x) - abs(e.y));
	float t = max(-v.z, 0.0);
	v.x += v.x >= 0.0 ? -t : t;
	v.y += v.y >= 0.0 ? -t : t;
	return normalize(v);
}

// the skin along one ray from the drop's middle (dv; r0: the drop's own skin there, re: the bone): where it is now.
// sig: 0 the drop's own skin … 1 lying on the bone; gap: how far off the bone it stands (below 0: under it)
// (SpecBeastFx.Thaw.body_at: the same numbers)
vec3 melt_body(vec3 dv, float r0, float re, float pool, out float sig, out float gap) {
	vec3 up = -mt_down;
	float du = dot(dv, up);
	float hN = clamp(du * r0 / mt_half * 0.5 + 0.5, 0.0, 1.0);
	vec3 hz = dv - up * du;
	float ang = atan(hz.z, hz.x);
	float polar = smoothstep(0.0, 0.35, length(hz));
	// (the top goes first; in places the resin hangs back in tongues)
	float lag = mix(0.5, 0.5 + 0.5 * sin(ang * 3.0 + seed) * sin(ang * 5.0 + hN * 4.0 + seed * 1.7), polar);
	float a = (1.0 - hN) * 0.6 + lag * 0.12;
	sig = smoothstep(a, a + 0.28, mt_wrap);
	// the coat: thinner the longer it has lain here (slower in runnels), then under the bone's own surface
	float age = mt_tau - (MT_T0 + (a + 0.28) * MT_T);
	float run = mix(0.3, pow(0.5 + 0.5 * sin(ang * 9.0 + seed * 3.0 + sin(hN * 7.0 + seed) * 0.9), 2.0), polar);
	float left = clamp(1.0 - max(age, 0.0) / mix(1.4, 2.5, run), 0.0, 1.0) * mt_film;
	float coat = mt_size * mix(-0.075, 0.05 + 0.02 * run, smoothstep(0.0, 0.5, left)) - re * 0.75 * pool * (1.0 - smoothstep(0.0, 0.35, left));
	gap = (r0 - re) * (1.0 - sig) + coat * sig;
	// (what has not come down yet hangs heavier and lower as the rest runs into it)
	float sw = (0.25 * mt_heat + 0.75 * mt_wrap) * (1.0 - sig) * (1.0 - hN);
	return mt_c + dv * (re + gap) + (hz * 0.06 + mt_down * 0.15) * mt_size * sw;
}

// the whole skin: the body, and the drips drawn out of it
// (SpecBeastFx.Thaw.bead: the same numbers)
// mi: how much it is run resin, how deep to look through, how much it lies (on the bone, or is a drip), is a drip
vec3 melt_pos(vec3 dv, float r0, float re, float pool, out vec4 mi) {
	float sig;
	float gap;
	vec3 pos = melt_body(dv, r0, re, pool, sig, gap);
	mi = vec4(max(sig, smoothstep(0.0, 0.25, mt_wrap)), max(gap, 0.0) * 1.3 + mt_size * 0.05, sig, 0.0);
	for (int k = 0; k < mt_drips; k++) {
		vec4 da = mt_da[k];
		float cs = dot(dv, da.xyz);
		if (cs <= cos(da.w)) continue;
		vec4 db = mt_db[k];
		vec4 dc = mt_dc[k];
		float t0 = db.z;
		float tp = db.w;
		float m = dc.x;
		// (a second, smaller one from the same place, once the first is well gone)
		if (dc.z > 0.0 && mt_tau > tp + 0.95) {
			t0 = tp + 0.95;
			tp = t0 + dc.z;
			m *= 0.62;
		}
		float x = (mt_tau - t0) / (tp - t0);
		if (x <= 0.0) continue;
		float dtf = max(mt_tau - tp, 0.0);
		float g = smoothstep(0.0, 0.3, x) * (1.0 - smoothstep(0.52, 0.92, dtf)) * smoothstep(0.0, 0.4, mt_film);
		if (g <= 0.0) continue;
		float here = 1.0 - step(0.5, dtf);           // (fallen long out of sight: nothing is left of it)
		float xc = min(x, 1.0);
		float Rb = m * mt_size * 0.105 * (0.45 + 0.55 * smoothstep(0.0, 1.0, xc)) * here;
		float Lm = dc.y * mt_size;
		float snap = smoothstep(0.0, 0.2, dtf);
		// how far the bead hangs under the mouth: slowly, then faster; parted, it falls
		float yb = (Lm * (0.12 * xc + 0.88 * xc * xc * xc) + Lm * 2.76 / (tp - t0) * dtf + 8.0 * mt_size * dtf * dtf) * here;
		float rt = Rb * mix(0.7, 0.085, smoothstep(0.1, 0.98, xc)) * (1.0 - snap) * (1.0 - snap);
		float yf = mt_size * 0.07 * m;
		float sg;
		float gp;
		vec3 A = melt_body(da.xyz, db.x, db.y, dc.w, sg, gp);
		vec3 w = dv - da.xyz * cs;
		vec3 wh = w - mt_down * dot(w, mt_down);
		float wl = length(wh);
		vec3 hd = wl > 1e-6 ? wh / wl : vec3(0.0);
		float s = acos(clamp(cs, -1.0, 1.0)) / da.w;
		vec3 shape;
		float wide;
		if (s < 0.5) {
			// the thread and the bead: v 0 at the mouth … 1 the bead's foot
			float q0 = s / 0.5;
			float v = 1.0 - q0 * q0;
			float Hb = Rb * mix(2.4, 2.05, snap);
			float yt = max(yf + yb - Hb * 0.58, yf);
			float y;
			float r;
			if (v < 0.5) {
				float q = v / 0.5;
				y = mix(yf, yt, q);
				r = rt * (1.0 - 0.3 * sin(q * PI) * smoothstep(0.3, 1.0, xc));
			} else {
				float th = PI * (v - 0.5) / 0.5;
				y = yt + Hb * (1.0 - cos(th)) * 0.5;
				r = max(Rb * 1.25 * sin(th) * pow(max(sin(th * 0.5), 0.0), mix(0.8, 0.3, snap)), rt * (1.0 - smoothstep(0.0, 0.3, th / PI)));
			}
			shape = A + mt_down * y + hd * r;
			wide = r;
		} else {
			// the mouth: from the skin round about, in to the thread — wide and shallow, then turning down
			float b = 1.0 - (s - 0.5) / 0.5;
			float br = 1.0 - pow(max(1.0 - b, 0.0), 2.6);
			float by = pow(max(b, 0.0), 2.4);
			vec3 dl = pos - A;
			float dvv = dot(dl, mt_down);
			vec3 dh = dl - mt_down * dvv;
			shape = A + dh * (1.0 - br) + hd * rt * br + mt_down * (dvv * (1.0 - by) + yf * by);
			wide = mix(length(dh), rt, br);
		}
		pos = mix(pos, shape, g);
		float gd = g * (1.0 - smoothstep(0.5, 1.0, s));
		mi = vec4(max(mi.x, g), mix(mi.y, max(4.6 * wide, mt_size * 0.02), gd), max(mi.z, gd), max(mi.w, gd));
	}
	return pos;
}

void vertex() {
	v_film = 0.0;
	v_th = 0.0;
	v_lie = 0.0;
	v_drip = 0.0;
	if (mt_on > 0.5 && mt_heat > 0.0) {
		vec3 rel = VERTEX - mt_c;
		float r0 = max(length(rel), 1e-5);
		vec3 dv = rel / r0;
		float re = r0 * UV.x;
		vec3 wn = oct_dec(vec2(UV.y, UV2.x));
		float pool = COLOR.r;
		vec4 mi;
		vec3 pos = melt_pos(dv, r0, re, pool, mi);
		// its normal: from two more points of the skin beside this one (the drop's own skin and the bone's taken as
		// flat that near)
		vec3 t1 = normalize(cross(dv, abs(dv.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 t2 = cross(dv, t1);
		const float EPS = 0.004;
		vec3 d1 = normalize(dv + t1 * EPS);
		vec3 d2 = normalize(dv + t2 * EPS);
		float n0 = dot(dv, NORMAL);
		float nw = dot(dv, wn);
		vec4 m1;
		vec3 p1 = melt_pos(d1, r0 * clamp(n0 / max(dot(d1, NORMAL), 0.2), 0.97, 1.03), re * clamp(nw / max(dot(d1, wn), 0.2), 0.97, 1.03), pool, m1);
		vec3 p2 = melt_pos(d2, r0 * clamp(n0 / max(dot(d2, NORMAL), 0.2), 0.97, 1.03), re * clamp(nw / max(dot(d2, wn), 0.2), 0.97, 1.03), pool, m1);
		vec3 nn = cross(p1 - pos, p2 - pos);
		float nl = length(nn);
		NORMAL = nl > 1e-13 ? nn / nl : normalize(mix(NORMAL, wn, mi.z));
		VERTEX = pos;
		v_film = mi.x;
		v_th = mi.y;
		v_lie = mi.z;
		v_drip = mi.w;
	}
	v_op = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// where the ray leaves the ellipsoid
float exit_t(vec3 o, vec3 d) {
	vec3 oo = o / axes;
	vec3 dd = d / axes;
	float a = dot(dd, dd);
	float b = dot(oo, dd);
	float c = dot(oo, oo) - 1.0;
	float h = b * b - a * c;
	if (h < 0.0) return 0.0;
	return max(0.0, (-b + sqrt(h)) / a);
}

vec3 absorb(float t) {
	return exp(-sigma * t * 3.4);
}

// run resin, by its own measure (the drop's size): a thread of it pale gold, a bead amber, a bagful deep
vec3 absorb_run(float t) {
	return exp(-sigma * (t / mt_size) * 6.0);
}

void fragment() {
	vec3 n = NORMAL;
	vec3 d = normalize(v_op - v_cam);
	float cv0 = clamp(dot(n, VIEW), 0.0, 1.0);
	float tear = 0.0;
	if (v_film > 0.0) {
		// molten: slow swells crawling down its skin (the lamps' glints go with them), and tears of thicker resin
		// running down it, each in its own lane, a tail drawn out behind it
		vec3 q = (v_op - mt_c) / mt_size;
		float hq = dot(q, -mt_down);
		vec3 qh = q + mt_down * dot(q, mt_down);
		float fs = fbm(vec3(qh.x * 4.0, hq * 1.8 + mt_tau * 0.45, qh.z * 4.0) + seed);
		float lane = atan(qh.z, qh.x) / TAU * 11.0;
		float li = floor(lane);
		float lr = h3(vec3(li, 7.0, seed));
		float lu = (fract(lane) - 0.5 - (lr - 0.5) * 0.4) * length(qh) * (TAU / 11.0);
		float head = 1.1 - fract(mt_tau / (1.7 + 1.6 * h3(vec3(li, 3.0, seed))) + lr) * 2.6;
		float dh = hq - head;
		float wd = 0.035 * (dh > 0.0 ? 0.4 + 0.6 * exp(-dh * 3.0) : 1.0);
		tear = exp(-lu * lu / (wd * wd)) * (dh > 0.0 ? exp(-dh * 2.2) : exp(-dh * dh / 0.0022));
		float bump = fs * 0.2 + tear * 0.25;
		// (the slope of a number over the skin, whichever way the screen runs)
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, n);
		vec3 r2 = cross(n, px);
		float det = dot(px, r1);
		vec3 grad = (dFdx(bump) * r1 + dFdy(bump) * r2) * sign(det);
		n = normalize(abs(det) * n - grad * (mt_size * 0.06 * mt_heat * v_film));
	}
	float ms = length(MODEL_MATRIX[0].xyz);
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	vp.xyz /= vp.w;
	float t_hit = dz > 1e-6 ? distance(vp.xyz, VERTEX) / ms : 99.0;
	float chord = exit_t(v_op, d);
	// (run off the skull it is no ellipsoid: a thin sheet of resin)
	// (run resin is no ellipsoid: where it lies on the bone, or hangs in a drip, it is as deep as it is thick there)
	float th_run = v_th * (0.4 + 0.6 * cv0);
	if (v_film > 0.0) chord = mix(max(chord, th_run), th_run, v_lie);
	// (run resin: whatever stands near behind it is seen through it — the bone under its coat)
	bool held = hold_k > 0.5 && t_hit < max(chord, mt_size * 0.5 * step(0.5, v_film));
	float t_end = min(t_hit, chord);
	float rad = max(axes.x, axes.y);

	// ---- inside, front to back
	vec3 acc = vec3(0.0);
	float tr = 1.0;
	const int N = 20;
	float st = t_end / float(N);
	vec3 fdir = normalize(vec3(0.35, 1.0, 0.25) + (vec3(h3(vec3(seed)), h3(vec3(seed + 1.0)), h3(vec3(seed + 2.0))) - 0.5));
	vec3 glow = vec3(1.0, 0.82, 0.5);   // light scattered by the resin itself
	float inn = 1.0 - 0.9 * v_film;      // (molten it runs clear: what was caught in it stays where the drop stood)
	for (int i = 0; i < N; i++) {
		float t = (float(i) + 0.5) * st;
		vec3 q = (v_op + d * t) / rad;
		vec3 T = absorb(t);
		// flow lines: thin sheets where one run of resin lay over the last, wavy, in stretches
		float fb = abs(fract(dot(q, fdir) * 2.6 + fbm(q * 1.2 + seed) * 1.5) - 0.5);
		float flow = (1.0 - smoothstep(0.0, 0.035, fb)) * smoothstep(0.35, 0.65, vn(q * 1.4 + seed + 20.0)) * flow_k * inn;
		if (fire_k > 0.0) {
			// the fire: flame tongues rising (noise drawn upward with time, thinning as it climbs), the flow sheets
			// burning and running along, embers drifting up; seen through the resin, but not drowned by it
			float tm = TIME;
			float breath = 0.75 + 0.25 * sin(tm * 1.7 + seed) * sin(tm * 0.63 + seed * 2.0);
			vec3 fq = q * vec3(1.7, 1.1, 1.7) + vec3(0.0, -tm * 0.42, 0.0) + seed;
			float fl = fbm(fq + vec3(fbm(fq * 0.7 + 5.0), 0.0, fbm(fq * 0.7 + 9.0)) * 0.9);
			float up = clamp(0.62 - q.y * 0.45, 0.0, 1.0);
			// (sparse: whole, the stone went pale orange and the insect was lost in it)
			float tongue = smoothstep(0.6 - up * 0.08, 0.8, fl) * (0.35 + up);
			float fb2 = abs(fract(dot(q, fdir) * 2.6 + fbm(q * 1.2 + seed) * 1.5 - tm * 0.12) - 0.5);
			float sheet = (1.0 - smoothstep(0.0, 0.03, fb2)) * smoothstep(0.3, 0.7, vn(q * 1.4 + seed + 20.0 + vec3(tm * 0.2, 0.0, 0.0)));
			vec3 eq = q * 7.0 + vec3(0.0, -tm * 0.9, 0.0) + seed + 31.0;
			vec3 ec = floor(eq);
			float ember = 0.0;
			if (h3(ec + 2.3) > 0.93) {
				vec3 cen = ec + 0.3 + 0.4 * vec3(h3(ec + 4.1), h3(ec + 6.2), h3(ec + 8.3));
				ember = (1.0 - smoothstep(0.03, 0.16, length(eq - cen))) * (0.5 + 0.5 * sin(tm * 6.0 + h3(ec) * 40.0));
			}
			float heat = clamp(tongue * 0.9 + sheet * 0.7, 0.0, 1.4);
			vec3 fc = mix(vec3(0.9, 0.12, 0.02), vec3(1.0, 0.55, 0.08), smoothstep(0.2, 0.8, heat));
			fc = mix(fc, vec3(1.0, 0.92, 0.6), smoothstep(0.9, 1.3, heat));
			vec3 seen = sqrt(T) * tr;
			acc += seen * (fc * heat * 0.3 + vec3(1.0, 0.8, 0.4) * ember * 0.9) * breath * fire_k;
			// (between the flames the resin darkens a little: the fire reads against it)
			tr *= 1.0 - 0.025 * fire_k * (1.0 - heat);
		}
		// milky clouds (bubbles too fine to see one by one)
		float cloud = smoothstep(0.5, 0.75, fbm(q * 1.6 + seed + 40.0)) * cloud_k * inn;
		float a = clamp(flow * 0.04 + cloud * 0.08, 0.0, 0.8);
		acc += tr * a * mix(glow, vec3(1.0, 0.95, 0.85), cloud) * T * back_k * 0.6;
		tr *= 1.0 - a;
		// brown smoke: fine organic dirt clouded round in wisps
		float dirt = smoothstep(0.58, 0.8, fbm(q * vec3(1.4, 2.2, 1.4) + seed + 90.0)) * dirt_k * inn;
		acc += tr * dirt * 0.15 * vec3(0.12, 0.05, 0.015) * T;
		tr *= 1.0 - dirt * 0.2;
		// specks of bark and dust: in a few cells a small dark grain, some of them flakes
		vec3 cq = q * 16.0 + seed;
		vec3 cc = floor(cq);
		float hc = h3(cc + 0.7);
		if (hc > 1.0 - 0.05 * debris_k * inn) {
			vec3 cen = cc + 0.25 + 0.5 * vec3(h3(cc + 3.1), h3(cc + 5.3), h3(cc + 7.7));
			float rr = 0.08 + 0.22 * pow(h3(cc + 9.9), 3.0);
			float sp = 1.0 - smoothstep(rr * 0.6, rr, length((cq - cen) * vec3(1.0, 1.0, 2.5)));
			acc += tr * sp * vec3(0.05, 0.025, 0.01) * T;
			tr *= 1.0 - sp * 0.92;
		}
		// bubbles: small, bright at their rims
		vec3 bq = q * 10.0 + seed + 13.0;
		vec3 bc = floor(bq);
		if (h3(bc + 1.7) > 1.0 - 0.05 * bubble_k) {
			vec3 cen = bc + 0.3 + 0.4 * vec3(h3(bc + 3.0), h3(bc + 5.0), h3(bc + 7.0));
			float rr = 0.05 + 0.14 * pow(h3(bc + 9.0), 2.0);
			float dd = length(bq - cen);
			float rim = (1.0 - smoothstep(rr * 0.75, rr, dd)) * smoothstep(rr * 0.4, rr * 0.9, dd);
			acc += tr * rim * vec3(1.0, 0.9, 0.7) * T * 0.9;
			tr *= 1.0 - rim * 0.5;
		}
	}

	// ---- sun spangles: flat disc cracks, near-parallel, each mirroring the lamps in gold; radiating ridges
	vec3 sp_c = vec3(0.0);
	float sp_a = 0.0;
	if (spangle_k > 0.0) {
		vec3 base_n = normalize(vec3(h3(vec3(seed, 1.0, 0.0)), h3(vec3(seed, 2.0, 0.0)), h3(vec3(seed, 3.0, 0.0))) - 0.5);
		vec3 wd = (INV_VIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz;
		for (int k = 0; k < 16; k++) {
			float fk = float(k);
			vec3 hk = vec3(h3(vec3(fk, seed, 4.0)), h3(vec3(fk, seed, 5.0)), h3(vec3(fk, seed, 6.0)));
			vec3 pn = normalize(base_n + (hk - 0.5) * 0.5);
			vec3 pc = (vec3(h3(vec3(fk, seed, 7.0)), h3(vec3(fk, seed, 8.0)), h3(vec3(fk, seed, 9.0))) - 0.5) * axes * 1.3;
			float dn = dot(pn, d);
			if (abs(dn) < 1e-3) continue;
			float tk = dot(pc - v_op, pn) / dn;
			if (tk < 0.0 || tk > t_end) continue;
			vec3 rel = v_op + d * tk - pc;
			float rk = rad * (0.03 + 0.06 * h3(vec3(fk, seed, 10.0)));
			float rr = length(rel) / rk;
			// the disc: ragged rim, ridges running out from its middle
			vec3 ax = normalize(cross(pn, abs(pn.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
			float ang = atan(dot(rel, cross(pn, ax)), dot(rel, ax));
			float edge = rr + (vn(vec3(ang * 2.0, fk, seed)) - 0.5) * 0.35;
			float ins = 1.0 - smoothstep(0.85, 1.0, edge);
			if (ins <= 0.0) continue;
			float ridge = 0.55 + 0.45 * abs(sin(ang * (9.0 + fk) + vn(vec3(rr * 4.0, fk, seed)) * 2.0));
			// what the disc mirrors: the studio's lamps, seen in its own colour
			vec3 m_dir = (MODEL_MATRIX * vec4(reflect(d, dn > 0.0 ? -pn : pn), 0.0)).xyz;
			vec3 lamp = studio(normalize(m_dir));
			vec3 c = spangle_col * (0.12 + 1.6 * lamp.r * ridge) * absorb(tk);
			float ak = ins * (0.55 + 0.4 * ridge) * spangle_k;
			sp_c += (1.0 - sp_a) * ak * c;
			sp_a += (1.0 - sp_a) * ak;
		}
	}
	// hairline cracks: the rims of larger stress fractures, thin curved lines catching the light
	for (int k = 0; k < 5; k++) {
		float fk = float(k) + 20.0;
		vec3 pn = normalize(vec3(h3(vec3(fk, seed, 4.0)), h3(vec3(fk, seed, 5.0)), h3(vec3(fk, seed, 6.0))) - 0.5);
		vec3 pc = (vec3(h3(vec3(fk, seed, 7.0)), h3(vec3(fk, seed, 8.0)), h3(vec3(fk, seed, 9.0))) - 0.5) * axes;
		float dn = dot(pn, d);
		if (abs(dn) < 1e-3) continue;
		float tk = dot(pc - v_op, pn) / dn;
		if (tk < 0.0 || tk > t_end) continue;
		vec3 rel = v_op + d * tk - pc;
		float rk = rad * (0.3 + 0.4 * h3(vec3(fk, seed, 10.0)));
		float e = length(rel) / rk + (fbm(rel * 3.0 / rad + fk) - 0.5) * 0.5;
		float line = (1.0 - smoothstep(0.0, 0.012 / max(abs(dn), 0.2), abs(e - 1.0))) * step(0.35, vn(rel * 4.0 / rad + fk));
		float al = line * 0.3;
		sp_c += (1.0 - sp_a) * al * vec3(1.0, 0.85, 0.5) * absorb(tk) * 0.6;
		sp_a += (1.0 - sp_a) * al;
	}
	acc = acc * (1.0 - sp_a) + sp_c;
	tr *= 1.0 - sp_a;

	// ---- what is at the end of the way: what the stone holds, or the light behind it
	vec3 back;
	float clear = 0.0;     // a thin coat with nothing near behind it: what was drawn before it shows through
	vec2 bend = n.xy * 0.04 * (1.2 - abs(dot(n, VIEW)));
	if (held) {
		// (a coat on the bone: the bone bright through it, honey by the coat's own depth — not sunk deep in a drop)
		back = textureLod(screen_tex, SCREEN_UV - bend, 0.0).rgb * mix(absorb(t_hit + 0.5) * held_k, absorb_run(min(t_hit * 1.2, mt_size * 0.45) + mt_size * (0.03 + tear * 0.05)), v_film);
		// (a thin coat with the bone well behind it: what stands between — the skull's crystals — shows through)
		clear = v_lie * (1.0 - v_drip) * (1.0 - smoothstep(mt_size * 0.06, mt_size * 0.25, th_run)) * smoothstep(mt_size * 0.08, mt_size * 0.18, t_hit);
	} else {
		// the far side: the ray bends in at the skin, crosses, bends out again (or is turned back inside, when it
		// meets the far skin too slant) — and sees the studio's lamps, warped by the stone, dimmed by the way through
		vec3 nm = normalize((inverse(MODEL_MATRIX) * vec4((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, 0.0)).xyz);
		vec3 dn_in = refract(d, nm, 1.0 / 1.54);
		if (dot(dn_in, dn_in) < 1e-4) dn_in = d;
		float te = exit_t(v_op, dn_in);
		if (v_film > 0.0) te = mix(max(te, th_run), th_run, v_lie);
		vec3 pe = v_op + dn_in * te;
		vec3 ne = normalize(pe / (axes * axes));
		vec3 dout = refract(dn_in, -ne, 1.54);
		float tir = 0.0;
		if (dot(dout, dout) < 1e-4) { dout = reflect(dn_in, -ne); tir = 1.0; }
		if (v_film > 0.0) {
			// (run resin is no ellipsoid: a thread, a bead, a coat — the light behind it bent in towards its middle)
			dout = normalize(mix(dout, normalize(d - nm * (0.55 * (1.0 - cv0))), v_film));
			tir *= 1.0 - v_film;
		}
		vec3 wdo = normalize((MODEL_MATRIX * vec4(dout, 0.0)).xyz);
		// the lamps a little soft: a few rays round the way out
		vec3 ta = normalize(cross(wdo, vec3(0.0, 1.0, 0.1)));
		vec3 tb = cross(wdo, ta);
		float lamp = (studio(wdo).r + studio(normalize(wdo + ta * 0.18)).r + studio(normalize(wdo - ta * 0.18)).r
			+ studio(normalize(wdo + tb * 0.18)).r + studio(normalize(wdo - tb * 0.18)).r) * 0.2;
		float way = te + tir * chord * 0.6;
		// (run resin: the lamps behind it held down, and it a little darker — bright, its amber went pale as butter
		// under the studio's tone curve)
		lamp = mix(lamp, min(lamp, 0.7), v_lie);
		back = light_col * (back_k * base_k + lamp * back_k * 1.0) * mix(absorb(way), absorb_run(way), v_lie) * (0.4 + 1.1 * fbm(v_op * 1.3 / rad + seed + 60.0));
		back *= 1.0 - 0.5 * v_lie;
		if (v_lie > 0.0) {
			// (a thin coat with nothing near behind it is clear: the room is seen through it, honey by its depth —
			// it stood there bright as wax)
			vec3 thru = textureLod(screen_tex, SCREEN_UV - bend, 0.0).rgb * absorb_run(way * 1.5 + mt_size * 0.04)
				+ light_col * absorb_run(way * 2.0 + mt_size * 0.14) * 0.3;
			clear = v_lie * (1.0 - v_drip) * (1.0 - smoothstep(mt_size * 0.06, mt_size * 0.25, way));
			back = mix(back, thru, clear);
		}
	}
	vec3 body = back * tr + acc;
	// light caught inside bouncing off the far skin brightens the rim
	float cv = clamp(dot(n, VIEW), 0.0, 1.0);
	body += vec3(1.0, 0.7, 0.3) * absorb(chord * 0.5 + 0.1) * ((1.0 - cv) * (1.0 - cv)) * 0.35 * (1.0 - 0.65 * v_lie);

	// ---- the skin
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 wv = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 refl = studio(reflect(wv, wn));
	float fr = 0.04 + 0.96 * pow(max(1.0 - cv, 0.0), 5.0);
	// weathered crust in patches: dull red-brown, crazed with fine cracks, opaque where thick
	float crust = 0.0;
	vec3 crust_c = vec3(0.0);
	if (crust_k > 0.0) {
		vec3 cp = v_op / rad;
		// left on all round, but the face has been polished through it: a window with a ragged edge
		vec3 nmc = normalize((inverse(MODEL_MATRIX) * vec4((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, 0.0)).xyz);
		float cn = nmc.z - (0.4 + crust_k * 0.5) + (fbm(cp * 2.2 + seed + 70.0) - 0.5) * 0.7;
		crust = 1.0 - smoothstep(-0.02, 0.06, cn);
		vec3 cell = vor2(vec2(dot(cp, vec3(1.0, 0.2, 0.0)), dot(cp, vec3(0.0, 0.9, 0.4))) * 16.0 + seed);
		float craze = (1.0 - smoothstep(0.0, 0.04, cell.y)) * 0.7;
		if (crack_k > 0.0) {
			// the scanned crazing, seen from the side it faces most
			vec3 an = abs(nmc);
			vec2 cuv = (an.z > an.x && an.z > an.y ? cp.xy : (an.x > an.y ? cp.yz : cp.xz)) * 0.9 + seed * 0.1;
			float cl = dot(texture(crack_tex, cuv).rgb, vec3(0.3, 0.5, 0.2)) / max(dot(textureLod(crack_tex, cuv, 5.0).rgb, vec3(0.3, 0.5, 0.2)), 0.03);
			craze = mix(craze, (1.0 - smoothstep(0.55, 0.85, cl)) * 0.9, crack_k);
		}
		crust_c = mix(crust_lo, crust_hi, vn(cp * 5.0 + seed)) * (1.0 - craze * 0.6);
	}
	ALBEDO = crust_c * crust;
	EMISSION = (body + refl * fr * 1.1 * (1.0 - 0.45 * v_lie)) * (1.0 - crust) + body * crust * 0.12;
	if (blue_k > 0.0) {
		float bp = 0.55 + 0.45 * fbm(v_op / rad * 1.6 + seed + vec3(0.0, TIME * 0.04, 0.0));
		EMISSION += vec3(0.05, 0.3, 0.8) * blue_k * (0.02 + 1.2 * pow(max(1.0 - cv, 0.0), 3.0)) * bp * (1.0 - crust);
	}
	if (fire_k > 0.0) {
		// the skin glows at its edges with the fire inside, a little through the crust too
		float fp = 0.7 + 0.3 * sin(TIME * 2.3 + seed) * sin(TIME * 0.9);
		EMISSION += vec3(1.0, 0.35, 0.05) * fire_k * fp * (0.02 + 0.5 * pow(max(1.0 - cv, 0.0), 2.5)) * (1.0 - crust * 0.7);
	}
	ROUGHNESS = mix(0.04, 0.8, crust);
	SPECULAR = mix(0.5, 0.2, crust);
	// (a thin coat over the skull's crystals — glass, drawn before it: they are seen through it)
	ALPHA = 1.0 - 0.55 * clear;
}
