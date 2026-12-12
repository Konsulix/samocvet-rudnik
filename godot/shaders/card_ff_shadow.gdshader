// (9.12) The fireflies' shadows on the panel (CardFlies): what is bright on the dark slate (its words, the brass of its
// badges, its buttons) throws a short soft shadow away from each firefly near it — read off the screen, as Yaga's card
// does (card_yaga_shadow); the lights moving, the shadows swing round
shader_type canvas_item;
#include "res://shaders/card_ff.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec2 org = vec2(0.0);            // this rect's corner on the card
uniform vec2 area = vec2(300.0, 200.0);  // and its size
uniform float k = 0.75;
uniform int top = 16;   // (9.12) how many of the strongest lights cast here (the candles' card: 3 — the farther ones' shadows are faint)

uniform float by_min = 0.0;   // (12.12) what casts: bright in its every channel (the bear's den: a torchlit rock is bright
                              // but orange, its words white and gold — by the brightest channel the wall itself cast)

float ff_m(vec3 c) {
	if (by_min > 0.5) return smoothstep(0.3, 0.5, min(c.r, min(c.g, c.b)));
	return smoothstep(0.24, 0.5, max(c.r, max(c.g, c.b)));
}

uniform float held_on = 1.0;   // (the bear's den: 0 — its torches stand on a bright wall, not in a word)

// (whether a spot is in something bright, blurred — a word whole: by its brightest channel, whatever casts here)
float ff_in(vec3 c) {
	return smoothstep(0.24, 0.5, max(c.r, max(c.g, c.b)));
}

float ff_shade(vec2 p, vec2 lp, float ln, float jit, vec2 j, vec2 suv) {
	vec2 to = lp - (org + p);
	float dl = length(to);
	vec2 d = to / max(dl, 0.001);
	float L = min(ln, dl - 3.0);
	if (L <= 0.0) return 0.0;
	// (12.12, a dark rectangle round a light: a firefly sits on a word (or a button) — bright, so every way to it ended
	// inside a caster and all round was in its shadow. The march now goes from the light's end: whatever bright the
	// light itself sits in casts nothing until the way is out of it — whatever its size, on every side)
	vec2 lq = lp - org;   // (the light in this rect: over the window or the skull it sits in nothing of the panel's)
	bool held = held_on > 0.5 && lq.x > 9.0 && lq.y > 12.0 && lq.x < area.x - 9.0 && lq.y < area.y - 6.0
		&& ff_in(textureLod(scr, suv + (lq - p) * j, 3.0).rgb) > 0.08;   // (blurred: a word whole, not one letter)
	float occ = 0.0;
	float acc = 0.0;
	const int N = 20;
	for (int k2 = N - 1; k2 >= 0; k2--) {
		float t = (float(k2) + jit) / float(N) * L;
		vec2 q = p + d * t;
		if (q.x < 9.0 || q.y < 12.0 || q.x > area.x - 9.0 || q.y > area.y - 6.0) continue;
		float m = ff_m(textureLod(scr, suv + (q - p) * j, 1.5 + t / ln * 2.0).rgb);
		if (held) {
			if (m > 0.3 || ff_in(textureLod(scr, suv + (q - p) * j, 3.0).rgb) > 0.08) continue;
			held = false;
		}
		float w = 1.0 - t / ln;
		occ = max(occ, m * w * 0.6);
		acc += m * w;
		if (acc * 4.0 >= float(N)) break;
	}
	return clamp(max(occ, acc * 4.0 / float(N)), 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * area;
	vec2 pc = org + p;
	vec2 j = vec2(dFdx(SCREEN_UV.x) / max(1e-7, abs(dFdx(UV.x))) * sign(dFdx(UV.x)),
		dFdy(SCREEN_UV.y) / max(1e-7, abs(dFdy(UV.y))) * sign(dFdy(UV.y))) / area;
	float self_m = ff_m(texture(scr, SCREEN_UV).rgb);
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float shade = 0.0;
	if (self_m < 0.996) {
		// (9.12, lighter: how strongly each light falls here first — cheap — then the march, strongest light first: a
		// weaker one that cannot cast more than the shade already found is passed over; was in the lights' own order,
		// where a far faint one could be marched before the near bright one)
		float fks[16];
		for (int i = 0; i < 16; i++) {
			fks[i] = 0.0;
			if (i >= nl) continue;
			vec4 q = lights[i];
			// (only a firefly close by casts: its light falls off fast; a lit word casts no shadows of the others)
			if (q.z <= 0.0) continue;
			vec2 dd = (pc - q.xy) / (q.z * 1.6);
			fks[i] = q.w * exp(-dot(dd, dd));
		}
		for (int n = 0; n < 16; n++) {
			if (n >= nl || n >= top) break;
			int bi = -1;
			float bf = 0.02;
			for (int i = 0; i < 16; i++) {
				if (i >= nl) break;
				if (fks[i] >= bf) { bf = fks[i]; bi = i; }
			}
			if (bi < 0 || bf <= shade) break;
			fks[bi] = 0.0;
			vec4 q = lights[bi];
			shade = max(shade, ff_shade(p, q.xy, 60.0, jit, j, SCREEN_UV) * clamp(bf * 1.4, 0.0, 1.0));
			if (shade >= 1.0) break;
		}
	}
	// (12.12: the shadows thin out to the panel's edge, not stop dead there — a crisp rectangle inside its rim)
	float edge = smoothstep(6.0, 26.0, min(p.x, area.x - p.x)) * smoothstep(4.0, 22.0, area.y - p.y) * smoothstep(8.0, 20.0, p.y);
	COLOR = vec4(0.0, 0.0, 0.0, k * shade * (1.0 - self_m) * edge);
}
