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

float yz_m(vec3 c) {
	return smoothstep(0.26, 0.5, max(c.r, max(c.g, c.b)));
}

void fragment() {
	vec2 p = UV * area;
	vec2 pc = org + p;
	// (the screen's uv for a point of this rect: how SCREEN_UV runs with UV here)
	vec2 j = vec2(dFdx(SCREEN_UV.x) / max(1e-7, abs(dFdx(UV.x))) * sign(dFdx(UV.x)),
		dFdy(SCREEN_UV.y) / max(1e-7, abs(dFdy(UV.y))) * sign(dFdy(UV.y))) / area;
	float self_m = yz_m(texture(scr, SCREEN_UV).rgb);
	vec2 to = e - pc;
	float dl = length(to);
	vec2 d = to / max(dl, 0.001);
	float L = min(len, dl);
	float occ = 0.0;
	float acc = 0.0;
	// (a step of its own at each pixel, and what is behind gathered softly rather than the darkest of it: stepped
	// along at a few points apart, a shadow was a string of beads)
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	const int N = 48;
	for (int i = 0; i < N; i++) {
		float t = (float(i) + jit) / float(N) * L;
		vec2 q = p + d * t;
		// (the panel's own brass rim is not something written on it: it casts nothing)
		if (q.x < 9.0 || q.y < 12.0 || q.x > area.x - 9.0 || q.y > area.y - 6.0) break;
		float lod = 2.0 + t / len * 2.5;
		float m = yz_m(textureLod(scr, SCREEN_UV + (q - p) * j, lod).rgb);
		float w = 1.0 - t / len;
		occ = max(occ, m * w * 0.6);
		acc += m * w;
	}
	occ = clamp(max(occ, acc * 7.0 / float(N)), 0.0, 1.0);
	float lit = clamp(yg_eyes(pc) * 1.6, 0.0, 1.0);
	COLOR = vec4(0.0, 0.0, 0.0, k * occ * (1.0 - self_m) * lit);
}
