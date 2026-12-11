// Lava from a lava stone (SpecLegend.lava) dripping onto its card (CardLava): drops swell under the stone, fall, splash
// on the brass ribbon between the stone and the info panel, spread along it, hang over its lower edge as a drip with a
// bead at its tip and cool - white-yellow, orange, red, then a dark crust whose cracks still glow - and after a while
// crumble away. One rect over the whole card; all lengths in the card's points. `glow` 1: the second pass, added
// light (the brass heating round each drop, the frame's red heat, the drops' halo); 0: the lava itself.

uniform int glow = 0;
// which piece: 0 over the card, the stone and the ribbon (and the frame's veins); 1 inside the info panel, over its
// slate and under its words (CardLava: the drips hang under the lettering), everything below the ribbon
uniform int part = 0;
uniform vec2 card = vec2(360.0, 640.0);
// (10.12) a kintsugi card's block broken off (CardKintsugi, the pair «seams of fire»): below hole_y the card is a hole
// for now — nothing of the lava there (hole_k 1: gone, 0: whole)
uniform float hole_y = 100000.0;
uniform float hole_k = 0.0;
uniform float now = 0.0;
uniform float rim_top = 400.0;        // the ribbon's upper edge (the drops land on it)
uniform float rim_bot = 406.0;        // its lower edge (the drips hang off it)
uniform float rim_l = 30.0;           // its straight stretch
uniform float rim_r = 330.0;
uniform float heat = 0.3;             // the whole frame's heat (more drops, hotter)
uniform float frame_in = 7.0;         // the card's brass frame: this far in from its edge
uniform float frame_r = 19.5;
uniform float win_r = 15.0;         // (26.11) its corners' radius: the veins kept off the square corners outside it
// a drop: x, where it falls from (y), when it began, its size; and its own seed, drip length, drip offset, puddle width
uniform vec4 da[8];
uniform vec4 db[8];
// and: its main drip's lean, its thickness, how lopsided its puddle is (-1..1)
uniform vec4 dc[8];

const float FORM = 0.45;     // swelling under the stone
const float G = 1100.0;      // its fall, points/s²
// (11.12) fire and ice (a pair of legends): on a frosted card the lava cools fast, into black glass
uniform float chill = 0.0;
#define COOL (2.4 / (1.0 + 1.6 * chill))      // how fast it cools on the brass
const float KEEP = 15.0;     // the crust stays this long
const float GONE = 3.0;      // and crumbles away over this

// (27.11) the stone's window inside the frame: inset frame_in, its corners win_r — the brass is what lies inside the
// card's outline (frame_r: the frame picture's own corner, ~19.5 pt — at 12 the effects stood out past the corners and
// missed the brass plates there) and outside this
float sd_win(vec2 p, vec2 card_sz, float inset, float r) {
	vec2 q = abs(p - card_sz * 0.5) - (card_sz * 0.5 - inset) + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int k = 0; k < 3; k++) { s += a * noise(p); p = p * 2.07 + vec2(3.1, 7.7); a *= 0.5; }
	return s;
}
// the cracks of a cooling crust: the edges of cells
float cracks(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 17.3));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return 1.0 - smoothstep(0.0, 0.06, d2 - d1);
}
// (2.12) the plates a cooling crust sets in: x — how far to the nearest seam, y — the plate's own number
vec2 plates(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0, id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 17.3)) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = hash(i + g + 5.5); } else if (d < d2) { d2 = d; }
	}
	return vec2(d2 - d1, id);
}
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}
// a tapered stroke from a (radius ra) to b (radius rb)
float taper(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}
// the colour of lava by its heat (1 fresh .. 0 cold)
vec3 lava_col(float t) {
	vec3 c = mix(vec3(0.55, 0.05, 0.02), vec3(0.95, 0.22, 0.03), smoothstep(0.15, 0.45, t));
	c = mix(c, vec3(1.0, 0.58, 0.1), smoothstep(0.45, 0.72, t));
	return mix(c, vec3(1.0, 0.93, 0.62), smoothstep(0.78, 1.0, t));
}

void fragment() {
	vec2 p = UV * card;
	vec4 lava = vec4(0.0);    // the lava itself (mix)
	vec3 light = vec3(0.0);   // the light it gives (added)
	float soot = 0.0;         // scorched slate round the drips (part 1)
	float hot_sum = 0.0;
	float near = 0.0;         // the heat of the fresh drops close by (the brass's veins burn brighter there)
	for (int i = 0; i < 8; i++) {
		vec4 A = da[i];
		vec4 B = db[i];
		vec4 C = dc[i];
		if (A.z < -1.0) continue;
		float a = now - A.z;
		if (a < 0.0) continue;
		float sz = A.w;
		float x = A.x;
		float y0 = A.y;
		float fall = sqrt(2.0 * max(rim_top - y0 - sz, 1.0) / G);
		float land = FORM + fall;
		float d = 1e4;
		float t = 1.0;
		float fade = 1.0;
		// (25.11, "the lava lags": every pixel of four whole-card passes worked out every drop's puddle and drips —
		// on a phone ~9x the pixels. The cheap things that reach far — the ribbon's heat, the brass's veins — for all;
		// the shapes only where this drop can be)
		if (a >= land) {
			float s0 = a - land;
			float fd = 1.0 - smoothstep(KEEP, KEEP + GONE, s0);
			float w0 = B.w * (1.0 - exp(-s0 * 9.0)) + sz * 0.6;
			hot_sum += exp(-s0 / COOL);
			near += exp(-length(p - vec2(x, rim_top)) / 110.0) * exp(-s0 / (COOL * 1.5)) * fd;
			// the brass heating round it: along the ribbon, fading with the lava's heat
			float rb = 1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.9 + 2.0, abs(p.y - (rim_top + rim_bot) * 0.5));
			light += vec3(1.0, 0.3, 0.04) * rb * exp(-(((p.x - x) / (w0 + 26.0)) * ((p.x - x) / (w0 + 26.0)))) * exp(-s0 / (COOL * 1.6)) * 0.7 * fd;
		}
		float reach = (B.w + sz) * 1.9 + abs(C.x) * B.y * 1.3 + 40.0;
		if (abs(p.x - x) > reach || p.y < y0 - sz * 2.0 - 30.0 || p.y > rim_bot + B.y * 1.3 + sz * 2.0 + 30.0) continue;
		if (a < FORM) {
			// swelling: a bead hanging under the stone, pulling longer before it lets go
			// (half its size under the stone: a big glowing bead there pulled the eye off the stone - 24.11)
			float k = smoothstep(0.0, FORM, a);
			float sm = sz * 0.5;
			d = taper(p, vec2(x, y0 - sm * 0.6), vec2(x, y0 + sm * (0.3 + 0.9 * k)), sm * 0.25, sm * (0.35 + 0.65 * k));
		} else if (a < land) {
			// falling: a teardrop, its tail streaming up behind it
			// it grows as it falls, from half its size under the stone to the whole of it on the brass
			float u = a - FORM;
			float g = mix(0.5, 1.0, smoothstep(0.0, 1.0, u / max(fall, 0.01)));
			float sf = sz * g;
			float y = y0 + sz * 0.6 + 0.5 * G * u * u;
			float tail = min(sf * 1.5 + G * u * 0.03, sf * 6.0);
			d = taper(p, vec2(x, y), vec2(x, y - tail), sf * 0.95, sf * 0.12);
			light += vec3(1.0, 0.5, 0.1) * exp(-max(d, 0.0) / 5.0) * 0.55 * g;
		} else {
			// on the brass: a puddle spreading along the ribbon, a drip hanging off its lower edge
			float s = a - land;
			t = exp(-s / COOL);
			fade = 1.0 - smoothstep(KEEP, KEEP + GONE, s);
			float w = B.w * (1.0 - exp(-s * 9.0)) + sz * 0.6;
			float h = sz * (0.55 + 0.6 * exp(-s * 2.5));
			// lopsided: it runs further one way along the ribbon than the other
			float wside = w * (1.0 + C.z * 0.55 * sign(p.x - x));
			float dx = (p.x - x) / wside;
			// the puddle: a low dome over the ribbon's top, the lava covering the ribbon's face near its middle
			float prof = sqrt(max(0.0, 1.0 - dx * dx));
			float top_y = rim_top - h * pow(max(prof, 0.0), 0.7) + noise(vec2(p.x * 0.4, B.x * 9.0)) * 1.2;
			float cover = rim_top + (rim_bot - rim_top) * (0.3 + 0.9 * smoothstep(1.0, 0.25, abs(dx)));
			float dp = max(max(top_y - p.y, p.y - cover), (abs(p.x - x) - wside));
			// the drip: down from under the ribbon, leaning a little as it lengthens, a bead at its tip; now and then
			// a second, shorter and thinner, off the puddle's other side
			float grow_d = 1.0 - exp(-max(s - 0.15, 0.0) * 0.9);
			float L = B.y * grow_d;
			float xd = x + B.z * w * 0.5;
			float wd = sz * 0.55 * C.y;
			float lean = C.x;
			vec2 d0 = vec2(xd, rim_bot - 1.0);
			vec2 d1 = vec2(xd + lean * L * 0.25, rim_bot + L * 0.55);
			vec2 d2 = vec2(xd + lean * L, rim_bot + L);
			float dd = smin(taper(p, d0, d1, wd, wd * 0.62), taper(p, d1, d2, wd * 0.62, wd * 0.4), 1.0);
			float bead = length(p - d2 - vec2(0.0, wd * 0.25)) - wd * (0.55 + 0.25 * exp(-s));
			d = smin(smin(dp, dd, 2.5), bead, 2.0);
			// more drips off the puddle: one or two more, each its own length, lean and thickness, spread along it
			int more = 1 + int(hash(vec2(B.x * 37.0, 1.3)) > 0.4 ? 1.0 : 0.0);
			for (int j = 0; j < 2; j++) {
				if (j >= more) break;
				float hj = hash(vec2(B.x * 53.0 + float(j) * 7.1, 2.1));
				float Lj = B.y * (0.3 + 0.85 * hj) * (1.0 - exp(-max(s - 0.3 - float(j) * 0.35, 0.0) * (0.7 + 0.3 * hj)));
				float side = (j == 0 ? -sign(B.z + 0.01) : sign(B.z + 0.01));
				float xj = x + side * w * (0.3 + 0.55 * hash(vec2(B.x * 11.0 + float(j), 5.0)));
				float wj = wd * (0.55 + 0.35 * hash(vec2(B.x * 3.0 + float(j), 9.0)));
				float lj = (hash(vec2(B.x * 71.0 + float(j), 4.4)) - 0.5) * 0.55;
				vec2 m1 = vec2(xj + lj * Lj * 0.25, rim_bot + Lj * 0.55);
				vec2 e2 = vec2(xj + lj * Lj, rim_bot + Lj);
				float ddj = smin(taper(p, vec2(xj, rim_bot - 1.0), m1, wj, wj * 0.6), taper(p, m1, e2, wj * 0.6, wj * 0.4), 1.0);
				float bj = length(p - e2 - vec2(0.0, wj * 0.2)) - wj * 0.6;
				d = smin(d, smin(ddj, bj, 1.5), 2.0);
			}
			// it cools from its edges in, the drip's tip last (thinnest first, but the bead holds heat)
			float edge = clamp(-d / 3.0, 0.0, 1.0);
			t = clamp(t * (0.55 + 0.45 * edge) * (p.y > rim_bot ? 0.9 : 1.0), 0.0, 1.0);
			light += vec3(1.0, 0.42, 0.08) * exp(-max(d, 0.0) / 4.0) * exp(-s / COOL) * 0.5;
		}
		// the slate round a drip, scorched where the lava hung (below the ribbon)
		if (a >= land && p.y > rim_bot + 1.0 && chill < 0.5) soot = max(soot, (1.0 - smoothstep(0.0, 7.0, d)) * smoothstep(0.0, 1.5, a - land) * fade);
		float in_l = 1.0 - smoothstep(-0.7, 0.7, d);
		if (in_l <= 0.0) continue;
		// the surface (2.12, as the lava in the tyrannosaur's bite — CardRex: this one was a flat orange going brown,
		// thin cracks all of one width): molten, it churns — lighter and darker, rafts of scum riding in it, a bright
		// skin where it is thick; cooling, it sets plate by plate from its thin edge in: dark crust, the seams
		// between the plates glowing — wide at first, drawing in, going red, going out
		float thick = clamp(-d / 3.5, 0.0, 1.0);
		vec2 q = p * 0.3 + vec2(B.x * 13.0, 0.0);
		q += (vec2(fbm(q * 0.6 + vec2(0.0, now * 0.25 * t)), fbm(q * 0.6 + vec2(5.0, -now * 0.2 * t))) - 0.5) * 1.6;
		q.y -= now * 0.35 * t * (p.y > rim_bot ? 1.0 : 0.3);
		float churn = fbm(q * 1.1);
		float raft = smoothstep(0.52, 0.7, noise(q * 0.7 + 3.0));
		float molten = clamp(t * (0.7 + 0.5 * churn - 0.3 * raft) + 0.22 * thick * t, 0.0, 1.0);
		vec3 hot = lava_col(molten) * (0.62 + 0.48 * thick);
		hot += vec3(1.0, 0.85, 0.55) * smoothstep(0.5, 1.0, thick) * 0.25 * t;
		float cool = smoothstep(0.6, 0.05, t);
		vec2 pl = plates(q * 0.62);
		float set_k = smoothstep(0.0, 0.3, cool * 1.75 - pl.y * 0.55 + (1.0 - thick) * 0.3 - 0.12);
		float sw = mix(0.32, 0.04, smoothstep(0.1, 0.8, cool));
		float cr = (1.0 - smoothstep(0.0, sw, pl.x)) * (1.0 - smoothstep(0.6, 1.0, cool)) * (1.0 - 0.7 * chill);
		vec3 crust = mix(vec3(0.04, 0.03, 0.028), vec3(0.1, 0.08, 0.07), noise(p * 0.6));
		// (a plate stands a little proud of its seams; a lit top edge on the crust — the light from the top left)
		crust *= 0.75 + 0.4 * smoothstep(0.0, 0.25, pl.x);
		crust += vec3(0.12, 0.1, 0.08) * smoothstep(-1.5, 0.0, d) * smoothstep(0.6, 0.0, -d);
		if (chill > 0.0) {
			// obsidian: near black, glassy — a cold glint on its thick top, a thin lit rim
			// (11.12: a glint by noise left white blotches over the black — now the light is the drop's own shape's: a
			// smooth sheen on the side that faces the light from the top left, and the thin lit rim)
			vec2 gd = vec2(dFdx(d), dFdy(d));
			vec2 nrm = gd / max(length(gd), 1e-4);
			float face = max(dot(-nrm, normalize(vec2(-0.6, -0.8))), 0.0);
			float sheen = face * face * smoothstep(0.0, 2.0, -d) * (1.0 - smoothstep(2.0, 5.0, -d));
			vec3 glass = vec3(0.012, 0.013, 0.02) + vec3(0.45, 0.55, 0.7) * sheen * 0.6;
			glass += vec3(0.3, 0.38, 0.5) * smoothstep(-1.2, 0.0, d) * smoothstep(0.8, 0.0, -d) * 0.4;
			crust = mix(crust, glass, chill);
		}
		vec3 crack_col = lava_col(clamp(mix(0.9, 0.3, smoothstep(0.2, 0.9, cool)), 0.0, 1.0));
		float crust_k = set_k;
		vec3 col = mix(hot, mix(crust, crack_col, cr), crust_k);
		// a crust crumbles away: it breaks into bits at its edges first
		float alpha = in_l * fade;
		if (fade < 1.0) alpha *= step(1.0 - fade, noise(p * 0.7 + B.x * 3.0) * 0.8 + 0.2 + clamp(-d / 6.0, 0.0, 1.0) * 0.4);
		lava = mix(lava, vec4(col, 1.0), alpha);
		light += crack_col * cr * crust_k * in_l * 0.35 * fade;
	}
	// each piece draws its own side of the ribbon's lower edge
	float mine = part == 0 ? 1.0 - smoothstep(rim_bot - 0.5, rim_bot + 0.5, p.y) : smoothstep(rim_bot - 1.0, rim_bot, p.y);
	lava.a *= mine;
	light *= mine;
	if (part == 1) {
		if (glow == 1) { COLOR = vec4(light, 1.0); }
		else {
			vec4 sc = vec4(0.12, 0.06, 0.03, soot * 0.55);
			COLOR = vec4(mix(sc.rgb, lava.rgb, lava.a), lava.a + sc.a * (1.0 - lava.a));
		}
	} else if (glow == 1) {
		// the card's brass frame: hot veins in the metal itself (22.11: a plain red band looked like a red frame) -
		// thin glowing cracks wandering along the brass, slowly crawling, waves of heat running round the frame,
		// brightest by the fresh drops; a faint dull red under them
		vec2 cq = abs(p - card * 0.5) - card * 0.5 + frame_r;
		float e = -(length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - frame_r);
		// (the brass: the card's first frame_in points, its dark outer line left alone)
		float brass = smoothstep(1.0, 2.0, e) * smoothstep(-0.9, 0.3, sd_win(p, card, frame_in, win_r));
		float ribbon = (1.0 - smoothstep(0.0, (rim_bot - rim_top) * 0.5 + 1.0, abs(p.y - (rim_top + rim_bot) * 0.5)))
			* step(rim_l - 24.0, p.x) * step(p.x, rim_r + 24.0);
		float metal = max(brass, ribbon);
		if (metal > 0.0) {
			float k = clamp(heat + hot_sum * 0.2, 0.0, 1.0);
			vec2 q = p * 0.07;
			float n1 = fbm(q + vec2(now * 0.035, -now * 0.025));
			float n2 = fbm(q * 2.3 + vec2(-now * 0.05, now * 0.04) + 5.0);
			float v1 = pow(1.0 - abs(2.0 * n1 - 1.0), 16.0);
			float v2 = pow(1.0 - abs(2.0 * n2 - 1.0), 22.0) * 0.6;
			float veins = max(v1, v2);
			// heat waves running round the frame (along its length: x + y, both ways round)
			float run = 0.5 + 0.5 * sin((p.x + p.y) * 0.035 - now * 1.4) * sin((p.x - p.y) * 0.021 + now * 0.9);
			float burn = clamp(k * (0.45 + 0.55 * run) + near * 1.4, 0.0, 1.6);
			vec3 vcol = mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.62, 0.15), clamp(veins * burn - 0.2, 0.0, 1.0));
			light += vcol * veins * burn * metal * 1.1;
			light += vec3(0.5, 0.06, 0.01) * metal * (0.1 + 0.25 * near) * k;
		}
		COLOR = vec4(light, 1.0);
	} else {
		COLOR = lava;
	}
	if (p.y > hole_y) COLOR *= 1.0 - hole_k;
}
