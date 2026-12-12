// (9.12) The shadows on Yaga's card (CardYaga): everything written on the panel throws a long shadow away from the
// skull's eyes. Read off the screen: what is bright on the dark slate (the words, the badges' brass, the buttons) is
// what casts; a pixel is in shadow when, on its way to the light, it passes behind one of them — softer the further
// (the screen's own blur levels). The light trembles with the fire: so do the shadows.
shader_type canvas_item;
#include "res://shaders/card_yaga.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec2 org = vec2(0.0);            // this rect's corner on the card
uniform vec2 area = vec2(300.0, 200.0);  // and its size
uniform float len = 150.0;
uniform float k = 0.9;
uniform vec2 fire_at = vec2(0.0);   // (the strongest fire on the panel: a second light, its own shadows)
uniform float fire_k = 0.0;
uniform vec2 jpt = vec2(0.0);   // (10.12) screen uv per card point, from the code: 0 — from derivatives

float yz_m(vec3 c) {
	// (12.12, as the bear's den: the panel's brass — yellow-brown, dark in its blue — cast a strip along each side;
	// the writing is bright in every channel, white and gold)
	return smoothstep(0.26, 0.5, max(c.r, max(c.g, c.b))) * smoothstep(0.17, 0.3, min(c.r, min(c.g, c.b)));
}

// what of the panel stands between p and a light at `lp` (in the card's points): soft, a step of its own per pixel
float yz_shade(vec2 p, vec2 pc, vec2 lp, float ln, float jit, vec2 j, vec2 suv, float near) {
	vec2 to = lp - pc;
	float dl = length(to);
	vec2 d = to / max(dl, 0.001);
	// (12.12, «a black rectangle of shadows»: the fire's light stands on the word that burns — bright, so every ray to it
	// ended inside a caster and the whole panel was in its shadow, up to the panel's square edge; the light's own
	// surroundings, `near` of it, cast nothing)
	float L = min(ln, dl - near);
	if (L <= 0.0) return 0.0;
	// (12.12: the march goes from the light's end — whatever bright the light sits in, inside the panel, casts nothing
	// until the way is out of it, whatever its size, on every side; the eyes up in the stone's window sit in nothing)
	vec2 lq = lp - (pc - p);
	bool held = lq.x > 9.0 && lq.y > 12.0 && lq.x < area.x - 9.0 && lq.y < area.y - 6.0
		&& yz_m(textureLod(scr, suv + (lq - p) * j, 3.0).rgb) > 0.08;   // (blurred: a word whole, not one letter)
	float occ = 0.0;
	float acc = 0.0;
	const int N = 40;
	for (int i = N - 1; i >= 0; i--) {
		float t = (float(i) + jit) / float(N) * L;
		vec2 q = p + d * t;
		// (the panel's own brass rim is not something written on it: it casts nothing)
		if (q.x < 9.0 || q.y < 12.0 || q.x > area.x - 9.0 || q.y > area.y - 6.0) continue;
		// (10.12, «strange shadows» on the iPhone: there the screen's blur levels are each just the last one halved —
		// sampled at levels 2–4.5 the shadow came out in blocks. Now the screen is read nearly sharp (level ≤ 1.2) and
		// the softness is our own: each step of the march looks a little to one side of the ray, further the further
		// from the writing — a penumbra widening with distance, the steps' own scatter averaging it out)
		float lod = min(0.4 + t / ln * 1.6, 1.2);
		float side = (fract(jit * 7.31 + float(i) * 0.618034) - 0.5) * 2.0;
		vec2 qs = q + vec2(-d.y, d.x) * side * (1.5 + t * 0.16);
		// (12.12, a dark strip along each side of the panel: the look aside reached the brass rim past the check above —
		// a point aside on the rim casts nothing either)
		if (qs.x < 9.0 || qs.y < 12.0 || qs.x > area.x - 9.0 || qs.y > area.y - 6.0) continue;
		float m = yz_m(textureLod(scr, suv + (qs - p) * j, lod).rgb);
		if (held) {
			if (m > 0.3 || yz_m(textureLod(scr, suv + (qs - p) * j, 3.0).rgb) > 0.08) continue;
			held = false;
		}
		float w = 1.0 - t / ln;
		occ = max(occ, m * w * 0.6);
		acc += m * w;
		// (9.12, lighter: once this much stands in the way the shadow is full — the rest of the march cannot change it)
		if (acc * 7.0 >= float(N)) break;
	}
	return clamp(max(occ, acc * 7.0 / float(N)), 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * area;
	vec2 pc = org + p;
	// (the screen's uv for a point of this rect: how SCREEN_UV runs with UV here)
	vec2 j = vec2(dFdx(SCREEN_UV.x) / max(1e-7, abs(dFdx(UV.x))) * sign(dFdx(UV.x)),
		dFdy(SCREEN_UV.y) / max(1e-7, abs(dFdy(UV.y))) * sign(dFdy(UV.y))) / area;
	// (10.12, the iPhone: shadows stopped at a rectangle all round — the derivatives there gave a wrong step, so the march
	// read the wrong part of the screen; the code knows the step exactly)
	if (jpt.x != 0.0) j = jpt;
	float self_m = yz_m(texture(scr, SCREEN_UV).rgb);
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	// (9.12, lighter: no march where its result is not seen — on the bright writing itself, where the eyes' light does
	// not reach, where the fire's light is too faint to matter: below a step of the screen's 256)
	float shade = 0.0;
	float eye_k = clamp(yg_eyes(pc) * 1.6, 0.0, 1.0);
	if (self_m < 0.996 && eye_k > 0.002) shade = yz_shade(p, pc, e, len, jit, j, SCREEN_UV, 0.0) * eye_k;
	if (fire_k > 0.01 && self_m < 0.996) {
		float df = length(fire_at - pc);
		float fl = fire_k * exp(-df * df / (150.0 * 150.0));
		float fk = clamp(fl * 1.5, 0.0, 1.0);
		if (fk > 0.002 && fk > shade) shade = max(shade, yz_shade(p, pc, fire_at, 90.0, jit, j, SCREEN_UV, 28.0) * fk);
	}
	// (12.12, «a black rectangle made of shadows»: the words' shadows cover the panel below them, and stopped dead at the
	// rim — a crisp dark rectangle inside it; now they thin out over the last points to the panel's edge)
	float edge = smoothstep(6.0, 26.0, min(p.x, area.x - p.x)) * smoothstep(4.0, 22.0, area.y - p.y) * smoothstep(8.0, 20.0, p.y);
	COLOR = vec4(0.0, 0.0, 0.0, k * shade * (1.0 - self_m) * edge);
}
