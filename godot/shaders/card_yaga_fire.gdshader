// (9.12) The fire Yaga's gaze lights on the panel (CardYaga): over a burning word a wall of flame — tongues rising off
// it, white-yellow at their root, orange, red, their tips torn into smoke; along the gaze's track, lower flames dying
// down. Added over the card. src: xy — the fire's foot (its middle), z — how wide, w — how strong.
shader_type canvas_item;
render_mode blend_add;
uniform vec2 card = vec2(360.0, 700.0);
uniform vec4 src[24];
uniform vec4 src2[24];      // each fire's own: how tall (x), how fast its tongues run (y), its own pattern (z)
uniform int ns = 0;
uniform float now = 0.0;
uniform vec3 col_a : source_color = vec3(0.35, 1.0, 0.4);   // the skull's own fire, now
uniform vec3 col_b : source_color = vec3(1.0, 0.5, 0.15);   // and the colour it drifts to: the tongues' tips

float yh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 65536);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float yn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(yh(i), yh(i + vec2(1.0, 0.0)), f.x), mix(yh(i + vec2(0.0, 1.0)), yh(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * card;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 24; i++) {
		if (i >= ns) break;
		vec4 s = src[i];
		if (s.w <= 0.001) continue;
		vec2 q = p - s.xy;
		vec4 o = src2[i];
		// (its pattern by its own seed and by the card's own x — not by its place in the list or its middle: as fires
		// came and went, or a fuse's middle moved on, the flames jumped inside themselves)
		float sd = o.z;
		float tk = max(0.3, o.y);
		float H = (14.0 + 44.0 * s.w) * (0.6 + 0.4 * min(1.0, s.z / 60.0)) * max(0.3, o.x);
		float up = -q.y;
		float hw = s.z * 0.5 + 6.0;
		// (its box must hold all of it — the glow round its foot reaches past the tongues and below them: cut by a
		// narrower box, a fire showed straight edges at its sides, its top and its foot)
		if (up < -40.0 || up > H * 1.8 + 12.0 || abs(q.x) > hw * 1.5 + 34.0) continue;
		float u = clamp(up / H, 0.0, 1.5);
		// (9.12, lighter: the flame itself — four noises — only where it can be; its glow and its haze, cheap, all
		// round. Each bound is exact: a tongue's top at most 1.4 high over 0.85, its foot nothing below −16 pt, its side
		// nothing past 1.2 of its half-width after the noise has moved it at most 9 pt × u)
		bool core_in = up > -16.0 && u * 0.85 < 1.4 && abs(q.x) < hw * 1.2 + 9.0 * u + 0.01;
		if (core_in) {
		// (9.12, second pass: «a comb» — fine upright streaks with white hearts, a blue fire all one glare) big soft
		// tongues now, licking slowly; a pale heart only low and narrow at its root; a haze of its light round it
		float n1 = yn(vec2(p.x * 0.06 + sd * 7.0, q.y * 0.05 + now * 2.6 * tk));
		float n2 = yn(vec2(p.x * 0.14 + sd * 3.0, q.y * 0.11 + now * 5.0 * tk));
		float n = n1 * 0.7 + n2 * 0.3;
		float x = (q.x + (n - 0.5) * 18.0 * u) / hw;
		// tongues: the edge of the wall rises and falls along it, slowly
		float tongue = 0.45 + 0.75 * yn(vec2(p.x * 0.085 + sd * 11.0, now * 1.8 * tk)) + 0.2 * sin(p.x * 0.3 + sd + now * 4.0 * tk);
		float top = smoothstep(tongue, tongue * 0.45, u * (0.85 + 0.4 * n));
		float side = 1.0 - smoothstep(0.5, 1.2, abs(x));
		// (its foot: no hard line — the flame thins out below where it stands, raggedly, into a glow)
		float foot = smoothstep(-16.0 + 8.0 * n2, 4.0, up);
		float heat = top * side * foot;
		float lick = yn(vec2(p.x * 0.13 + sd * 5.0, q.y * 0.03 + now * 3.2 * tk));
		float body = mix(0.55 + 0.45 * smoothstep(0.25, 0.75, lick), 1.0, smoothstep(0.7, 0.2, u) * 0.4);
		float t = heat * (1.0 - u * 0.5) * (0.55 + 0.6 * n) * body;
		// (the skull's own fire, not a hearth's: its colour, the other colour at the tips)
		vec3 f = mix(col_a * 0.35, col_a, smoothstep(0.05, 0.35, t));
		f = mix(f, col_b * 0.85, smoothstep(0.4, 1.0, u) * 0.7);
		float core = smoothstep(0.65, 1.0, t) * (1.0 - smoothstep(0.0, 0.35, u)) * (1.0 - smoothstep(0.0, 0.45, abs(x)));
		f = mix(f, mix(col_a, vec3(1.0), 0.45), core);
		c += f * t * s.w * 1.5;
		}
		// a haze of its light round it, and its glow on the slate round its foot
		float hz = exp(-(q.x * q.x) / (hw * hw * 1.6 + 200.0)) * exp(-pow(max(0.0, up - H * 0.3) / (H * 0.9), 2.0)) * smoothstep(-30.0, 0.0, up);
		c += col_a * hz * s.w * 0.07;
		float g = exp(-dot(q * vec2(1.0 / (hw + 10.0), 1.0 / 20.0), q * vec2(1.0 / (hw + 10.0), 1.0 / 20.0)) * 1.4);
		c += col_a * g * s.w * 0.22;
	}
	// (much fire one over another: brighter, never washed out white — its strongest channel eased toward 1, its hue kept)
	float m = max(c.r, max(c.g, c.b));
	c *= (1.0 - exp(-m * 1.3)) / max(m, 1e-4);
	COLOR = vec4(c, 1.0);
}
