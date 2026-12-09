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
		// (turbulence rising: the flame's sides and tongues)
		float n1 = yn(vec2(p.x * 0.11 + sd * 7.0, q.y * 0.075 + now * 3.2 * tk));
		float n2 = yn(vec2(p.x * 0.27 + sd * 3.0, q.y * 0.18 + now * 6.5 * tk));
		float n = n1 * 0.65 + n2 * 0.35;
		float x = (q.x + (n - 0.5) * 14.0 * u) / hw;
		// tongues: the edge of the wall rises and falls along it
		float tongue = 0.55 + 0.7 * yn(vec2(p.x * 0.09 + sd * 11.0, now * 2.2 * tk)) + 0.25 * sin(p.x * 0.4 + sd + now * 5.0 * tk);
		float top = smoothstep(tongue, tongue * 0.35, u * (0.8 + 0.5 * n));
		float side = 1.0 - smoothstep(0.62, 1.12, abs(x));
		// (its foot: no hard line — the flame thins out below where it stands, raggedly, into a glow)
		float foot = smoothstep(-16.0 + 8.0 * n2, 4.0, up);
		float heat = top * side * foot;
		// (in streaks, rising: a solid wall read as an orange slab)
		float streak = yn(vec2(p.x * 0.21 + sd * 5.0, q.y * 0.035 + now * 4.0 * tk));
		float body = mix(smoothstep(0.2, 0.75, streak), 1.0, smoothstep(0.75, 0.25, u) * 0.35);
		float t = heat * (1.0 - u * 0.55) * (0.45 + 0.8 * n) * body;
		// (the skull's own fire, not a hearth's: its colour, pale at the root, the other colour at the tips)
		vec3 f = mix(col_a * 0.3, col_a, smoothstep(0.08, 0.4, t));
		f = mix(f, col_b * 0.8, smoothstep(0.45, 1.0, u) * 0.7);
		f = mix(f, mix(col_a, vec3(1.0), 0.65), smoothstep(0.5, 0.95, t));
		c += f * t * s.w * 1.8;
		// its glow on the slate round its foot
		float g = exp(-dot(q * vec2(1.0 / (hw + 10.0), 1.0 / 20.0), q * vec2(1.0 / (hw + 10.0), 1.0 / 20.0)) * 1.4);
		c += col_a * g * s.w * 0.25;
	}
	COLOR = vec4(c, 1.0);
}
