shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
// A cut gem (SpecGem, branch `cutting`). Not a ray tracer: each facet reflects the studio off its face, and the light
// that enters it is sent round inside the stone — bounced off two pavilion facets of its own (chosen by the facet,
// so the inside is a kaleidoscope that turns with the gem) — and out again through the crown, once for each of red,
// green and blue at its own index (fire). The way through tints it with the stone's colour, deeper the longer.
// A facet not yet cut (`stage`, from its UV2.x) is rough: frosted, dull, the stone's colour seen through a crust;
// the one being cut glows at its edges; when it is done it flashes.

#include "res://shaders/studio.gdshaderinc"

uniform vec3 body : source_color = vec3(0.6, 0.2, 0.8);
uniform vec3 body2 : source_color = vec3(0.9, 0.7, 0.2);
uniform float zone_k = 0.0;          // two colours across the gem
uniform float ior = 1.62;
uniform float fire = 0.035;          // how far the colours split
uniform float quality = 1.0;         // a poor cut: duller, milkier, less fire
uniform float rutile_k = 0.0;        // golden needles inside
uniform float glow_k = 0.0;          // an anomaly: a faint glow from inside
uniform float seed = 0.0;
uniform float stage = 11.0;          // facets of stages below this are polished; the one at floor(stage) is being cut
uniform float flash = 0.0;           // the stage just done flashes white (0..1)
uniform float flash_stage = -1.0;
uniform float sparkle = 1.0;
uniform int debug = 0;

varying flat vec3 m_n;
varying flat float f_id;
varying flat float f_stage;
varying vec3 m_p;

void vertex() {
	m_n = NORMAL;
	f_id = UV2.y;
	f_stage = UV2.x;
	m_p = VERTEX;
}

float h1(float x) { return fract(sin(x * 127.1 + seed * 3.7) * 43758.5453); }

// What a gem sees: the studio's softboxes, the dark of the camera's own front (the head-shadow every gem photo has —
// it gives the table its contrast), and a scatter of small bright lamps (the scintillation as it turns)
vec3 env(vec3 e, vec3 wv) {
	// a jeweller's light tent: bright all round, the studio's softboxes brighter still, dark seams between its
	// panels (the contrast of black and white a brilliant's facets break into)
	float az = atan(e.z, e.x);
	float seam = smoothstep(0.08, 0.0, abs(fract(az * 1.2732 + seed * 0.1) - 0.5) - 0.38);
	float ring = smoothstep(0.06, 0.0, abs(e.y - 0.35) - 0.05) + smoothstep(0.06, 0.0, abs(e.y + 0.25) - 0.06);
	vec3 c = vec3(0.62) * (1.0 - 0.85 * clamp(seam + ring, 0.0, 1.0)) + studio(e) * 0.9;
	// the camera's own front: dark (every gem photo's head shadow)
	c *= 1.0 - 0.9 * smoothstep(0.62, 0.95, dot(e, wv));
	// small bright lamps on a sphere of cells: the scintillation as it turns
	vec3 g = e * 9.0;
	vec3 ci = floor(g);
	vec3 f = fract(g) - 0.5;
	float r = fract(sin(dot(ci, vec3(17.1, 31.7, 47.3)) + seed) * 43758.5);
	float lamp = step(0.7, r) * (1.0 - smoothstep(0.03, 0.11, length(f)));
	return c + vec3(lamp * 2.5 * sparkle);
}

// The gem's own planes (model space, the girdle's radius 1), the facets of the round brilliant SpecGem builds:
// 8 pavilion mains to the culet, 16 lower girdles (steeper, by the girdle), 8 bezels, 8 stars (flat, by the table),
// 16 upper girdles (steep), the table. The way of light inside is traced against them: it bounces wherever it meets a
// facet too slant to leave by (total internal reflection — what makes a brilliant light up), and leaves where it can.
// Each is a slanted plane through a point at radius r, height y, angle a: a slope k (height per radius) down (-) or up.
const int NP = 57;
void plane(int i, out vec3 n, out float dd) {
	if (i == 56) { n = vec3(0.0, 1.0, 0.0); dd = 0.32; return; }
	float a; float k; float r; float y; float up;
	if (i < 8) { a = float(i) * 0.7854; k = 0.86; r = 0.0; y = -0.86; up = -1.0; }
	else if (i < 24) { a = (float(i - 8) + 0.5) * 0.3927; k = 1.11; r = 1.0; y = 0.0; up = -1.0; }
	else if (i < 32) { a = float(i - 24) * 0.7854; k = 0.727; r = 1.0; y = 0.0; up = 1.0; }
	else if (i < 40) { a = (float(i - 32) + 0.5) * 0.7854; k = 0.42; r = 0.56; y = 0.32; up = 1.0; }
	else { a = (float(i - 40) + 0.5) * 0.3927; k = 1.1; r = 1.0; y = 0.0; up = 1.0; }
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	n = normalize(vec3(k * dir.x, up, k * dir.z));
	dd = dot(n, dir * r + vec3(0.0, y, 0.0));
}

// from p along t (inside), to where the light leaves: its last inside direction, the facet it leaves by, the way
void trace(inout vec3 p, inout vec3 t, out vec3 on, out float way) {
	way = 0.0;
	on = vec3(0.0, 1.0, 0.0);
	for (int b = 0; b < 5; b++) {
		float best = 1e5;
		vec3 bn = vec3(0.0, 1.0, 0.0);
		for (int i = 0; i < NP; i++) {
			vec3 n; float pd;
			plane(i, n, pd);
			float dn = dot(n, t);
			if (dn <= 1e-4) continue;
			float s = (pd - dot(n, p)) / dn;
			if (s > 1e-4 && s < best) { best = s; bn = n; }
		}
		if (best > 1e4) break;
		p += t * best;
		way += best;
		on = bn;
		float c = dot(t, bn);
		// leaves if it can (sin of the way out below 1), else bounces
		if (ior * ior * (1.0 - c * c) < 1.0) return;
		t = reflect(t, bn);
	}
}

void fragment() {
	mat3 to_w = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz);
	vec3 wn = normalize(to_w * m_n);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 d = -wv;
	float nv = clamp(dot(wn, wv), 0.0, 1.0);
	// the stone's colour where we look (two zones across a zoned gem)
	vec3 col = mix(body, body2, zone_k * smoothstep(-0.25, 0.25, m_p.x + m_p.y * 0.3));
	float q = clamp(quality, 0.0, 1.0);

	// polished: the studio in the facet, and the light through it
	vec3 refl = env(reflect(d, wn), wv);
	float fr = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
	float fk = fire * (0.4 + 0.6 * q);
	// into the stone (model space)
	mat3 to_m = transpose(to_w);
	vec3 dm = normalize(to_m * d);
	vec3 mn = normalize(m_n);
	vec3 tin = refract(dm, mn, 1.0 / ior);
	if (dot(tin, tin) < 1e-4) tin = reflect(dm, mn);
	vec3 pp = m_p;
	vec3 on;
	float way;
	trace(pp, tin, on, way);
	vec3 thru;
	vec3 er = refract(tin, -on, ior - fk);
	vec3 eg = refract(tin, -on, ior);
	vec3 eb = refract(tin, -on, ior + fk);
	if (dot(eg, eg) < 1e-4) { er = tin; eg = tin; eb = tin; }
	if (dot(er, er) < 1e-4) er = eg;
	if (dot(eb, eb) < 1e-4) eb = eg;
	thru.r = env(normalize(to_w * er), wv).r;
	thru.g = env(normalize(to_w * eg), wv).g;
	thru.b = env(normalize(to_w * eb), wv).b;
	// the colour of the stone: light deepens with the way through (a pale stone stays bright, a deep one burns dark)
	vec3 tint = pow(max(col, vec3(0.002)), vec3(0.35 + 0.45 * way));
	vec3 inside = thru * tint * (1.25 + 0.4 * sparkle) + col * (0.08 + 0.1 * (1.0 - q));
	// a poor cut: milkier, flatter
	inside = mix(inside, vec3(dot(inside, vec3(0.33))) * 0.6 + col * 0.2, (1.0 - q) * 0.35);
	// golden needles: thin lines a little under the surface, at two depths
	if (rutile_k > 0.0) {
		float rr = 0.0;
		for (int i = 0; i < 2; i++) {
			vec3 pp = m_p * (3.0 + float(i) * 2.3) + vec3(seed, float(i) * 1.7, 0.0);
			vec2 dir = normalize(vec2(cos(seed + float(i) * 1.1), sin(seed + float(i) * 1.1)));
			float ln = abs(fract(dot(pp.xz, vec2(-dir.y, dir.x)) * 1.6) - 0.5);
			float seg = step(0.55, fract(sin(floor(dot(pp.xz, vec2(-dir.y, dir.x)) * 1.6) * 91.7 + seed) * 4375.5));
			rr += (1.0 - smoothstep(0.0, 0.035, ln)) * seg;
		}
		inside = mix(inside, vec3(1.0, 0.72, 0.28) * (0.5 + 0.8 * thru.g), clamp(rr * rutile_k, 0.0, 0.85));
	}
	inside += col * glow_k;
	vec3 polished = mix(inside, refl, fr);

	// rough: a frosted crust over the colour, lit softly from above
	float lit = 0.35 + 0.65 * clamp(dot(wn, normalize(vec3(-0.3, 1.0, 0.4))), 0.0, 1.0);
	float grain = fract(sin(dot(floor(m_p * 90.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	vec3 rough = (col * 0.55 + vec3(0.06)) * lit * (0.85 + 0.3 * grain);

	float cur = floor(stage);
	vec3 c;
	if (f_stage < cur) c = polished;
	else c = rough;
	// the facet under the wheel: its rim glows
	if (abs(f_stage - cur) < 0.5 && stage < 10.999) {
		float pulse = 0.5 + 0.5 * sin(TIME * 7.0);
		c += vec3(1.0, 0.85, 0.55) * (0.12 + 0.18 * pulse);
	}
	if (abs(f_stage - flash_stage) < 0.5) c = mix(c, vec3(1.4), flash * 0.6);
	if (debug == 1) c = on * 0.5 + 0.5;
	if (debug == 2) c = vec3(way * 0.4);
	if (debug == 3) c = normalize(to_w * eg) * 0.5 + 0.5;
	ALBEDO = c;
}
