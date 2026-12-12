// (12.12) The cave bear's den (CardDen): the info panel's slate made a cave wall by torchlight — over the slate, under
// the words. A scan of rock (its relief lit by each torch, per pixel, flickering; a damp sheen where the light glances
// off), the dark of the cave away from the fire; the paintings soaked into the rock in ochre and charcoal, patchy as
// old pigment is; the bear's claw gouges cut into it (a lit wall and a shadowed one, fresh pale stone in them, and
// flowstone crusting them over white); the hands sprayed round in ochre, and the bear's paw prints beside them
shader_type canvas_item;

uniform vec2 area = vec2(330.0, 200.0);        // the panel's size (pt)
uniform sampler2D rock_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D paint : source_color, filter_linear;    // the paintings, the panel's size: rgb pigment, a its amount
uniform vec4 torch[2];          // xy: on the panel, z: reach (pt), w: how lit now (flicker)
uniform vec4 gouge[12];         // a.xy, b.xy (panel pt)
uniform vec4 gouge2[12];        // x: width, y: age (s), z: drawn (0..1), w: unused
uniform int ng = 0;
uniform vec4 hand[10];          // xy: centre, z: angle, w: size (pt)
uniform vec4 hand2[10];         // x: age, y: kind (0 a hand stencil, 1 the bear's paw print), z: seed, w: grown (0..1)
uniform int nh = 0;
uniform float now = 0.0;
uniform float alive = 0.0;      // the paintings stirring (a finger held on the wall)
// (12.12) the bear's shadow on the wall: thrown by each torch, a silhouette rising from below, rearing, swiping
uniform sampler2D sil : filter_linear_mipmap, repeat_disable;   // its silhouette (alpha), upright
uniform vec4 sil_box = vec4(0.0);   // x: its middle, y: its feet, z: its height (pt), w: how dark (0 — none)
uniform float sil_lean = 0.0;       // leaning over (+ toward +x), by height
uniform float sil_asp = 0.68;       // the silhouette's width to its height

// how much of the bear's shadow at q, as a torch at `lp` throws it: farther from the torch, bigger and softer
float sil_at(vec2 q, vec2 lp, float flick) {
	if (sil_box.w <= 0.001) return 0.0;
	// (from the torch the shadow spreads: the point is read back toward the light, the flame's trembling with it)
	vec2 qq = lp + (q - lp) * (0.965 + 0.02 * (1.0 - flick));
	float v = (sil_box.y - qq.y) / sil_box.z;
	float u = (qq.x - sil_box.x) / (sil_box.z * sil_asp) + 0.5 - sil_lean * v;
	if (u < 0.0 || u > 1.0 || v < 0.0 || v > 1.0) return 0.0;
	float blur = 0.8 + 1.8 * clamp(length(q - lp) / 260.0, 0.0, 1.0);
	return textureLod(sil, vec2(u, 1.0 - v), blur).a;
}

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.7) * 0.28 + vn(p * 4.3 + 7.1) * 0.17; }

float seg(vec2 p, vec2 a, vec2 b, out float t) {
	vec2 ab = b - a;
	t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
	return length(p - a - ab * t);
}

// a hand laid on the wall (unit: a palm 1 across, fingers up -y): its distance
float hand_sd(vec2 q, float sd) {
	float d = (length(q / vec2(0.55, 0.62)) - 1.0) * 0.55;
	vec2 tips[5] = vec2[](vec2(-0.66, -0.25), vec2(-0.32, -1.55), vec2(0.0, -1.72), vec2(0.31, -1.6), vec2(0.57, -1.28));
	vec2 roots[5] = vec2[](vec2(-0.42, 0.12), vec2(-0.28, -0.45), vec2(0.0, -0.5), vec2(0.26, -0.48), vec2(0.45, -0.38));
	for (int i = 0; i < 5; i++) {
		float t;
		vec2 tip = tips[i] + vec2(sin(sd * 7.0 + float(i)) * 0.06, cos(sd * 5.0 + float(i)) * 0.05);
		d = min(d, seg(q, roots[i], tip, t) - 0.13 + t * 0.02);
	}
	return d;
}

// a bear's paw (unit as the hand): the pad, five toes, five claws
float paw_ink(vec2 q) {
	float pad = length((q - vec2(0.0, 0.25)) / vec2(0.75, 0.48)) - 1.0;
	float ink = 1.0 - smoothstep(-0.05, 0.05, pad);
	for (int i = 0; i < 5; i++) {
		float x = (float(i) - 2.0) * 0.36;
		vec2 c = vec2(x, -0.55 + abs(x) * 0.3);
		ink = max(ink, 1.0 - smoothstep(0.12, 0.17, length(q - c)));
		float t;
		float cl = seg(q, c + vec2(x * 0.1, -0.15), c + vec2(x * 0.25, -0.55), t);
		ink = max(ink, (1.0 - smoothstep(0.03, 0.06, cl)) * 0.9);
	}
	return ink;
}

void fragment() {
	vec2 p = UV * area;
	vec2 ruv = p / 150.0;
	vec3 base = texture(rock_d, ruv).rgb;
	vec3 nt = texture(rock_n, ruv).rgb * 2.0 - 1.0;
	// the cave's rock: a warm limestone grey, darker in its hollows
	float lum = dot(base, vec3(0.3, 0.55, 0.15));
	vec3 rock = mix(vec3(0.33, 0.27, 0.21), vec3(0.62, 0.52, 0.4), smoothstep(0.15, 0.7, lum));
	vec3 n = normalize(vec3(nt.xy * 1.1, 1.0));
	float wet = smoothstep(0.55, 0.8, fbm(p / 60.0 + 4.0));

	// the paintings: pigment soaked into the rock, patchy where it flaked
	vec4 pg = texture(paint, UV);
	float patchy = smoothstep(0.25, 0.75, fbm(p / 9.0) * 0.7 + lum * 0.6);
	float pa = pg.a * mix(0.6, 1.0, patchy) * (1.0 + 0.3 * alive);
	// (12.12: soaking up out of the stone and fading back in patches — a faint painting shows only where the rock takes
	// the pigment best, the wash going before the lines)
	float nz = 0.3 * vn(p / 5.0 + 11.0) + 0.1 * vn(p / 1.7);
	pa *= smoothstep(nz - 0.06, nz + 0.06, pg.a);
	// (soaked in: the pigment stains the rock — it darkens and colours it, its grain still through; mixed over it, the
	// red was lost in the torches' own orange)
	rock *= mix(vec3(1.0), pg.rgb * 1.25, clamp(pa, 0.0, 0.92));

	// the hands sprayed round in ochre; the bear's paws printed in charcoal and ochre
	for (int i = 0; i < 10; i++) {
		if (i >= nh) break;
		vec4 h = hand[i];
		vec4 h2 = hand2[i];
		vec2 q = p - h.xy;
		if (dot(q, q) > h.w * h.w * 9.0) continue;
		float ca = cos(-h.z), sa = sin(-h.z);
		q = vec2(q.x * ca - q.y * sa, q.x * sa + q.y * ca) / h.w;
		float fade = (1.0 - smoothstep(55.0, 70.0, h2.x));
		if (h2.y < 0.5) {
			float d = hand_sd(q, h2.z);
			// the spray: thick at the hand's edge, a soft cloud thinning out, speckled as blown pigment is
			float cloud = (1.0 - smoothstep(0.0, 0.85 * h2.w, d)) * smoothstep(-0.02, 0.03, d);
			float speck = smoothstep(0.35, 0.75, h21(floor(p * 1.6) + h2.z * 13.0) * 0.6 + fbm(p / 3.0) * 0.6);
			float a = cloud * mix(0.55, 1.0, speck) * 0.85 * fade;
			rock *= mix(vec3(1.0), vec3(0.85, 0.22, 0.1), a);
		} else {
			float ink = paw_ink(q) * h2.w * fade * mix(0.6, 1.0, patchy);
			rock *= mix(vec3(1.0), vec3(0.2, 0.12, 0.09), ink * 0.85);
		}
	}

	// (12.12) the claw marks: thin arcs, a fan of four or five, as bears scratched the walls of Chauvet — pale fresh
	// stone in each, a shadow along one lip and a lit edge along the other; they dull and sink back into the rock in
	// a few seconds
	float crust_all = 0.0;
	for (int i = 0; i < 12; i++) {
		if (i >= ng) break;
		vec4 g = gouge[i];
		vec4 g2 = gouge2[i];
		if (g2.z <= 0.0) continue;
		vec2 a = g.xy;
		vec2 bf = g.zw;
		vec2 dir0 = normalize(bf - a);
		vec2 acr0 = vec2(-dir0.y, dir0.x);
		vec2 m = (a + bf) * 0.5 + acr0 * g2.w;
		// (an arc, as two straight runs through its bowed middle; drawn from the start as the claw drags)
		float t1;
		float t2;
		float d1 = seg(p, a, m, t1);
		float d2 = seg(p, m, bf, t2);
		float t = d1 < d2 ? t1 * 0.5 : 0.5 + t2 * 0.5;
		float d = min(d1, d2);
		if (t > g2.z) continue;
		vec2 dir = d1 < d2 ? normalize(m - a) : normalize(bf - m);
		vec2 across = vec2(-dir.y, dir.x);
		float w = g2.x * pow(max(sin(clamp(t, 0.0, 1.0) * 3.14159), 0.0), 0.55) * (0.8 + 0.4 * vn(vec2(t * 9.0, float(i) * 3.1)));
		if (d > w + 3.5) continue;
		vec2 foot = d1 < d2 ? mix(a, m, t1) : mix(m, bf, t2);
		float x = dot(p - foot, across) / max(w, 0.05);
		float age = g2.y;
		float life = 1.0 - smoothstep(5.0, 9.0, age);
		float in_g = 1.0 - smoothstep(0.7, 1.05, abs(x) + (vn(p * 1.3 + float(i)) - 0.5) * 0.3);
		// one lip in shadow, the other catching light (the torches are above: the side facing up)
		float up = across.y < 0.0 ? 1.0 : -1.0;
		float lip_sh = smoothstep(1.0, 1.25, x * up) * (1.0 - smoothstep(1.25, 2.6, x * up));
		float lip_lt = smoothstep(1.0, 1.25, -x * up) * (1.0 - smoothstep(1.25, 2.0, -x * up));
		vec3 gn = normalize(vec3(across * (-x * 1.8), 1.0));
		n = normalize(mix(n, gn, in_g * life * 0.8));
		rock = mix(rock, vec3(0.8, 0.74, 0.63) * (0.9 + 0.2 * vn(p * 2.0)), in_g * life * 0.8);   // fresh pale stone
		rock *= 1.0 - lip_sh * life * 0.55;                                                     // shadow along a lip
		rock = mix(rock, rock * 1.35 + 0.04, lip_lt * life * 0.5);                              // the other lip lit
		// (a little powder, just struck)
		float dust = (1.0 - smoothstep(0.0, 2.5, age)) * exp(-pow(max(d - w, 0.0) / 4.0, 2.0)) * (1.0 - in_g);
		rock = mix(rock, vec3(0.8, 0.75, 0.66), dust * 0.4);
	}

	// the torches' light, per pixel: each its own flicker; the relief lit by it, a damp glint where it glances
	vec3 lit = vec3(0.0);
	float spec = 0.0;
	for (int i = 0; i < 2; i++) {
		vec4 tq = torch[i];
		vec3 L = vec3(tq.xy - p, 38.0);
		float dist = length(L.xy);
		L = normalize(L);
		float fall = tq.w * exp(-pow(dist / tq.z, 2.0) * 1.1);
		fall *= 1.0 - sil_box.w * sil_at(p, tq.xy, tq.w);
		float lam = max(dot(n, L), 0.0);
		lit += vec3(1.0, 0.74, 0.48) * fall * (0.25 + 0.95 * lam);
		vec3 hv = normalize(L + vec3(0.0, 0.0, 1.0));
		spec += pow(max(dot(n, hv), 0.0), 40.0) * fall * (wet * 0.8 + crust_all * 0.5);
	}
	vec3 col = rock * (vec3(0.1, 0.085, 0.08) + lit) + vec3(1.0, 0.8, 0.55) * spec * 0.5;
	// (in its shadow the cave's own dim light goes too — the shadow reads as a shape, not a dimming)
	col *= 1.0 - 0.55 * sil_box.w * sil_at(p, 0.5 * (torch[0].xy + torch[1].xy), 1.0);
	// the cave's dark: what the fire does not reach sinks almost to black
	COLOR = vec4(col, 0.94);
}
