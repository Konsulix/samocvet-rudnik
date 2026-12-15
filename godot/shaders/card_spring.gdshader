shader_type canvas_item;
// (15.12) The fern's spring (CardSpring): the info panel's slate is the fern's own shale, and in it, under the words,
// the prints of the rest of its forest — a frond, a horsetail, the star whorls of Annularia, a patch of scale-tree bark.
// Carbon film, all of them, till the spring wave from the stone reaches them: then they green and light runs up their
// veins; when the spring goes they darken back into the stone. Laid over the whole card, drawn inside the panel only.

uniform vec2 card = vec2(360.0, 600.0);
uniform vec4 panel = vec4(0.0, 400.0, 360.0, 600.0);   // the panel in the card: x0, y0, x1, y1
uniform float panel_r = 14.0;
uniform vec4 imp[8];      // the prints: x, y (card points), size, turn
uniform vec4 imp2[8];     // kind (0 frond, 1 horsetail, 2 star whorls, 3 bark), seed, how alive (0..1), -
uniform int n = 0;
uniform float t = 0.0;
uniform float bed = 1.0;  // the shale's bedding over the slate, how much
uniform float press = 0.0; // the moment the words are pressed into the stone: the panel itself a shade darker

float h1(float x) { return fract(sin(x * 91.37) * 43758.5453); }

float sd_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// a thin leaf from a to b, widest at its middle
float leaf(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-5), 0.0, 1.0);
	float d = length(p - a - ab * h);
	float wi = w * sin(3.14159 * h) + 0.004;
	return 1.0 - smoothstep(wi * 0.6, wi, d);
}

float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-5), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.6, w, length(p - a - ab * h));
}

uniform sampler2D prints : source_color, filter_linear_mipmap, repeat_disable;   // the generator's own plant films, side by side
const float NK = 6.0;

void fragment() {
	vec2 p = UV * card;
	vec2 c = (panel.xy + panel.zw) * 0.5;
	float sd = sd_box(p - c, (panel.zw - panel.xy) * 0.5, panel_r);
	if (sd > 0.0) { COLOR = vec4(0.0); }
	else {
		// the shale's bedding: faint laminae across the panel, a little wavy
		float y = p.y + 3.0 * sin(p.x * 0.021 + 1.3) + 1.5 * sin(p.x * 0.07);
		float lam = 0.5 + 0.5 * sin(y * 0.9) * sin(y * 0.23 + 2.0);
		vec3 col = vec3(0.0);
		float a = 0.10 * bed * lam + 0.14 * press;
		col = vec3(0.04, 0.035, 0.03);
		for (int i = 0; i < 8; i++) {
			if (i >= n) break;
			vec4 q = imp[i];
			vec2 d = p - q.xy;
			if (dot(d, d) > q.z * q.z * 1.2) continue;
			float cs = cos(q.w);
			float sn = sin(q.w);
			vec2 u = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y) / q.z;
			vec2 tc = vec2(0.5 + u.x * 2.0, 0.5 + u.y);   // (a picture half as wide as it is long)
			if (tc.x < 0.01 || tc.x > 0.99 || tc.y < 0.005 || tc.y > 0.995) continue;
			vec4 tx = texture(prints, vec2((imp2[i].x + tc.x) / NK, tc.y));
			if (tx.a <= 0.01) continue;
			vec3 pr = vec3(tx.a, tx.r, 1.0 - tc.y);
			float life = imp2[i].z;
			// dark carbon film, a sheen on it; living: green, its veins lit, a pulse running up them
			vec3 carbon = vec3(0.035, 0.032, 0.03) + vec3(0.12, 0.115, 0.11) * pr.y;
			vec3 green = mix(vec3(0.05, 0.15, 0.04), vec3(0.3, 0.55, 0.16), pr.y);
			float pulse = smoothstep(0.0, 0.06, fract(pr.z * 1.4 - t * 0.35)) * (1.0 - smoothstep(0.06, 0.3, fract(pr.z * 1.4 - t * 0.35)));
			vec3 pc = mix(carbon, green, life) + vec3(0.25, 0.7, 0.2) * pulse * pr.y * pr.y * life * 0.8;
			float pa = pr.x * mix(0.42, 0.66, life);
			col = mix(col, pc, pa / max(a + pa, 1e-4));
			a = max(a, pa);
		}
		a *= smoothstep(0.0, -3.0, sd);
		COLOR = vec4(col, a);
	}
}
