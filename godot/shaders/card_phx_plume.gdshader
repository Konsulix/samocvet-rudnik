shader_type canvas_item;
// (11.12) The phoenix's card (CardPhoenix), second go (the user: the card's brass and slate grown over with smouldering
// feathers; burning, everything they cover burns and falls away; then it all comes back, rewound). The skull's own
// feathers (bone.gdshader skin 9) in 2D: a plumage of overlapping contour feathers, rounded vanes on a shaft, frayed,
// barbed, each lying over the root of the next, in the skull's own bird's colours, embers along their edges in slow
// waves. All a function of one clock (burn: how far the fire has run from the skull, in points): at the front a
// feather blazes and shrivels; behind it the card itself burns through — a charred, glowing, ragged edge, and past it
// nothing but the dark; ash flakes fall from where it burned. Rewinding is the same clock run back.
// Drawn twice: on the card's frame (over its brass, under its window and panel) and in the panel (over its slate,
// under its words); `pos` is this rect's place on the card, so the plumage runs on unbroken from one to the other.
uniform vec2 size = vec2(300.0, 200.0);
uniform vec2 pos = vec2(0.0);           // this rect's top left on the card
uniform vec2 card = vec2(360.0, 600.0);
uniform float corner = 19.5;
uniform int mode = 0;                   // 0: the frame (not over the window, not over the panel); 1: the panel; 2: the ribbon over the panel (its own shape the mask)
uniform vec4 win = vec4(0.0);           // the stone's window on the card: x, y, w, h
uniform vec4 pan = vec4(0.0);           // the info panel on the card
uniform float win_r = 15.0;
uniform float info_r = 30.0;
uniform vec2 org = vec2(180.0, 200.0);  // the skull on the card: the fire runs out from it
uniform float burn = -1.0;              // the fire's reach (pt); < 0: none
uniform float clock = 0.0;              // the burn's own time (s): what is falling falls by it
uniform float flare = 0.0;              // the embers flaring
uniform float speed = 260.0;            // the fire's pace (pt/s), as CardPhoenix drives it
uniform int pal = 2;
uniform vec4 touch[16];                  // where a finger went over the feathers (card): x, y, when
uniform float now_t = 0.0;
uniform bool live = false;               // burning: this stands in for the card itself (its frame, slate, window's backdrop hidden)
uniform vec3 win_col = vec3(0.16, 0.12, 0.06);
uniform sampler2D win_tex : filter_linear;   // the studio's own backdrop, no find                    // the skull's bird: 0 magpie, 1 starling, 2 pheasant, 3 peacock, 4 owl

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1) * 0.3 + vn(p * 4.3) * 0.15; }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0, 1.0) / 3.0) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float sd_round(vec2 p, vec2 c, vec2 hs, float r) {
	vec2 q = abs(p - c) - (hs - vec2(r));
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float touch_k(vec2 cp) {
	float tk = 0.0;
	for (int i = 0; i < 16; i++) {
		float ta = now_t - touch[i].z;
		if (ta < 0.0 || ta > 4.0) continue;
		float d = length(cp - touch[i].xy);
		tk = max(tk, (1.0 - smoothstep(10.0, 34.0, d)) * (1.0 - smoothstep(0.6, 4.0, ta)));
	}
	return tk;
}

// sparks thrown up from where a finger went: each a streak rising and fading, clock-driven
float touch_sparks(vec2 cp) {
	float sp = 0.0;
	for (int i = 0; i < 16; i++) {
		float ta = now_t - touch[i].z;
		if (ta < 0.0 || ta > 1.6) continue;
		for (int k = 0; k < 4; k++) {
			float sd = touch[i].z * 13.7 + float(k) * 7.31;
			float a = fract(sin(sd) * 43758.5);
			float b = fract(sin(sd + 1.7) * 43758.5);
			vec2 p0 = touch[i].xy + vec2((a - 0.5) * 40.0, (b - 0.5) * 20.0);
			vec2 v = vec2((a - 0.5) * 30.0, -60.0 - b * 70.0);
			vec2 p = p0 + v * ta + vec2(0.0, 25.0) * ta * ta;
			vec2 dv = normalize(v + vec2(0.0, 50.0) * ta);
			vec2 q = cp - p;
			float along = dot(q, dv);
			float off = length(q - dv * clamp(along, -6.0, 0.0));
			sp += (1.0 - smoothstep(0.4, 1.6, off)) * (1.0 - ta / 1.6);
		}
	}
	return sp;
}

vec3 fire(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(vec3(0.45, 0.04, 0.02), vec3(1.0, 0.35, 0.05), smoothstep(0.0, 0.4, h));
	c = mix(c, vec3(1.0, 0.75, 0.2), smoothstep(0.35, 0.7, h));
	return mix(c, vec3(1.0, 0.97, 0.85), smoothstep(0.75, 1.0, h));
}

const float CELL = 11.0;     // a feather's cell (pt)
const float CATCH = 34.0;    // the blazing band at the fire's front (pt)

// how a point stands to the fire: 0 untouched, 0..1 its feather catching, past 1 burnt
float fire_at(vec2 cp) {
	if (burn < 0.0) return 0.0;
	float d = length(cp - org) + (fbm(cp * 0.04) - 0.5) * 50.0;
	return (burn - d) / CATCH;
}

void fragment() {
	vec2 cp = pos + UV * size;          // on the card
	// where this rect draws at all
	float dc = sd_round(cp, card * 0.5, card * 0.5, corner);
	if (dc > 0.0) discard;
	bool in_win = false;
	if (mode == 0) {
		// (not over the panel itself — its own layer has it; the brass below and beside it is the frame's)
		float pr = cp.y < pan.y + info_r ? info_r : 13.0;
		if (sd_round(cp, pan.xy + pan.zw * 0.5, pan.zw * 0.5 - vec2(1.0), pr) < 0.0) discard;
		if (sd_round(cp, win.xy + win.zw * 0.5, win.zw * 0.5, win_r) < 0.0) {
			// (the window: its backdrop is ours while it burns — the studio is drawn clear over it)
			if (!live) discard;
			in_win = true;
		}
	}
	// the plumage: feathers in cells, pointing away from the skull, the one rooted nearer the skull on top
	vec2 away = normalize(cp - org + vec2(0.0, 1e-3));
	vec2 F = away;
	vec2 S = vec2(-F.y, F.x);
	vec2 fq = cp / CELL + vec2(fbm(cp * 0.03), fbm(cp * 0.03 + 4.0)) * 0.6;
	vec2 base = floor(fq);
	float L = 1.7, W = 1.15;
	float top = -1e9;
	vec2 loc = vec2(0.0);
	float fid = 0.0;
	float f_fire = 0.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 g = base + vec2(float(x), float(y));
		vec2 cen = g + vec2(h2(g), h2(g + 17.0)) * 0.8 + 0.1;
		vec2 d = fq - cen;
		float k = 0.8 + 0.4 * h2(g + 5.0);
		float ly = dot(d, F) / (L * k) + 0.5;
		float lx = dot(d, S) / (W * 0.5 * k) + (h2(g + 9.0) - 0.5) * 0.5 * ly;
		float r = lx * lx + (ly - 0.5) * (ly - 0.5) * 4.0;
		float front = -length(cen * CELL - org) + h2(g + 3.0) * 6.0;
		float fz = fire_at(cen * CELL);
		// a feather catching shrinks as it burns; gone once burnt
		float rmax = fz >= 1.0 ? 0.0 : 1.0 - clamp(fz, 0.0, 1.0) * 0.6;
		if (r < rmax && front > top) { top = front; loc = vec2(lx, ly); fid = h2(g + 41.0); f_fire = clamp(fz, 0.0, 1.0); }
	}
	float here = fire_at(cp);
	vec4 outc = vec4(0.0);
	if (in_win) {
		// the studio's dark backdrop, its warm haze round the stone
		outc = vec4(texture(win_tex, (cp - win.xy) / win.zw).rgb, 1.0);
	} else if (top > -1e8) {
		float lx = loc.x, ly = loc.y;
		float r = sqrt(lx * lx + (ly - 0.5) * (ly - 0.5) * 4.0);
		float ang = atan(lx, ly - 0.5);
		float fray = vn(vec2(ang * 5.0, fid * 40.0)) * 0.22 + vn(vec2(ang * 17.0, fid * 40.0 + 3.0)) * 0.1;
		float inside = 1.0 - smoothstep(0.82 - fray, 1.0 - fray * 0.6, r);
		float shaft = 1.0 - smoothstep(0.03, 0.08, abs(lx));
		float bph = (ly * 2.3 - abs(lx) * 0.55) * 26.0;
		float barb = mix(0.5, 0.5 + 0.5 * sin(bph * 6.2832), clamp(1.6 - fwidth(bph) * 1.6, 0.0, 1.0));
		vec3 dark, tip, gl;
		float gk;
		float t = fid;
		if (pal == 0) { dark = vec3(0.016, 0.018, 0.024); tip = dark; gl = hue(fract(0.42 + t * 0.2)); gk = 0.55; }
		else if (pal == 1) { dark = vec3(0.015, 0.012, 0.016); tip = vec3(0.38, 0.28, 0.15); gl = hue(fract(0.72 + t * 0.2)); gk = 0.4; }
		else if (pal == 2) { dark = mix(vec3(0.11, 0.025, 0.006), vec3(0.17, 0.05, 0.01), t); tip = vec3(0.01, 0.007, 0.005); gl = vec3(0.5, 0.45, 0.1); gk = 0.3; }
		else if (pal == 3) { dark = mix(vec3(0.0, 0.025, 0.035), vec3(0.004, 0.012, 0.05), t); tip = dark; gl = hue(fract(0.48 + t * 0.15)); gk = 0.6; }
		else { dark = mix(vec3(0.045, 0.022, 0.009), vec3(0.085, 0.045, 0.02), t); tip = vec3(0.24, 0.19, 0.12); gl = vec3(0.0); gk = 0.0; }
		// (2D: these are sRGB on the canvas, the skull's were linear — brought up to match how they read there)
		dark = sqrt(dark) * 0.55;
		tip = sqrt(tip) * 0.6;
		vec3 fe = dark * (0.7 + 0.6 * barb);
		if (pal == 4) fe = mix(fe, vec3(0.06, 0.04, 0.03), smoothstep(0.45, 0.6, 0.5 + 0.5 * sin(ly * 16.0 + fid * 6.0)) * 0.85);
		if (pal == 2) fe = mix(fe, tip, smoothstep(0.62, 0.8, r));
		fe += gl * gk * 0.12 * (0.3 + 1.4 * fid) * (0.55 + 0.45 * barb) * (1.0 - smoothstep(0.75, 1.0, r));
		fe = mix(fe, dark * 2.2 + vec3(0.08), shaft * 0.5 * (1.0 - smoothstep(0.55, 0.9, ly)));
		fe *= mix(0.6, 1.0, inside);
		// lit from the upper left: each feather a bulge toward its tip
		fe *= 0.85 + 0.3 * ly * inside;
		// smouldering: embers along each feather's edge and shaft, in slow waves running out from the skull
		float wave = 0.5 + 0.5 * sin(TIME * 1.4 - length(cp - org) * 0.035 + fid * 4.0);
		float edge = smoothstep(0.7, 0.98, r) + shaft * 0.6;
		vec3 hot = mix(vec3(1.0, 0.3, 0.05), vec3(1.0, 0.75, 0.25), wave);
		// a finger over them: the feathers under it flare bright, their embers running, and smoulder down
		fe += hot * (edge * (0.25 + 0.9 * pow(wave, 3.0)) * (1.0 + flare * 2.0) + 0.03);
		// catching fire: the whole feather blazes, white-hot at its edge, and shrivels
		// (blazing from its edge in: a white-hot rim, red-orange flame flickering over it, its heart charring dark)
		float fl_n = vn(vec2(ang * 6.0 + TIME * 3.0, fid * 30.0 + TIME * 4.0));
		vec3 blaze = mix(vec3(0.12, 0.03, 0.01), fire(0.25 + 0.55 * smoothstep(0.45, 1.0, r) + 0.25 * fl_n), smoothstep(0.3, 0.75, r + f_fire * 0.4 + fl_n * 0.2));
		fe = mix(fe, blaze, smoothstep(0.0, 0.3, f_fire));
		// (under the words: darker and calmer, the words must read over it)
		if (mode == 1) fe = mix(fe * 0.55, fe, smoothstep(0.0, 0.3, f_fire));
		// a finger over them (11.12, the user: too weak) — the feathers under it catch: flame licks over them from
		// their edges, white-hot where it passed just now, then they glow red and smoulder down over seconds
		float tk = touch_k(cp);
		if (tk > 0.0) {
			float tf = vn(vec2(ang * 7.0 + TIME * 4.0, fid * 30.0 - TIME * 6.0));
			vec3 lick = fire(0.12 + 0.35 * smoothstep(0.4, 1.0, r) + 0.2 * tf + 0.2 * tk);
			float lk = tk * smoothstep(0.35, 0.95, r + tf * 0.35);
			fe = mix(fe, lick * (mode == 1 ? 0.75 : 0.95), min(1.0, lk * 1.15));
			fe += hot * tk * edge * (0.25 + 0.35 * tf) * (mode == 1 ? 0.5 : 1.0);
		}
		outc = vec4(fe, 1.0);
	} else {
		// (between feathers: their dark down, the card never shows through)
		outc = vec4(mode == 1 ? vec3(0.06, 0.04, 0.03) : vec3(0.09, 0.05, 0.03), 1.0);
	}
	// where the fire has passed: the card itself burnt through — a ragged charred edge glowing, nothing past it
	float through = here - 1.4;
	if (through > -0.6) {
		float rag = (fbm(cp * 0.12) - 0.5) * 0.5;
		float hole = smoothstep(0.0 + rag, 0.15 + rag, through);
		float rim = smoothstep(-0.6 + rag, -0.05 + rag, through) * (1.0 - hole);
		vec3 char_c = mix(vec3(0.05, 0.03, 0.02), fire(0.5 + 0.3 * vn(cp * 0.3 + clock)), smoothstep(0.4, 1.0, rim));
		outc = vec4(mix(outc.rgb, char_c, rim), max(outc.a, rim));
		// the hole: nothing — the screen behind the card
		outc.a *= 1.0 - hole;
	}
	// ash: flakes falling from where it burned (each cell's flake starts falling as the fire reaches it), the same
	// clock run back lifts them home
	// (11.12, the user: no ash hanging in the empty air — off)
	if (false) {
		vec2 cell = floor(cp / 7.0);
		for (int k = 0; k < 18; k++) {
			vec2 c0 = cell - vec2(0.0, float(k));
			vec2 sp = (c0 + vec2(h2(c0 + 2.2), h2(c0 + 7.7))) * 7.0;
			float d0 = length(sp - org) + (fbm(sp * 0.04) - 0.5) * 50.0;
			float t0 = d0 / speed;
			float tt = clock - t0 - 0.12;
			if (tt <= 0.0 || h2(c0 + 4.4) < 0.82) continue;
			vec2 fp = sp + vec2(sin(tt * 3.0 + h2(c0) * 6.0) * 4.0, 0.5 * 90.0 * tt * tt);
			float fr = length(cp - fp);
			float fl = (1.0 - smoothstep(0.8, 1.8 + h2(c0 + 1.0) * 1.2, fr)) * (1.0 - smoothstep(1.5, 2.6, tt));
			vec3 fc = mix(fire(0.55), vec3(0.35, 0.33, 0.31), smoothstep(0.0, 0.6, tt));
			outc = vec4(mix(outc.rgb, fc, fl), max(outc.a, fl));
		}
	}
	// (soft at the card's very edge)
	if (!in_win) {
		float sp = touch_sparks(cp);
		if (sp > 0.0) outc = vec4(outc.rgb + vec3(1.0, 0.65, 0.25) * sp * 1.5, max(outc.a, min(1.0, sp)));
	}
	outc.a *= smoothstep(0.0, -0.8, dc);
	COLOR = outc;
}
