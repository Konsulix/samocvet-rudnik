shader_type canvas_item;
// The gold of a kintsugi card's seams (CardKintsugi) — the same gold as in the stone's own seams (spec.gdshaderinc
// kin_k): native gold under worked-gold textures, a metal that shows its surroundings. Here the surroundings are the
// stone's studio — a dark room, a big warm softbox up left, a cold strip light right, a dim light from above — and the
// surface is a rounded bead across the seam (UV.y −1..1; its direction across on screen is UV.x, as a turn 0..1), or,
// where seams meet (vertex g = 1), a drop (UV its own disc −1..1); the gold's hammered relief (gold_nrm) tilts it.
// Vertex r: molten (1 white-hot .. 0 cool); b = 1: the molten glow round a seam (soft, wide); a: its fade.
// `cut` (x, y, w, h in the node's space, w > 0): nothing drawn inside it (another layer draws the seams there).

uniform sampler2D gold_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D gold_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D gold_rough : filter_linear_mipmap, repeat_enable;
uniform vec4 cut = vec4(0.0);
// (10.12, pairs of legends) 0 gold; 1 the mended heart — its beat runs out along the seams from the heart (heart_at,
// the node's space; heart_t into this beat, heart_gap to the second, heart_per the beat's length), flushing them its
// colour; 2 seams of fire — a dark crust, lava along the crest, flowing
uniform float kin_mode = 0.0;
uniform vec2 heart_at = vec2(0.0);
uniform vec3 heart_col = vec3(1.0, 0.25, 0.3);
uniform float heart_t = 0.0;
uniform float heart_gap = 0.3;
uniform float heart_per = 1.3;
// (11.12) 3: a golden vein — the lightning that leapt to the card's rim (CardBolt, card meta storm_hit) runs on along
// the seams from where it struck (zap_at, the node's space; zap_t since), white-blue, crackling as it fades
uniform vec2 zap_at = vec2(-9999.0);
uniform float zap_t = 99.0;
uniform vec3 zap_col = vec3(0.6, 0.8, 1.0);

float vn2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float h1(float x) {
	return fract(sin(x * 127.1 + 3.7) * 43758.5453);
}

// a light seen in the mirror of the gold: a soft lobe round its direction, sharper on smoother gold
float lobe(vec3 r, vec3 l, float k) {
	return pow(max(dot(r, normalize(l)), 0.0), k);
}

void fragment() {
	vec4 vc = COLOR;
	vec2 q = UV;
	bool drop = vc.g > 0.5;
	float a = drop ? length(q) : abs(q.y);
	float inside = 0.0;
	if (cut.z > 0.0 && lp.x > cut.x && lp.y > cut.y && lp.x < cut.x + cut.z && lp.y < cut.y + cut.w) inside = 1.0;
	vec3 c;
	float alpha;
	if (vc.b > 0.5) {
		// the molten glow
		float g = pow(max(0.0, 1.0 - a), 2.0);
		c = kin_mode > 2.5 ? vec3(0.35, 0.6, 1.0) : vec3(1.0, 0.55, 0.15);   // (a golden vein: the charge, not molten gold)
		alpha = g * vc.r * 0.65;
		if (kin_mode > 2.5) {
			// the charge glows round its seams always, flickering, and flares where a strike runs along them
			float t8 = floor(TIME * 18.0);
			float d = distance(lp, zap_at);
			float surge = step(0.0, zap_t) * (exp(-((d - zap_t * 1100.0) / 30.0) * ((d - zap_t * 1100.0) / 30.0)) * 1.4 + step(d, zap_t * 1100.0) * exp(-(zap_t - d / 1100.0) * 2.2));
			float fl = 0.55 + 0.45 * vn2(lp * 0.04 + vec2(t8 * 2.3, t8 * 0.9));
			vec3 zc = mix(vec3(0.35, 0.6, 1.0), zap_col / max(0.001, max(zap_col.r, max(zap_col.g, zap_col.b))), 0.4);
			c = vec3(1.0) * mix(zc, vec3(1.0), 0.15 * surge);
			alpha = max(alpha, g * (0.5 * fl + 0.6 * clamp(surge, 0.0, 1.5)));
		}
	} else {
		// the gold of the stone's own seams (spec.gdshaderinc kin_k), 24.11 ("piping with knobs, as the mines' ore"):
		// native gold under the worked-gold texture, a metal lit by the studio's key from up left; a low crest across
		// the seam (its normal tips across it towards its edges), the hammered relief on it; crisp edges, no dark rim
		vec3 n;
		if (drop) {
			n = vec3(q * 0.5, 1.0);
		} else {
			float ang = q.x * 6.2832;
			vec2 across = vec2(cos(ang), sin(ang));
			float t = clamp(q.y, -1.0, 1.0);
			n = vec3(across * t * 0.8, 1.0);
		}
		vec2 tq = lp * 0.05;
		vec3 tn = texture(gold_nrm, tq).xyz * 2.0 - 1.0;
		float gr = texture(gold_rough, tq).r;
		vec3 gd = texture(gold_tex, tq).rgb;
		n = normalize(normalize(n) + vec3(tn.x, -tn.y, 0.0) * 0.5);
		vec3 L = normalize(vec3(-0.55, -0.7, 0.55));
		vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
		float dif = max(dot(n, L), 0.0);
		float rough = clamp(gr * 0.9, 0.08, 0.6);
		float spec = pow(max(dot(r, L), 0.0), mix(60.0, 6.0, rough)) * (1.2 - rough);
		float fill = pow(max(dot(r, normalize(vec3(0.8, -0.2, 0.55))), 0.0), 8.0) * 0.35;
		// native gold (the stone's 0.87, 0.53, 0.08 in linear light), worn by the worked texture
		vec3 gold = vec3(0.94, 0.75, 0.30) * (gd.r * 1.15);
		c = gold * (0.42 + 0.72 * dif) + gold * (spec * 1.3 + fill) + vec3(1.0, 0.95, 0.8) * spec * 0.35;
		// a glint sliding along the seams now and then (the stone's gleam)
		float gx = fract((lp.x * 0.6 + lp.y * 0.4) / 320.0 - TIME * 0.16) * 320.0;
		c += vec3(1.0, 0.85, 0.5) * exp(-((gx - 24.0) * (gx - 24.0)) / 160.0) * 0.5 * (1.0 - gr);
		if (abs(kin_mode - 2.0) < 0.5) {
			// seams of fire: dark rock at the bead's sides, lava running along its crest
			float crest = 1.0 - clamp(a, 0.0, 1.0);
			float flow = vn2(lp * 0.09 + vec2(TIME * 0.5, -TIME * 0.8)) * 0.6 + vn2(lp * 0.23 - vec2(0.0, TIME * 1.3)) * 0.4;
			float heat = smoothstep(0.25, 0.95, crest) * (0.45 + 0.75 * flow);
			heat *= 0.8 + 0.2 * sin(TIME * 2.1 + lp.x * 0.05 + lp.y * 0.03);
			vec3 crust = vec3(0.07, 0.045, 0.035) * (0.55 + 0.9 * gd.r) * (0.5 + 0.8 * dif) + vec3(0.12, 0.1, 0.09) * spec * 0.6;
			vec3 lava = mix(vec3(0.85, 0.12, 0.01), vec3(1.0, 0.78, 0.3), clamp(heat * heat * 1.3, 0.0, 1.0));
			c = mix(crust, lava * 1.25, clamp(heat * 1.4, 0.0, 1.0));
		} else if (kin_mode > 2.5) {
			// (11.12, "fill the seams with lightning, not gold") a golden vein: no gold in the seam — a dark scorched
			// groove, and in it the discharge's thread: wandering across the seam, jagged, re-struck many times a second,
			// breaking here and there; a strike that leapt to the rim (zap_at, zap_t) floods along it from where it hit
			float crest = 1.0 - clamp(a, 0.0, 1.0);
			float t8 = floor(TIME * 18.0);
			float wob = (vn2(lp * 0.09 + vec2(t8 * 3.7, t8 * 1.3)) - 0.5) * 0.9 + (vn2(lp * 0.33 + vec2(t8 * 5.1)) - 0.5) * 0.35;
			float thread = 1.0 - smoothstep(0.0, 0.22, abs((1.0 - crest) - abs(wob) * 0.7));
			float gap = 0.35 + 0.65 * smoothstep(0.2, 0.45, vn2(lp * 0.05 + vec2(TIME * 3.0, t8 * 0.7)));
			float flick = 0.65 + 0.35 * vn2(vec2(t8 * 7.3, lp.x * 0.01));
			float d = distance(lp, zap_at);
			float front = exp(-((d - zap_t * 1100.0) / 30.0) * ((d - zap_t * 1100.0) / 30.0)) * step(0.0, zap_t);
			float surge = front * 1.4 + step(d, zap_t * 1100.0) * exp(-(zap_t - d / 1100.0) * 2.2);
			vec3 zc = zap_col / max(0.001, max(zap_col.r, max(zap_col.g, zap_col.b)));
			zc = mix(vec3(0.35, 0.6, 1.0), zc, 0.4);   // (lightning's own blue first, the stone's after)
			float core = thread * mix(gap, 1.0, clamp(surge, 0.0, 1.0)) * flick;
			float halo_k = smoothstep(0.0, 0.8, crest) * (0.55 + 0.6 * core);
			vec3 groove = vec3(0.02, 0.025, 0.045) * (0.6 + 0.6 * dif);
			c = groove + zc * halo_k * (0.8 + 1.4 * surge) + vec3(0.8, 0.9, 1.0) * core * (1.5 + 1.3 * surge);
		} else if (kin_mode > 0.5) {
			// the mended heart: each beat runs out from the heart along the gold, a lub and a dub, the seams flushing
			float d = distance(lp, heart_at);
			float tt = mod(heart_t - d / 620.0, heart_per);
			float b = exp(-(((tt - 0.07) / 0.05) * ((tt - 0.07) / 0.05))) + 0.6 * exp(-(((tt - 0.07 - heart_gap) / 0.065) * ((tt - 0.07 - heart_gap) / 0.065)));
			b *= 0.45 + 0.55 * exp(-d / 420.0);
			c = mix(c, c * 0.55 + heart_col * 0.9, clamp(b, 0.0, 1.0) * 0.8) + heart_col * b * 0.55 * (1.0 - a);
		}
		// molten: white-hot, cooling
		c = mix(c, (abs(kin_mode - 2.0) < 0.5 ? vec3(1.0, 0.6, 0.2) : kin_mode > 2.5 ? vec3(0.45, 0.7, 1.0) * (0.6 + 0.6 * vn2(lp * 0.2 + vec2(floor(TIME * 18.0) * 3.1))) : vec3(1.0, 0.86, 0.55)) * 1.3, vc.r);
		float aa = max(fwidth(a), 0.02);
		alpha = 1.0 - smoothstep(1.0 - aa * 1.5, 1.0, a);
	}
	COLOR = vec4(c, alpha * vc.a * (1.0 - inside));
}
