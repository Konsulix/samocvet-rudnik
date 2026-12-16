shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
// The stone at the lapidary's wheel (Lapidary, branch `cutting`): drawn not from a mesh but as the meeting of planes —
// the rough crystal's own faces, the facets cut so far, chips — on a sphere that only holds it. Each pixel finds where
// its line of sight enters that convex body (the latest of the entering planes before the first leaving one): the
// plane it enters by is the face it shows. A new facet is a plane slid in from outside (Lapidary moves its offset):
// the stone loses its corner to it on screen. Rough faces are frosted; cut ones are polished — the studio mirrored in
// them and the light sent round inside against the same planes (gem_cut.gdshader's way, here against the live set);
// a chip is a fresh, dull break. The facet to cut next (target) shows on the stone as the part it will take away,
// ringed with a white line.

#include "res://shaders/studio.gdshaderinc"

uniform vec3 body : source_color = vec3(0.6, 0.2, 0.8);
uniform vec3 body2 : source_color = vec3(0.9, 0.7, 0.2);
uniform float zone_k = 0.0;
uniform float ior = 1.62;
uniform float fire = 0.035;
uniform float seed = 0.0;
uniform int n_planes = 0;
uniform vec4 planes[128];        // xyz the outward normal, w the offset (inside: dot(n, x) <= w)
uniform float kinds[128];        // 0 rough, 1 cut, 2 chip
uniform int n_target = 0;
uniform vec4 target[16];
uniform float pulse = 0.0;
uniform float flash = 0.0;
uniform float sparkle = 1.0;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 env(vec3 e, vec3 wv) {
	float az = atan(e.z, e.x);
	float seam = smoothstep(0.08, 0.0, abs(fract(az * 1.2732 + seed * 0.1) - 0.5) - 0.38);
	float ring = smoothstep(0.06, 0.0, abs(e.y - 0.35) - 0.05) + smoothstep(0.06, 0.0, abs(e.y + 0.25) - 0.06);
	vec3 c = vec3(0.62) * (1.0 - 0.85 * clamp(seam + ring, 0.0, 1.0)) + studio(e) * 0.9;
	c *= 1.0 - 0.9 * smoothstep(0.62, 0.95, dot(e, wv));
	vec3 g = e * 9.0;
	vec3 ci = floor(g);
	vec3 f = fract(g) - 0.5;
	float r = fract(sin(dot(ci, vec3(17.1, 31.7, 47.3)) + seed) * 43758.5);
	float lamp = step(0.7, r) * (1.0 - smoothstep(0.03, 0.11, length(f)));
	return c + vec3(lamp * 2.5 * sparkle);
}

// inside the stone from p along t: bounce wherever the face met is too slant to leave by
void trace(inout vec3 p, inout vec3 t, out vec3 on, out float way) {
	way = 0.0;
	on = vec3(0.0, 1.0, 0.0);
	for (int b = 0; b < 4; b++) {
		float best = 1e5;
		vec3 bn = vec3(0.0, 1.0, 0.0);
		for (int i = 0; i < n_planes; i++) {
			vec4 P = planes[i];
			float dn = dot(P.xyz, t);
			if (dn <= 1e-4) continue;
			float s = (P.w - dot(P.xyz, p)) / dn;
			if (s > 1e-4 && s < best) { best = s; bn = P.xyz; }
		}
		if (best > 1e4) break;
		p += t * best;
		way += best;
		on = bn;
		float c = dot(t, bn);
		if (ior * ior * (1.0 - c * c) < 1.0) return;
		t = reflect(t, bn);
	}
}

void fragment() {
	mat4 inv = inverse(MODEL_MATRIX);
	vec3 o = (inv * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 dir = normalize((inv * vec4(w_pos - CAMERA_POSITION_WORLD, 0.0)).xyz);
	float tmin = -1e9;
	float tmax = 1e9;
	int ni = -1;
	for (int i = 0; i < n_planes; i++) {
		vec4 P = planes[i];
		float dn = dot(P.xyz, dir);
		float dist = P.w - dot(P.xyz, o);
		if (abs(dn) < 1e-6) {
			if (dist < 0.0) discard;
			continue;
		}
		float t = dist / dn;
		if (dn < 0.0) {
			if (t > tmin) { tmin = t; ni = i; }
		} else {
			tmax = min(tmax, t);
		}
	}
	if (ni < 0 || tmin > tmax) discard;
	vec3 p = o + dir * tmin;
	vec4 cp = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0);
	DEPTH = cp.z / cp.w;
	vec3 n = planes[ni].xyz;
	float kind = kinds[ni];
	mat3 to_w = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz);
	vec3 wn = normalize(to_w * n);
	vec3 wd = normalize(to_w * dir);
	vec3 wv = -wd;
	float nv = clamp(dot(wn, wv), 0.0, 1.0);
	vec3 col = mix(body, body2, zone_k * smoothstep(-0.25, 0.25, p.x + p.y * 0.3));

	vec3 c;
	if (kind < 0.5) {
		// rough: a frosted crust over the colour, lit softly from above, grainy
		float lit = 0.35 + 0.65 * clamp(dot(wn, normalize(vec3(-0.3, 1.0, 0.4))), 0.0, 1.0);
		float grain = fract(sin(dot(floor(p * 70.0), vec3(12.9, 78.2, 37.7)) + seed) * 43758.5);
		float sheen = pow(clamp(dot(reflect(wd, wn), normalize(vec3(-0.3, 1.0, 0.4))), 0.0, 1.0), 6.0) * 0.25;
		c = (col * 0.6 + vec3(0.07)) * lit * (0.82 + 0.3 * grain) + sheen;
	} else {
		vec3 refl = env(reflect(wd, wn), wv);
		float fr = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
		vec3 tin = refract(dir, n, 1.0 / ior);
		if (dot(tin, tin) < 1e-4) tin = reflect(dir, n);
		vec3 pp = p;
		vec3 on;
		float way;
		trace(pp, tin, on, way);
		vec3 er = refract(tin, -on, ior - fire);
		vec3 eg = refract(tin, -on, ior);
		vec3 eb = refract(tin, -on, ior + fire);
		if (dot(eg, eg) < 1e-4) { er = tin; eg = tin; eb = tin; }
		if (dot(er, er) < 1e-4) er = eg;
		if (dot(eb, eb) < 1e-4) eb = eg;
		vec3 thru = vec3(env(normalize(to_w * er), wv).r, env(normalize(to_w * eg), wv).g, env(normalize(to_w * eb), wv).b);
		vec3 tint = pow(max(col, vec3(0.002)), vec3(0.35 + 0.45 * way));
		vec3 inside = thru * tint * 1.5 + col * 0.08;
		c = mix(inside, refl, fr);
		if (kind > 1.5) {
			// a chip: a fresh conchoidal break, dull and pale
			float rip = 0.5 + 0.5 * sin(dot(p, vec3(61.0, 37.0, 53.0)) + seed);
			c = mix(c, (col * 0.5 + vec3(0.35)) * (0.75 + 0.25 * rip), 0.65);
		}
	}
	// the facet to cut next: the part of the stone it will take, warm, ringed with a white line
	float tg = 0.0;
	float line = 0.0;
	for (int j = 0; j < n_target; j++) {
		float e = dot(target[j].xyz, p) - target[j].w;
		tg = max(tg, step(0.0, e));
		line = max(line, 1.0 - smoothstep(0.004, 0.018, abs(e)));
	}
	c = mix(c, c * 0.7 + vec3(0.22, 0.16, 0.08), tg * (0.35 + 0.25 * pulse));
	c = mix(c, vec3(1.0), line * (0.75 + 0.25 * pulse) * step(0.5, float(n_target)));
	c = mix(c, vec3(1.3), flash);
	ALBEDO = c;
}
