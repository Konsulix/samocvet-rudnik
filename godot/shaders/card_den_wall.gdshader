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

	// the gouges: a groove — its wall toward one torch lit, the other in shadow; fresh pale stone in its floor, the
	// flowstone crusting it over white as it ages
	float crust_all = 0.0;
	for (int i = 0; i < 12; i++) {
		if (i >= ng) break;
		vec4 g = gouge[i];
		vec4 g2 = gouge2[i];
		if (g2.z <= 0.0) continue;
		vec2 a = g.xy;
		vec2 b = mix(g.xy, g.zw, g2.z);
		float t;
		float d = seg(p, a, b, t);
		float tt = clamp(t, 0.0, 1.0);
		float L = length(g.zw - g.xy);
		float sd = float(i) * 7.31;
		// (12.12, richer: «the claw marks are very poor») the claw bites in hard at the start, a deep puncture, runs
		// ragged — its width wandering, now and then skipping where it jumped on the rock — and tails off thin
		float bite = 1.0 + 0.7 * (1.0 - smoothstep(0.0, 0.14, tt));
		float wob = 0.72 + 0.5 * vn(vec2(tt * L / 9.0, sd)) ;
		float skip = smoothstep(0.18, 0.32, vn(vec2(tt * L / 14.0 + 3.1, sd + 5.0)) + 0.12 * (1.0 - tt));
		float w = g2.x * bite * wob * mix(0.2, 1.0, sin(tt * 3.14159 * 0.92 + 0.12)) * skip;
		if (d > g2.x * 4.5) continue;
		vec2 dir = normalize(b - a);
		vec2 across = vec2(-dir.y, dir.x);
		float side = dot(p - (a + (b - a) * t), across);
		// (the edge torn: the rock broke away unevenly)
		float tear = (vn(p * 0.9 + sd) - 0.5) * 0.55 + (vn(p * 2.3 + sd * 2.0) - 0.5) * 0.25;
		float x = side / max(w, 0.01);
		float ax = abs(x) + tear;
		float in_g = (1.0 - smoothstep(0.8, 1.02, ax)) * step(0.02, w);
		float age = g2.y;
		float crust = smoothstep(6.0, 18.0, age);
		float fade = 1.0 - smoothstep(20.0, 26.0, age);
		float fresh = fade * (1.0 - crust);
		// chips spalled off along its lips: flakes of the face gone, paler, shallower
		float lipz = smoothstep(0.95, 1.2, ax) * (1.0 - smoothstep(1.6, 2.6, ax));
		float flake = lipz * step(0.55, vn(p * 0.55 + sd * 3.0) + 0.25 * (1.0 - tt));
		// dust: a pale powder round the fresh scratch, settling in a few seconds
		float dust = (1.0 - smoothstep(0.0, 4.5, age)) * exp(-pow(max(d - w, 0.0) / (5.0 + 6.0 * age), 2.0)) * (1.0 - in_g)
			* (0.6 + 0.4 * vn(p * 0.7 + sd));
		// its walls tilt the surface: a V cut, its floor scored along by the claw's own ridges
		float stri = sin(x * 9.0 + vn(vec2(tt * L / 6.0, sd)) * 3.0) * 0.18;
		vec3 gn = normalize(vec3(across * (-x * 2.2 + stri), 1.0));
		n = normalize(mix(n, gn, in_g * fade * (1.0 - crust * 0.7)));
		n = normalize(mix(n, normalize(vec3(across * sign(x) * 0.8, 1.0)), flake * fresh * 0.6));
		float deep = in_g * (1.0 - abs(x)) * (0.55 + 0.45 * bite - 0.4);
		rock = mix(rock, vec3(0.74, 0.68, 0.58) * (0.85 + 0.3 * vn(p * 1.7 + sd)), in_g * fresh * 0.7);    // fresh-scraped stone
		rock *= 1.0 - deep * fresh * 0.75;                                                             // dark in its depth
		rock = mix(rock, vec3(0.8, 0.74, 0.64), flake * fresh * 0.55);                                 // spalled flakes
		rock = mix(rock, rock * 0.5, lipz * (1.0 - flake) * fresh * 0.45);                            // the torn lip's shadow
		rock = mix(rock, vec3(0.86, 0.84, 0.78), (in_g + lipz * 0.5) * crust * fade * 0.7);          // flowstone
		rock = mix(rock, vec3(0.82, 0.77, 0.68), clamp(dust, 0.0, 1.0) * 0.5);                        // powder
		crust_all = max(crust_all, in_g * crust * fade);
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
