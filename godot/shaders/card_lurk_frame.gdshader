shader_type canvas_item;
render_mode blend_premul_alpha;
// (14.12) The lurker's card: its brass frame in the swamp («the frame needs an effect of its own»). Only on the brass
// band of the card (inside its rounded outline, outside the window) and on the ribbon over the panel — the waterline:
//  - under the waterline (the band down the panel's sides and along the bottom) the brass is drowned: dark, slimy green,
//    duckweed stuck to it;
//  - just over it a tide line: green slime creeping up in streaks, a dark wet band;
//  - the swamp's light thrown up on the brass: rippling bands of light crawling up from the water, brighter when the
//    water is stirred (rings, the lunge);
//  - duckweed stuck along the ribbon, and moss in the corners;
//  - after the lunge's splash the whole frame is wet: a sheen, and drops running down it.
// Premultiplied: the slime laid over the brass, the light added. Lengths in the card's points.

uniform vec2 size = vec2(360.0, 600.0);
uniform float r = 19.5;
uniform float frame_in = 7.0;
uniform float win_r = 15.0;
uniform float now = 0.0;
uniform float panel_y = 400.0;     // the waterline: the info panel's top
uniform float stir = 0.0;          // how stirred the water is now (rings, the creature moving), 0..1
uniform float wet = 0.0;
uniform float grow = 0.0;          // the layer runs this far out past the card all round (its brass picture does)           // the splash: the frame wet all over, drying
uniform vec4 panel = vec4(0.0);    // the info panel in the card's points: x, y, width (the ribbon runs round its top)
uniform float panel_r = 22.0;      // its top corners
uniform vec4 flags[2];             // the ribbons' boxes: nothing stuck over them
uniform vec2 rim_x = vec2(9.0, 351.0);   // the ribbon's legs: the middle of the card's rim strip, left and right
uniform float rim_w = 5.6;               // Reveal.RIM_WIDE
uniform float rim_up = 46.0;             // Reveal.RIM_UP: how far down the card's rim its legs run

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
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
// duckweed stuck to the brass: little ovals, scattered irregularly
float fronds(vec2 p, float dens) {
	vec2 q = p / 3.0;
	vec2 i = floor(q);
	float on = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 c = i + vec2(float(k % 2), float(k / 2));
		if (h2(c + 5.0) > dens) continue;
		vec2 cc = c + vec2(h2(c + 7.0), h2(c + 9.0));
		float a = h2(c + 11.0) * 6.283;
		vec2 d = q - cc;
		d = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
		float rr = mix(0.32, 0.55, h2(c + 13.0));
		on = max(on, smoothstep(1.0, 0.7, length(d / vec2(rr, rr * 0.72))));
	}
	return on;
}

void fragment() {
	vec2 p = UV * (size + 2.0 * grow) - grow;
	vec2 c = size * 0.5;
	float sd = -sd_box(p - c, c + grow, r + grow);
	float win = sd_box(p - c, c - vec2(frame_in), win_r);
	// the ribbon over the panel: the waterline itself — along the panel's top and round its rounded corners, as the
	// brass ribbon runs (not straight across: it stuck out past the corners — «as was fixed for the horse»)
	// (14.12, the user: still bare in the corners) the ribbon is no circle there: Reveal.rim_path — round each corner an
	// ellipse from the panel's corner centre out to the card's own rim (rim_x: its left and right legs), up by R + w/2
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
		// the distance off its middle line, in points (the ellipse scaled back by its radius along the way out)
		float e = length(q);
		vec2 dir = q / max(e, 0.0001);
		rd = (e - 1.0) * length(dir * vec2(ax, ay));
	} else if (pq.x < pr || pq.x > panel.z - pr) {
		// the legs down the card's rim, under the corners
		rd = min(abs(p.x - rim_x.x), abs(p.x - rim_x.y));
	} else {
		rd = -pq.y - rw * 0.5;
	}
	float rib = smoothstep(rw * 0.5 + 2.5, rw * 0.5, abs(rd)) * step(-0.5, sd);
	if (pq.y > yc) rib *= smoothstep(yc + rim_up, yc, pq.y);
	for (int i = 0; i < 2; i++) {
		vec4 f = flags[i];
		if (f.z > 0.0 && p.x > f.x && p.x < f.x + f.z && p.y > f.y && p.y < f.y + f.w) rib = 0.0;
	}
	float band = smoothstep(-0.5, 1.0, sd) * smoothstep(-0.8, 0.6, win);
	float m = max(band, rib);
	if (m <= 0.001) discard;
	float wl = p.y - panel_y;           // over the water < 0, under it > 0
	vec3 col = vec3(0.0);
	float a = 0.0;
	// under the water: the brass drowned — dark slimy green, duckweed stuck on it
	float under = smoothstep(-2.0, 3.0, wl);
	// (15.12, lighter: each noise only where its part can show — the result the same)
	if (under > 0.0) {
		float sl = fbm(p * 0.12 + 4.0);
		vec3 slime = mix(vec3(0.03, 0.06, 0.02), vec3(0.16, 0.26, 0.05), smoothstep(0.3, 0.75, sl));
		float uk = under * (0.7 + 0.25 * smoothstep(0.4, 0.6, sl));
		col += slime * uk;
		a += uk;
	}
	// the tide line: slime creeping up in streaks over the waterline, a dark wet band under it
	// (none under the water, nor past its reach — 104 pt at most)
	float tide = 0.0;
	if (under < 1.0 && wl > -104.0) {
		float streak = fbm(vec2(p.x * 0.25, p.y * 0.02) + 9.0);
		float reach = 14.0 + 90.0 * streak * streak;
		tide = (1.0 - under) * smoothstep(-reach, -reach * 0.25, wl) * smoothstep(0.3, 0.55, fbm(p * 0.18 + 2.0) + 0.25);
		col += mix(vec3(0.06, 0.11, 0.03), vec3(0.18, 0.27, 0.06), vn(p * 0.5)) * tide * 0.85;
		a += tide * 0.85 * (1.0 - a);
	}
	float wetband = (1.0 - under) * smoothstep(-22.0, -2.0, wl);
	col = col * (1.0 - wetband * 0.25);
	a += wetband * 0.45 * (1.0 - a);
	// duckweed stuck along the waterline (the ribbon), thinning out down the sides under it and up the tide line
	float stick = exp(-pow(abs(wl + 1.0) / 6.0, 2.0)) * 0.6 + (under > 0.0 ? under * 0.4 * smoothstep(0.35, 0.65, fbm(p * 0.04 + 31.0)) : 0.0) + tide * 0.25;
	float fr = fronds(p + vec2(0.0, sin(now * 0.4 + p.x * 0.05) * 0.4), stick);
	vec3 fc = mix(vec3(0.27, 0.43, 0.06), vec3(0.5, 0.6, 0.13), h2(floor(p / 3.0) + 3.0));
	col = mix(col, fc, fr);
	a = mix(a, 1.0, fr);
	// moss in the corners of the card
	vec2 cq = min(p, size - p);
	if (length(cq) < 26.0) {
		float corner = smoothstep(26.0, 8.0, length(cq)) * smoothstep(0.45, 0.6, fbm(p * 0.3 + 17.0));
		vec3 moss = mix(vec3(0.1, 0.17, 0.04), vec3(0.24, 0.34, 0.08), vn(p * 0.9));
		col = mix(col, moss, corner * band);
		a = mix(a, 1.0, corner * band);
	}
	// the top of the frame, far over the water: the swamp's damp — moss in clumps along the bars, beads of
	// condensation that swell, shine, and now and then run down
	float high = smoothstep(-120.0, -220.0, wl) * band;
	if (high > 0.0) {
	float clump = smoothstep(0.55, 0.68, fbm(p * 0.09 + 41.0)) * high;
	vec3 mc = mix(vec3(0.08, 0.14, 0.03), vec3(0.26, 0.38, 0.09), vn(p * 1.1 + 3.0));
	col = mix(col, mc, clump * 0.9);
	a = mix(a, 1.0, clump * 0.9);
	{
		vec2 bq = p / 4.0;
		vec2 bi = floor(bq);
		float bd = 0.0;
		for (int k = 0; k < 4; k++) {
			vec2 ci = bi + vec2(float(k % 2), float(k / 2));
			if (h2(ci + 61.0) > 0.22) continue;
			float life = fract(now / mix(6.0, 13.0, h2(ci + 67.0)) + h2(ci + 71.0));
			float rr = mix(0.12, 0.38, smoothstep(0.0, 0.85, life)) * (1.0 - smoothstep(0.9, 1.0, life));
			vec2 cc = ci + vec2(h2(ci + 73.0), h2(ci + 79.0)) * 0.6 + 0.2;
			cc.y += smoothstep(0.88, 1.0, life) * 2.5;
			float d = length(bq - cc);
			bd = max(bd, smoothstep(rr, rr * 0.5, d) * 0.5 + smoothstep(rr * 0.45, 0.0, length(bq - cc + vec2(rr, rr) * 0.3)) * 0.9 * step(0.01, rr));
		}
		col += vec3(0.75, 0.85, 0.8) * bd * high * (1.0 - clump);
	}
	}
	// the swamp's light on the brass: bands of light rippling up from the water, over the waterline, fading upward
	float up = smoothstep(150.0, 0.0, -wl) * (1.0 - under);
	// (soft: the light off the water is wide and blurred, it swells and fades rather than striping)
	vec3 light = vec3(0.0);
	if (up > 0.0 && band > 0.0) {
		float rip = sin(-wl * 0.12 - now * 1.6 + fbm(p * 0.03 + vec2(0.0, now * 0.15)) * 6.0);
		float rip2 = sin(-wl * 0.07 - now * 1.0 + p.x * 0.02 + fbm(p * 0.025 + 5.0) * 4.0);
		float lightk = (smoothstep(0.1, 1.0, rip) * 0.6 + smoothstep(0.3, 1.0, rip2) * 0.45) * up;
		lightk *= 0.4 + 0.9 * stir;
		light = vec3(0.75, 0.95, 0.5) * lightk * 0.7 * (1.0 - tide * 0.5) * band;
	}
	// the splash: wet all over — a sheen, drops running down
	if (wet > 0.0) {
		float sheen = smoothstep(0.55, 0.9, vn(vec2(p.x * 0.06, p.y * 0.015 - now * 0.3))) * wet;
		vec2 dq = vec2(p.x / 6.0, 0.0);
		float col_i = floor(dq.x);
		float sp = mix(14.0, 34.0, h2(vec2(col_i, 3.0)));
		float dy = fract((p.y + now * sp + h2(vec2(col_i, 7.0)) * 400.0) / 90.0);
		float drop = step(h2(vec2(col_i, 1.0)), 0.55) * smoothstep(0.35, 0.0, abs(fract(dq.x) - 0.5) - 0.12)
			* (smoothstep(0.0, 0.03, dy) * smoothstep(0.12, 0.04, dy) + smoothstep(0.12, 0.4, dy) * 0.25 * smoothstep(0.6, 0.12, dy));
		light += vec3(0.8, 0.9, 0.85) * (sheen * 0.35 + drop * 0.8 * wet);
		col *= 1.0 - wet * 0.2;
		a += wet * 0.2 * (1.0 - a);
	}
	COLOR = vec4((col + light) * m, a * m);
}
