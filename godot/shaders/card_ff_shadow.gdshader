// (9.12) The fireflies' shadows on the panel (CardFlies): what is bright on the dark slate (its words, the brass of its
// badges, its buttons) throws a short soft shadow away from each firefly near it — read off the screen, as Yaga's card
// does (card_yaga_shadow); the lights moving, the shadows swing round
shader_type canvas_item;
#include "res://shaders/card_ff.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform vec2 org = vec2(0.0);            // this rect's corner on the card
uniform vec2 area = vec2(300.0, 200.0);  // and its size
uniform float k = 0.75;

float ff_m(vec3 c) {
	return smoothstep(0.24, 0.5, max(c.r, max(c.g, c.b)));
}

float ff_shade(vec2 p, vec2 lp, float ln, float jit, vec2 j, vec2 suv) {
	vec2 to = lp - (org + p);
	float dl = length(to);
	vec2 d = to / max(dl, 0.001);
	float L = min(ln, dl - 3.0);
	if (L <= 0.0) return 0.0;
	float occ = 0.0;
	float acc = 0.0;
	const int N = 20;
	for (int i = 0; i < N; i++) {
		float t = (float(i) + jit) / float(N) * L;
		vec2 q = p + d * t;
		if (q.x < 9.0 || q.y < 12.0 || q.x > area.x - 9.0 || q.y > area.y - 6.0) break;
		float m = ff_m(textureLod(scr, suv + (q - p) * j, 1.5 + t / ln * 2.0).rgb);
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
		for (int i = 0; i < 16; i++) {
			if (i >= nl) break;
			vec4 q = lights[i];
			// (only a firefly close by casts: its light falls off fast)
			if (q.z <= 0.0) continue;   // (a lit word casts no shadows of the others)
			vec2 dd = (pc - q.xy) / (q.z * 1.6);
			float fk = q.w * exp(-dot(dd, dd));
			if (fk < 0.02 || fk <= shade) continue;
			shade = max(shade, ff_shade(p, q.xy, 60.0, jit, j, SCREEN_UV) * clamp(fk * 1.4, 0.0, 1.0));
		}
	}
	COLOR = vec4(0.0, 0.0, 0.0, k * shade * (1.0 - self_m));
}
