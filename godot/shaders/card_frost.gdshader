shader_type canvas_item;
// The frost bloom of a find out on its card (CardFrost): frost growing in from the rim, as frost creeps in from a window
// frame — rooted on the rim, its fronds reaching inward. A strip of frost grown from an edge (strip: GPT,
// art/frost_card/gen_strip.sh — rooted on its bottom edge, reaching up) is laid along each of a zone's four sides,
// turned so its roots are on that side; it is shown from the root outward as it grows, its reach wandering along the
// side, and thaws from the tips back. (22.11: a photo of frost revealed near the rim had fronds pointing anywhere —
// islands, tips toward the frame.) Two zones, each its own rim: the stone's frame (its oval kept clear) and the info
// panel. Drawn over the zone's ground, under what is on it.
render_mode blend_mix;
uniform sampler2D strip : filter_linear_mipmap, repeat_enable;
uniform vec2 card = vec2(360.0, 700.0);
uniform vec2 origin = vec2(0.0);
uniform vec2 rsize = vec2(360.0, 700.0);
uniform float grow = 0.0;    // 0..1: how far out the fronds have reached (1: the whole strip)
uniform float thaw = 0.0;
uniform float depth = 150.0; // how deep the strip runs in from the rim, points
uniform float opacity = 0.72; // how strong the frost is over the card
uniform float zone = 0.0;    // 0: the stone's frame, 1: the info panel
// (10.12) the polar night (a pair of legends): the frost lit by the aurora — green low, violet high, breathing with it
uniform float aurora = 0.0;
// (11.12) frost bloom on its own: the frost lights itself — whiter, a soft cold halo round the fronds, breathing, a pale
// light slowly running along it (beside the polar night the plain frost looked weak)
uniform float cold = 0.0;
// (11.12) fire and ice (a pair of legends): where a lava drop landed — x, y (the card's), seconds since, its size: the
// frost thaws back in a ring round it, its edge wet, and grows over it again
uniform vec4 holes[8];
// not alike, side to side (22.11: "grow it asymmetrically"): each side (bottom, top, left, right) starts at its own
// moment of the growth (sd), grows at its own pace (ss), and spreads along the rim from its own point (sa, 0..1 along)
uniform vec4 sd = vec4(0.0);
uniform vec4 ss = vec4(1.0);
uniform vec4 sa = vec4(0.5);

// (no sin() hash: in n1 the GPU computes h11(i + 1.0) fused, its rounding differs from h11 of the next cell's own i,
// and sin(x * 127.1) * 43758 turns that rounding into a different value — the noise jumped at every whole cell, the
// frost's reach with it: straight cuts in the frost. 22.11) A hash of small numbers: rounding stays rounding
float h11(float x) { x = fract(x * 0.1031); x *= x + 33.33; x *= x + x; return fract(x); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h11(i), h11(i + 1.0), f); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0)), f.x), f.y);
}

// one side: `a` along it, `d` in from it (points), `len` its length; i — which side (its own start, pace, spot)
// The frost shows as it grows ALONG its fronds (strip.g: how far a point is from the root along the frost, worked out
// from the picture), so the front runs out along each frond, the tips last — not on a line parallel to the rim
// (22.11: "rectangles in the growth" — fronts parallel to each side met at right angles).
vec2 side(float a, float d, float len, float salt, float i0, float i1, float i2, float i3) {
	float u = d / depth;
	// (no early return before the texture is read: a branch there broke the GPU's choice of the texture's blur)
	// (the strip repeats along the rim, and so — the texture's own setting — up and down too: its blur near u = 1 drew
	// in the dense rime of its root row, a straight line at the strip's depth; the tips' end fades out before it)
	// (the strip's top fifth is bare in the texture itself — a fade on the depth here cut the long fronds of the
	// sides on a straight line; 22.11)
	// (26.11: a thin straight line still stood at the strip's depth, the stone's whole height — at u = 1 the texture is
	// read on its top row, and the repeat's blur draws in the root row from its other edge. The read keeps off that
	// row, and the last few hundredths fade — narrow enough not to cut the long fronds)
	float inside = step(0.0, u) * (1.0 - smoothstep(0.955, 0.985, u));
	vec2 tx = texture(strip, vec2(a / (depth * 2.1) + salt * 0.37, 1.0 - clamp(u, 0.0, 1.0) * 0.975)).rg;
	float st = i0 * sd.x + i1 * sd.y + i2 * sd.z + i3 * sd.w;
	float sp = i0 * ss.x + i1 * ss.y + i2 * ss.z + i3 * ss.w;
	float at = i0 * sa.x + i1 * sa.y + i2 * sa.z + i3 * sa.w;
	float g = clamp((grow - st) / max(0.05, 1.0 - st), 0.0, 1.0) * sp;
	// spreading along the rim from its spot, and in waves along it: here long fronds, there only the rime
	float n = n1(a / 70.0 + salt * 17.0) * 0.65 + n1(a / 23.0 + salt * 5.0) * 0.35;
	float spread = clamp(g * 2.2 - abs(a / max(len, 1.0) - at) * 1.6, 0.0, 1.0);
	// the thaw is the growth backward, along the same fronds: the tips go first, the rime on the rim last
	// (22.11: thawing in patches of a value noise cut square holes — its cells show)
	float reach = spread * (0.2 + 0.85 * n) * 1.05 * (1.0 - thaw * (1.05 + 0.25 * n));
	float shown = 1.0 - smoothstep(reach - 0.08, reach, tx.g);
	// its halo: the strip blurred (its own small mip), shown a little more loosely
	vec2 th = textureLod(strip, vec2(a / (depth * 2.1) + salt * 0.37, 1.0 - clamp(u, 0.0, 1.0) * 0.975), 3.5).rg;
	float shown_h = 1.0 - smoothstep(reach - 0.15, reach + 0.04, th.g);
	return vec2(tx.r * shown, th.r * shown_h) * inside;
}

void fragment() {
	vec2 lp = UV * rsize;
	vec2 zs = zone > 0.5 ? rsize : card;
	vec2 zp = zone > 0.5 ? lp : origin + lp;
	// the four sides, each with its roots on its own edge
	vec2 fr2 = max(max(side(zp.x, zs.y - zp.y, zs.x, 0.0, 1.0, 0.0, 0.0, 0.0), side(zs.x - zp.x, zp.y, zs.x, 1.0, 0.0, 1.0, 0.0, 0.0)),
		max(side(zp.y, zp.x, zs.y, 2.0, 0.0, 0.0, 1.0, 0.0), side(zs.y - zp.y, zs.x - zp.x, zs.y, 3.0, 0.0, 0.0, 0.0, 1.0)));
	float fr = fr2.x;
	float halo = fr2.y;
	vec2 pc = origin + lp;
	float wet = 0.0;
	float fr0 = fr;   // (11.12: the wet ring lay over the bare card too — a grey mottled patch on the dark; only on the frost now)
	for (int i = 0; i < 8; i++) {
		vec4 hh = holes[i];
		if (hh.z > 30.0) continue;
		float R = (26.0 + hh.w * 5.0) * smoothstep(0.0, 0.7, hh.z) * (1.0 - smoothstep(8.0, 20.0, hh.z));
		float dd = length((pc - hh.xy) * vec2(1.0, 1.25)) + (n2(pc * 0.07 + hh.w) - 0.5) * 26.0 + (n2(pc * 0.25 + hh.w * 3.0) - 0.5) * 9.0;
		float keep = smoothstep(R * 0.75, R, dd);
		wet = max(wet, (1.0 - smoothstep(0.0, 9.0, abs(dd - R * 0.8))) * step(0.5, R) * n2(pc * 0.2 + 7.0));
		fr *= keep;
		halo *= keep;
	}
	// the stone's oval stays clear
	if (zone < 0.5) {
		vec2 so = (origin + lp - card * vec2(0.5, 0.34)) / (card * vec2(0.36, 0.22));
		float clear = smoothstep(0.4, 1.4, dot(so, so));
		fr *= clear;
		halo *= clear;
	}
	vec3 col = mix(vec3(0.62, 0.76, 0.92), vec3(0.97, 0.99, 1.0), smoothstep(0.3, 0.9, fr));
	// glitter, as snow in the sun (24.11: "a bit dull without it"): fine grains winking one by one, brighter in a band of
	// light that slowly sweeps over the card; here and there a bigger grain flares with a four-pointed star
	float fm = smoothstep(0.25, 0.7, fr);
	float sweep = 0.45 + 0.55 * pow(0.5 + 0.5 * sin((zp.x * 0.6 + zp.y) / 90.0 - TIME * 0.9), 3.0);
	float gl = 0.0;
	vec2 c1 = floor(lp / 3.2);
	float h = h21(c1);
	vec2 o1 = (fract(lp / 3.2) - (0.3 + 0.4 * vec2(h, fract(h * 37.0)))) * 3.2;
	float w1 = pow(max(0.0, sin(TIME * (1.6 + 2.2 * fract(h * 7.0)) + h * 60.0)), 24.0);
	gl += step(0.82, h) * w1 * exp(-dot(o1, o1) * 1.6) * 1.6;
	vec2 c2 = floor(lp / 14.0);
	float h2 = h21(c2 + 17.0);
	vec2 o2 = (fract(lp / 14.0) - (0.25 + 0.5 * vec2(h2, fract(h2 * 53.0)))) * 14.0;
	float w2 = pow(max(0.0, sin(TIME * (0.9 + 1.3 * fract(h2 * 11.0)) + h2 * 40.0)), 40.0);
	float star = exp(-dot(o2, o2) * 0.5) + (exp(-abs(o2.y) * 2.2) + exp(-abs(o2.x) * 2.2)) * exp(-length(o2) * 0.32) * 0.5;
	gl += step(0.86, h2) * w2 * star * 1.4;
	gl *= fm * sweep;
	vec3 gcol = vec3(1.0, 0.98, 0.92) * gl + vec3(0.55, 0.75, 1.0) * gl * gl * 0.3;
	if (aurora > 0.0) {
		float up = clamp(1.0 - zp.y / max(1.0, card.y), 0.0, 1.0);
		float sway = 0.5 + 0.5 * sin(zp.x / 70.0 + zp.y / 110.0 - TIME * 0.35);
		vec3 tint = mix(vec3(0.25, 1.0, 0.55), vec3(0.75, 0.4, 1.0), clamp(up * 0.8 + sway * 0.45 - 0.15, 0.0, 1.0));
		float breath = 0.65 + 0.35 * sin(TIME * 0.7 + zp.x / 160.0);
		float lum = max(col.r, max(col.g, col.b));
		col = mix(col, tint * lum * 1.25, clamp(fr * 1.6, 0.0, 1.0) * 0.85 * breath * aurora);
		gcol *= mix(vec3(1.0), tint * 1.3, 0.6 * aurora);
	}
	gl *= step(0.02, fr);
	float a_f = clamp(fr * opacity * (1.0 + 0.45 * cold) + gl * 0.9 + wet * 0.12 * smoothstep(0.05, 0.4, fr0), 0.0, 1.0);
	vec3 c_f = min(col + gcol, vec3(1.4));
	if (cold > 0.0) {
		float breath = 0.75 + 0.25 * sin(TIME * 0.8 + zp.x / 140.0);
		float run = pow(max(0.5 + 0.5 * sin((zp.y * 0.8 - zp.x * 0.3) / 60.0 + TIME * 1.1), 0.0), 8.0);
		c_f = mix(c_f, vec3(0.9, 0.97, 1.0), clamp(fr * 1.4, 0.0, 1.0) * 0.5 * cold) + vec3(0.25, 0.4, 0.5) * fr * run * cold;
		// the halo under the frost: a cold pale blue
		float a_h = clamp(halo * 1.3 - fr * 0.3, 0.0, 1.0) * 0.42 * cold * (breath + run * 0.6);
		vec3 c_h = vec3(0.55, 0.8, 1.0);
		float a = a_f + a_h * (1.0 - a_f);
		COLOR = vec4((c_f * a_f + c_h * a_h * (1.0 - a_f)) / max(a, 1e-4), a);
	} else {
		COLOR = vec4(c_f, a_f);
	}
}
