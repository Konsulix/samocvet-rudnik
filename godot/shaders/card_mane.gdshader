shader_type canvas_item;
// (12.12) The lion's card (CardRoar): its mane. The stone's window grows one from under the brass all round — thick
// tawny fur, dark at the roots, gold to the tips, lying inward in locks of different lengths, the strands fine and
// curling, stirring as it breathes. The skull in the middle is its face. Its roar: the mane bristles — longer, the
// locks standing out, shaking. A finger through it: it parts round the finger and springs back. Lying down: it settles,
// shorter and heavier, drooping. Everything in the window's points (size).
#include "res://shaders/opal.gdshaderinc"

uniform vec2 size = vec2(340.0, 300.0);
uniform float corner = 15.0;
uniform float bristle = 0.0;      // the roar: 0..1
uniform float settle = 0.0;       // lying down: 0..1
uniform float breathe = 0.0;      // its breath, -1..1
uniform float seed = 0.0;
uniform vec4 combs[8];            // fingers through it: xy where (points), z how fresh (1 → 0), w unused
uniform int comb_n = 0;
uniform vec2 light = vec2(-0.6, -0.8);
uniform sampler2D fur : source_color, filter_linear_mipmap, repeat_enable;
const float HAIR = 2.3387;
vec2 rot2(vec2 v, float an) { float cs = cos(an), sn = sin(an); return vec2(cs * v.x - sn * v.y, sn * v.x + cs * v.y); }

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	float t = TIME;
	// how deep in from the window's edge
	float d = -sd_box(p - c, c, corner);
	if (d < 0.0) discard;
	float mn = min(size.x, size.y);
	// round the window: an angle (no seam: noise on its circle)
	vec2 rel = (p - c) / c;
	float a = atan(rel.y, rel.x);
	// fingers: the fur pushed apart round them
	float part = 0.0;
	vec2 push = vec2(0.0);
	for (int i = 0; i < 8; i++) {
		if (i >= comb_n) break;
		vec2 dv = p - combs[i].xy;
		float k = exp(-dot(dv, dv) / (26.0 * 26.0)) * combs[i].z;
		part = max(part, k);
		push += normalize(dv + vec2(1e-3)) * k;
	}
	// (the same fur as the pelt: TextureCan's scan) hairs running inward from the brass, in locks of different
	// lengths, each lock curling; dark at the roots, tawny, gold at the tips; it breathes, bristles on the roar,
	// settles as it lies down
	float sway = sin(t * 0.9 + a * 3.0 + seed) * 0.5 + sin(t * 1.7 + a * 7.0) * 0.25;
	float shake = bristle * sin(t * 38.0 + a * 11.0) * 0.35;
	float droop = settle * 0.35 * sign(rel.x) * smoothstep(-0.2, 0.6, -rel.y);
	float sides = 0.8 + 0.3 * smoothstep(0.2, 0.95, abs(rel.x)) - 0.2 * smoothstep(0.3, 1.0, rel.y);
	float lk = fbm(vec3(cos(a) * 4.0, sin(a) * 4.0, seed));
	float lk2 = fbm(vec3(cos(a) * 13.0, sin(a) * 13.0, seed + 4.0));
	float len = mn * (0.1 + 0.13 * lk + 0.07 * lk2) * sides * (1.0 + 0.45 * bristle + 0.03 * breathe) * (1.0 - 0.22 * settle);
	float u = d / max(len, 1.0);
	// the hairs' way: inward (toward the middle), curling as they go, swaying
	vec2 inward = normalize(c - p + vec2(1e-3));
	float ang = atan(inward.y, inward.x) + ((lk - 0.5) * 2.4 + sway * 0.5 + shake + droop) * u * 0.6;
	vec2 q = rot2(p, HAIR - ang) / 120.0;
	float hair = dot(texture(fur, q).rgb, vec3(0.3, 0.5, 0.2));
	float hair2 = dot(texture(fur, q * 1.7 + 0.37).rgb, vec3(0.3, 0.5, 0.2));
	// ragged tips: past the lock's length only the brighter hairs reach on
	float reach = 1.0 + 0.55 * smoothstep(0.12, 0.45, max(hair, hair2 * 0.9)) - 0.25 * (1.0 - lk2);
	float on = 1.0 - smoothstep(reach - 0.12, reach, u);
	if (on <= 0.0) {
		// its shadow on the stone, a little past the tips
		float sh = (1.0 - smoothstep(1.0, 1.5, u)) * 0.4;
		if (sh <= 0.0) discard;
		COLOR = vec4(0.0, 0.0, 0.0, sh);
	} else {
		float h = smoothstep(0.03, 0.42, hair);
		vec3 col = mix(vec3(0.12, 0.05, 0.02), vec3(0.62, 0.38, 0.16), h * smoothstep(0.0, 0.35, u));
		col = mix(col, vec3(0.95, 0.72, 0.4) * (0.75 + 0.45 * h), smoothstep(0.3, 0.95, u) * 0.85);
		col *= 0.8 + 0.35 * clamp(dot(-rel, normalize(light)), -1.0, 1.0);
		col += vec3(1.0, 0.75, 0.35) * smoothstep(0.35, 0.8, hair) * smoothstep(0.4, 1.0, u) * (0.15 + 0.55 * bristle);
		col *= 1.0 - 0.3 * settle;
		// the tips thin to single hairs
		float a_ = on * mix(1.0, smoothstep(0.08, 0.35, hair), smoothstep(0.65, 1.0, u));
		COLOR = vec4(col, a_);
	}
}
