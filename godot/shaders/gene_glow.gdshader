shader_type canvas_item;
// The light behind a rare gene's badge (scripts/screens/gene_glow.gd): added onto the slate, under the word.
// look 1 rays all round, 2 a dawn out of the brass bar, 3 a halo with drifting sparks, 4 a light running along the bar.
render_mode blend_add;

uniform vec2 size = vec2(160.0, 80.0);   // the whole quad, points
uniform vec2 half_word = vec2(40.0, 11.0);
uniform float bar_y = 10.0;              // the brass bar under the word, from the middle
uniform int look = 1;
uniform float big = 0.0;                 // the rarest: longer rays that turn
uniform float shown = 1.0;               // 0..1 as the badge comes
uniform float flash = 0.0;               // 1..0 its first moment
uniform float seed = 0.0;
uniform vec3 tint = vec3(1.0, 0.72, 0.34);

float h1(float n) { return fract(sin(mod(n, 61.7) * 12.9898 + seed) * 4375.85); }

// uneven rays round a circle: three combs of whole numbers, each with its own drift, so no two rays are alike
float comb(float a, float t) {
	float w = 0.5 + 0.5 * sin(a * 3.0 + seed * 5.0 - t * 0.21);
	float x = pow(0.5 + 0.5 * sin(a * 13.0 + seed + t * 0.17), 7.0) * (0.45 + 0.55 * w);
	x += 0.8 * pow(0.5 + 0.5 * sin(a * 8.0 - seed * 2.3 - t * 0.12), 9.0);
	x += 0.55 * pow(0.5 + 0.5 * sin(a * 21.0 + seed * 3.1 - t * 0.26), 5.0) * (1.0 - 0.6 * w);
	return x;
}

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float t = TIME;
	float breath = 0.5 + 0.5 * sin(t * 1.35 + seed);
	float sd = box(p, half_word, 9.0);
	float edge = 1.0 - smoothstep(0.72, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	float line = exp(-pow((p.y - bar_y) / 1.5, 2.0)) * (1.0 - smoothstep(half_word.x - 6.0, half_word.x, abs(p.x)));
	float light = 0.0;
	float white = 0.0;
	if (look == 1) {
		float a = atan(p.y / half_word.y, p.x / half_word.x);
		float turn = big * t * 0.10;
		float reach = mix(9.0, 14.0, big) * (0.85 + 0.25 * breath) * (1.0 + 0.8 * flash);
		float out_k = exp(-max(sd, 0.0) / reach);
		// the rays come out from behind the word: none across the letters, softer the farther they go
		float inside = smoothstep(-7.0, 5.0, sd);
		light = comb(a + turn, t) * out_k * inside * 0.50;
		light += 0.19 * exp(-abs(sd + 4.0) / 9.0) * (0.75 + 0.25 * breath);
		light += line * 0.45;
	} else if (look == 2) {
		vec2 q = p - vec2(0.0, bar_y + 26.0);
		float a = atan(q.x, -q.y);
		float up = max(bar_y - p.y, 0.0);
		float reach = mix(12.0, 19.0, big) * (0.85 + 0.25 * breath) * (1.0 + 0.7 * flash);
		float across = 1.0 - smoothstep(0.35, 1.12, abs(p.x) / (half_word.x + up * 0.55));
		float rays = 0.30 + 0.9 * comb(a * 1.9 + big * sin(t * 0.22) * 0.35, t);
		light = rays * exp(-up / reach) * across * smoothstep(1.5, -1.0, p.y - bar_y) * 0.56;
		light += 0.16 * exp(-pow((p.y - bar_y) / 5.0, 2.0)) * across;
		light += line * 0.85;
		white = line * 0.25;
	} else if (look == 3) {
		vec2 e = p / (half_word + mix(9.0, 15.0, big));
		light = 0.40 * exp(-dot(e, e) * 1.25) * (0.72 + 0.28 * breath);
		light += line * 0.35;
		for (int i = 0; i < 9; i++) {
			float f = float(i);
			float life = 2.6 + 2.2 * h1(f + 1.0);
			float n = t / life + h1(f + 7.0);
			float k = fract(n);
			float turn = floor(n);
			vec2 at = vec2((h1(f * 3.1 + turn) * 2.0 - 1.0) * (half_word.x + 8.0), bar_y - 2.0 - k * (20.0 + 10.0 * h1(f + 20.0)));
			at.x += sin(k * 6.0 + f) * 2.0;
			float s = 0.75 + 0.6 * h1(f + 31.0);
			vec2 v = (p - at) / s;
			float dot_k = exp(-dot(v, v) * 0.9) + 0.16 * exp(-dot(v, v) * 0.09);
			float tw = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.55, 1.0, k)) * (0.7 + 0.3 * sin(t * 7.0 + f * 2.0));
			light += dot_k * tw * 0.95;
			white += dot_k * tw * 0.35;
		}
	} else {
		float period = mix(4.2, 3.0, big);
		float run = fract(t / period + seed) * 1.7 - 0.35;
		float x = p.x / (2.0 * half_word.x) + 0.5;
		float near = x - run;
		float head = exp(-pow(near / 0.045, 2.0)) + (near < 0.0 ? 0.55 * exp(near / 0.16) : 0.0);
		light = line * (0.55 + 0.25 * breath + 1.6 * head);
		white = line * head * 0.7;
		vec2 g = vec2((x - run) * 2.0 * half_word.x, p.y - bar_y);
		light += 0.55 * exp(-length(g * vec2(0.8, 1.0)) / 5.5) * step(0.0, run) * step(run, 1.0);
		vec2 e = p / (half_word + 8.0);
		light += 0.17 * exp(-dot(e, e) * 1.3) * (0.8 + 0.2 * breath);
	}
	light *= shown * edge * (1.0 + 0.9 * flash);
	vec3 c = tint * light + vec3(1.0, 0.95, 0.84) * white * shown * edge;
	COLOR = vec4(c, 1.0);
}
