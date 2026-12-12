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
	// the locks: tapering flames of fur lying inward, each its own length, overlapping in two rows; curling, swaying,
	// standing out on the roar, settling heavy as it lies
	float sway = sin(t * 0.9 + a * 3.0 + seed) * 0.5 + sin(t * 1.7 + a * 7.0) * 0.25;
	float shake = bristle * sin(t * 38.0 + a * 11.0) * 0.5;
	float droop = settle * 0.3 * sign(rel.x) * smoothstep(-0.2, 0.6, -rel.y);
	float sides = 0.8 + 0.3 * smoothstep(0.2, 0.95, abs(rel.x)) - 0.2 * smoothstep(0.3, 1.0, rel.y);
	float base = mn * 0.17 * sides * (1.0 + 0.4 * bristle + 0.03 * breathe) * (1.0 - 0.2 * settle) * (1.0 - 0.55 * part);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	// the under-fur at the roots: thick everywhere, so no lock shows the dark through
	float under = 1.0 - smoothstep(base * 0.4, base * 0.62 + 6.0 * fbm(vec3(cos(a) * 14.0, sin(a) * 14.0, seed + 5.0)), d);
	if (under > 0.0) {
		float uf = fbm(vec3(cos(a) * 90.0, sin(a) * 90.0, d * 0.02 + seed));
		vec3 uc = mix(vec3(0.14, 0.06, 0.02), vec3(0.5, 0.28, 0.1), smoothstep(0.0, base * 0.6, d)) * (0.8 + 0.35 * uf);
		uc *= 0.8 + 0.35 * clamp(dot(-rel, normalize(light)), -1.0, 1.0);
		col = uc;
		alpha = under;
	}
	for (int row = 0; row < 3; row++) {
		float fr = float(row);
		float n = 22.0 + fr * 7.0;                      // locks round the window
		float dz = d / base;                             // 0 at the brass .. 1 at a lock's mean length
		float x0 = a / 6.2831853 * n + fr * 0.37 + seed;
		float id0 = floor(x0);
		float ph0 = fract(sin(id0 * 3.71 + fr) * 9631.7) * 6.28;
		// each lock an S: curling one way then the other toward its tip
		float bend = (sin(dz * 2.6 + ph0) * 0.55 * dz + sway * 0.45 * dz * dz + shake * dz + droop * dz)
			+ dot(push, vec2(-sin(a), cos(a))) * 0.04;
		float x = x0 + bend;
		float id = floor(x);
		float f = fract(x) - 0.5;                        // across the lock: -0.5 .. 0.5
		float h1 = fract(sin(id * 12.9898 + fr * 7.0 + seed) * 43758.5453);
		float h2 = fract(sin(id * 78.233 + fr * 3.0 + seed) * 12543.231);
		float ll = base * (0.8 + 0.55 * h1) * (1.0 - 0.17 * fr);
		float u = d / ll;                                // along the lock
		// a lock's width tapers to its point; the edge feathered with strands
		float strand = fbm(vec3(f * 9.0 + id, u * 2.5, seed + fr)) ;
		float hw = 0.78 * (1.0 - pow(clamp(u, 0.0, 1.0), 1.7)) + 0.1 * (strand - 0.5);
		float in_lock = 1.0 - smoothstep(hw - 0.16, hw + 0.04, abs(f));
		in_lock *= 1.0 - smoothstep(0.92, 1.02, u + 0.1 * (strand - 0.5));
		if (in_lock <= 0.0) continue;
		// hairs: fine lines running down the lock, wavering; toward the tip they part into wisps
		float hl = f / max(hw, 0.08) * 13.0 + (fbm(vec3(f * 4.0 + id, u * 1.5, fr)) - 0.5) * 0.6 + id * 1.3;
		float hair = fbm(vec3(hl * 0.9, u * 1.2, fr + 1.0));
		hair = mix(hair, fbm(vec3(f * 50.0 + id * 4.0, u * 2.0, fr + 3.0)), 0.5);
		in_lock *= 1.0 - smoothstep(0.6, 1.0, u) * smoothstep(0.35, 0.7, 1.0 - hair) * 0.85;
		// colour along it: dark root, tawny, gold tips; round across it (lit down the middle, dark at its edges)
		vec3 c = mix(vec3(0.16, 0.07, 0.025), vec3(0.62, 0.36, 0.13), smoothstep(0.0, 0.4, u));
		c = mix(c, vec3(0.98, 0.76, 0.4), smoothstep(0.45, 0.95, u) * (0.65 + 0.35 * h2));
		float round_ = 1.0 - pow(abs(f) / max(hw, 0.05), 2.0);
		c *= (0.45 + 0.7 * clamp(round_, 0.0, 1.0)) * (0.75 + 0.5 * strand) * (0.85 + 0.3 * h2) * (0.82 + 0.3 * hair);
		// strands' sheen, golden on the roar
		float fine = fbm(vec3(f * 40.0 + id * 3.0, u * 6.0, seed + 2.0));
		c += vec3(1.0, 0.78, 0.4) * pow(fine, 3.0) * smoothstep(0.3, 1.0, u) * (0.35 + 0.7 * bristle);
		// the lit side of the window (above-left) brighter
		c *= 0.8 + 0.35 * clamp(dot(-rel, normalize(light)), -1.0, 1.0);
		c *= 1.0 - 0.3 * settle;
		col = mix(col, c, in_lock * (1.0 - alpha * 0.0));
		alpha = max(alpha, in_lock);
	}
	// a soft shadow of the mane falls in on the stone a little past its tips
	float sh = (1.0 - smoothstep(base * 0.9, base * 1.35, d)) * 0.45;
	if (alpha <= 0.0 && sh <= 0.0) discard;
	COLOR = vec4(col, max(alpha, sh * (1.0 - alpha)));
}
