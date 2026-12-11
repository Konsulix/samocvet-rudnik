shader_type canvas_item;
render_mode blend_premul_alpha;
// (11.12) The phoenix's card (CardPhoenix), over the whole card and past it: the ember feathers drifting down from the
// skull while it smoulders; at its blaze two great wings of fire unfolding from behind it, wider than the card, one
// slow beat and folding away into sparks; soot on the card's brass while it lies charred; and at its rebirth the
// sparks of its ash flying up from the panel back into the stone.
uniform vec2 size = vec2(500.0, 800.0);
uniform vec2 org = vec2(250.0, 250.0);   // the skull on the card (this layer's points)
uniform float span = 200.0;
uniform float wing_k = 0.0;              // the wings open
uniform float flap = 0.0;                // the one beat, 0 .. 1
uniform float fade = 0.0;                // folding away into sparks
uniform float now = 0.0;
uniform vec4 feat[12];                   // falling / lying feathers: x, y, angle, state (0..1 ember, 1..2 ash, <0 none)
uniform float fsize = 16.0;
uniform vec4 card_r = vec4(0.0, 0.0, 300.0, 500.0);   // the card inside this layer: x, y, w, h
uniform float corner = 19.5;
uniform float soot = 0.0;                // soot on the brass
uniform vec4 panel = vec4(0.0);          // the info panel inside this layer: x, y, w, h
uniform float rise = -1.0;               // its ash rising, 0 .. 1 (<0: not)

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1) * 0.3 + vn(p * 4.3) * 0.15; }

// fire's colours, by heat 0..1: deep red, orange, gold, white
vec3 fire(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(vec3(0.45, 0.04, 0.02), vec3(1.0, 0.35, 0.05), smoothstep(0.0, 0.4, h));
	c = mix(c, vec3(1.0, 0.75, 0.2), smoothstep(0.35, 0.7, h));
	return mix(c, vec3(1.0, 0.97, 0.85), smoothstep(0.75, 1.0, h));
}

float sd_round(vec2 p, vec2 c, vec2 hs, float r) {
	vec2 q = abs(p - c) - (hs - vec2(r));
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// one wing of fire, drawn as a wing: an arm arching out from the body, from it long flight feathers — those at its
// tip fanning out and up, those along it hanging down and back, each a broad curved blade tapering to its tip, a
// coverts row over their roots; opening from folded (all swept up behind the skull); flames running out along
// each feather, its middle hottest, its edge a darker red
vec2 rot(vec2 v, float a) { float c = cos(a), s = sin(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }
vec2 wing(vec2 q) {
	// into the wing's own frame: x out along the arm, y up; folded it swings up, the beat swings it down
	float open_a = mix(1.3, 0.38, wing_k) - 0.55 * sin(flap * 3.14159);
	vec2 w = rot(vec2(q.x, -q.y), -open_a) / (span * (0.35 + 0.65 * wing_k));
	float best = 0.0;
	float heat = 0.0;
	float edge_d = 1.0;
	for (int layer = 0; layer < 2; layer++) {
		int N = layer == 0 ? 11 : 8;
		for (int i = 0; i < 11; i++) {
			if (i >= N) break;
			float u = (float(i) + 0.5) / float(N);
			// the arm: out and arching a little up
			vec2 root = vec2(0.08 + u * 0.55, 0.1 + 0.16 * sin(u * 2.6));
			// the feather's way: along the arm hanging down and back, at the tip fanning out and up
			float fa = layer == 0 ? mix(-1.75, 0.35, pow(u, 1.4)) : mix(-1.6, -0.5, u);
			float L = layer == 0 ? mix(0.42, 0.62, u) * (1.0 - 0.25 * pow(u, 4.0)) : mix(0.2, 0.26, u);
			vec2 d = vec2(cos(fa), sin(fa));
			vec2 e = w - root;
			float along = dot(e, d) / L;
			if (along < -0.05 || along > 1.1) continue;
			float acr = d.x * e.y - d.y * e.x;
			// curved back toward the body, broad, tapering to a rounded tip
			acr += along * along * 0.06 * (layer == 0 ? 1.0 : 0.5);
			float hw = (layer == 0 ? 0.075 : 0.065) * (1.0 - pow(max(along, 0.0), 2.2) * 0.75);
			float ragged = 0.03 * (fbm(vec2(along * 6.0 - now * 2.4, float(i) * 3.1 + float(layer) * 11.0)) - 0.5);
			float across = abs(acr) / max(hw, 0.001);
			float m = (1.0 - smoothstep(0.75 + ragged * 8.0, 1.0 + ragged * 8.0, across)) * (1.0 - smoothstep(0.92, 1.08, along)) * smoothstep(-0.05, 0.02, along);
			// coverts lie over the flight feathers: take them first
			if (m > 0.01 && (m > best || layer == 1)) {
				best = max(best, m);
				float fl = fbm(vec2(along * 7.0 - now * 3.2, acr * 40.0 + float(i) * 5.0));
				heat = (1.0 - across * 0.75) * (1.0 - along * 0.45) * (0.5 + 0.65 * fl) + (layer == 1 ? 0.2 : 0.0);
				edge_d = across;
			}
		}
	}
	return vec2(best, heat - smoothstep(0.7, 1.0, edge_d) * 0.35);
}

void fragment() {
	vec2 p = UV * size;
	vec3 col = vec3(0.0);
	float a = 0.0;
	// soot on the card's brass frame (the band between its edge and its window), and the ribbon over the panel
	if (soot > 0.0) {
		float dc = sd_round(p, card_r.xy + card_r.zw * 0.5, card_r.zw * 0.5, corner);
		float band = step(dc, 0.0) * smoothstep(-8.0, -6.5, dc);
		float s = band * soot * (0.45 + 0.35 * fbm(p * 0.08));
		col = mix(col, vec3(0.03, 0.025, 0.02), s);
		a = max(a, s * 0.85);
	}
	// the wings
	if (wing_k > 0.001) {
		vec2 q = p - org;
		vec2 w = wing(vec2(abs(q.x), q.y));
		if (w.x > 0.0) {
			// folding away: it breaks up into sparks
			float diss = fbm(p * 0.09 + now * 0.5);
			float keep = smoothstep(fade - 0.1, fade + 0.1, diss);
			float m = w.x * keep;
			vec3 c = fire(w.y);
			// (translucent, flame not plate: the skull shows through it; its hottest parts nearly white)
			float wa = m * clamp(0.12 + w.y * 0.75, 0.0, 0.92);
			col = col * (1.0 - wa) + c * wa * 1.25;
			a = a + wa * (1.0 - a);
			// the sparks along the breaking edge
			float sp = smoothstep(0.08, 0.0, abs(diss - fade)) * step(0.01, fade) * w.x;
			col += vec3(1.0, 0.7, 0.3) * sp * 1.5;
			a = max(a, sp);
		}
	}
	// a soft glow round the wings, as round any fire
	if (wing_k > 0.001) {
		vec2 q = p - org;
		float gl = exp(-dot(q, q) / (span * span * 0.35)) * wing_k * (1.0 - fade) * 0.35;
		col += vec3(1.0, 0.45, 0.1) * gl;
		a = max(a, gl * 0.6);
	}
	// the feathers falling and lying: a vane with a shaft, curved a little; an ember glowing at its edge, then ash
	for (int i = 0; i < 12; i++) {
		vec4 f = feat[i];
		if (f.w < 0.0) continue;
		vec2 q = p - f.xy;
		if (dot(q, q) > fsize * fsize * 1.2) continue;
		float c = cos(f.z), s = sin(f.z);
		vec2 l = vec2(c * q.x + s * q.y, -s * q.x + c * q.y) / fsize;   // l.x along it, -0.5 .. 0.5
		l.y += l.x * l.x * 0.25;
		float half_w = 0.17 * sqrt(max(0.0, 1.0 - pow(l.x / 0.5, 2.0))) * (l.y > 0.0 ? 1.0 : 0.8);
		float ragged = 0.03 * (vn(vec2(l.x * 40.0, float(i))) - 0.5);
		float vane = 1.0 - smoothstep(half_w - 0.02 + ragged, half_w + 0.02 + ragged, abs(l.y));
		float shaft = (1.0 - smoothstep(0.008, 0.022, abs(l.y))) * step(abs(l.x), 0.55);
		float m = max(vane, shaft);
		if (m <= 0.0) continue;
		float edge = smoothstep(half_w * 0.45, half_w, abs(l.y)) * vane;
		vec3 fc;
		float fa;
		if (f.w <= 1.0) {
			// an ember: dark, its edge glowing, the glow eating in as it burns
			float burn = f.w;
			float e = clamp(edge + smoothstep(1.0 - burn, 1.0, vn(l * 9.0 + float(i))) , 0.0, 1.0);
			fc = mix(vec3(0.12, 0.04, 0.02), fire(0.5 + 0.4 * vn(vec2(now * 4.0, float(i)))), e) + fire(0.8) * shaft * 0.4;
			fa = m;
		} else {
			// ash: grey, crumbling away
			float k = f.w - 1.0;
			float crumble = step(k, vn(l * 14.0 + float(i) * 3.0));
			fc = vec3(0.42, 0.4, 0.38) * (0.8 + 0.3 * vn(l * 20.0));
			fa = m * crumble * (1.0 - k * 0.6) * 0.85;
		}
		col = col * (1.0 - fa) + fc * fa;
		a = a + fa * (1.0 - a);
	}
	// rebirth: sparks from all over the panel flying up to the skull
	if (rise >= 0.0) {
		for (int k = 0; k < 40; k++) {
			float fk = float(k);
			vec2 st = panel.xy + vec2(h2(vec2(fk, 1.1)), h2(vec2(fk, 2.3))) * panel.zw;
			float t0 = h2(vec2(fk, 3.7)) * 0.5;
			float u = clamp((rise - t0) / 0.5, 0.0, 1.0);
			if (u <= 0.0 || u >= 1.0) continue;
			float e = u * u * (3.0 - 2.0 * u);
			vec2 sp = mix(st, org, e) + vec2(sin(fk + u * 9.0) * 14.0 * (1.0 - u), 0.0);
			float d = length(p - sp);
			float g = (1.0 - smoothstep(0.6, 2.2, d)) + exp(-d * d / 30.0) * 0.4;
			col += fire(0.85) * g * (1.0 - u * 0.5);
			a = max(a, min(g, 1.0) * 0.9);
		}
	}
	COLOR = vec4(col, a);
}
