shader_type canvas_item;
// The light behind a rare gene's badge (scripts/screens/gene_glow.gd): added onto the slate, under the word. Rare: a spark
// running along the brass bar. dawn (the rarest): rays rising out of the bar behind the word, the bar red-hot.
// Premultiplied RGB with zero coverage adds the same light without
// stamping a solid black rectangle into the transparent ink layer.
render_mode blend_premul_alpha;

uniform vec2 size = vec2(160.0, 80.0);   // the whole quad, points
uniform vec2 half_word = vec2(40.0, 11.0);
uniform float bar_y = 10.0;              // the brass bar under the word, from the middle
uniform bool dawn = false;
uniform float shown = 1.0;               // 0..1 as the badge comes
uniform float flash = 0.0;               // 1..0 its first moment
uniform float seed = 0.0;
uniform vec3 tint = vec3(1.0, 0.72, 0.34);

// uneven rays: three combs of whole numbers, each with its own drift, so no two rays are alike
float comb(float a, float t) {
	float w = 0.5 + 0.5 * sin(a * 3.0 + seed * 5.0 - t * 0.21);
	float x = pow(0.5 + 0.5 * sin(a * 13.0 + seed + t * 0.17), 7.0) * (0.45 + 0.55 * w);
	x += 0.8 * pow(0.5 + 0.5 * sin(a * 8.0 - seed * 2.3 - t * 0.12), 9.0);
	x += 0.55 * pow(0.5 + 0.5 * sin(a * 21.0 + seed * 3.1 - t * 0.26), 5.0) * (1.0 - 0.6 * w);
	return x;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float t = TIME;
	float breath = 0.5 + 0.5 * sin(t * 1.35 + seed);
	float edge = 1.0 - smoothstep(0.72, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	float b = (p.y - bar_y) / 1.5;
	float line = exp(-b * b) * (1.0 - smoothstep(half_word.x - 6.0, half_word.x, abs(p.x)));
	float light = 0.0;
	float white = 0.0;
	if (dawn) {
		vec2 q = p - vec2(0.0, bar_y + 26.0);
		float a = atan(q.x, -q.y);
		float up = max(bar_y - p.y, 0.0);
		float reach = 7.0 * (0.85 + 0.25 * breath) * (1.0 + 0.45 * flash);
		float across = 1.0 - smoothstep(0.35, 1.12, abs(p.x) / (half_word.x + up * 0.55));
		float rays = 0.30 + 0.9 * comb(a * 1.9 + sin(t * 0.22) * 0.35, t);
		light = rays * exp(-up / reach) * across * (1.0 - smoothstep(-1.0, 1.5, p.y - bar_y)) * 0.42;
		float g = (p.y - bar_y) / 5.0;
		light += 0.11 * exp(-g * g) * across + line * 0.7;
		white = line * 0.16;
	} else {
		float run = fract(t / 4.2 + seed) * 1.7 - 0.35;
		float x = p.x / (2.0 * half_word.x) + 0.5;
		float near = x - run;
		float h = near / 0.045;
		float head = exp(-h * h) + (near < 0.0 ? 0.55 * exp(near / 0.16) : 0.0);
		light = line * (0.55 + 0.25 * breath + 1.6 * head);
		white = line * head * 0.7;
		vec2 g = vec2(near * 2.0 * half_word.x, p.y - bar_y);
		light += 0.55 * exp(-length(g * vec2(0.8, 1.0)) / 5.5) * smoothstep(-0.04, 0.04, run) * (1.0 - smoothstep(0.96, 1.04, run));
		vec2 e = p / (half_word + 8.0);
		light += 0.17 * exp(-dot(e, e) * 1.3) * (0.8 + 0.2 * breath);
	}
	light *= shown * edge * (1.0 + 0.9 * flash);
	COLOR = vec4(tint * light + mix(vec3(1.0), tint, 0.3) * white * shown * edge, 0.0);
}
