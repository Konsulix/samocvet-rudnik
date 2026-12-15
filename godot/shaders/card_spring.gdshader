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

// a print in its own frame (unit size, long axis up the y): its film (x), its veins (y), how far up it it is (z)
vec3 print_at(vec2 u, float kind, float sd) {
	float m = 0.0;
	float v = 0.0;
	float up = clamp(0.5 - u.y * 0.5, 0.0, 1.0);
	if (kind < 0.5) {
		// a frond: a curving rachis, pinnae alternate left and right, shorter to the tip
		float bend = 0.18 * (h1(sd) - 0.5);
		float rx = bend * u.y * u.y;
		v = seg(u, vec2(rx, -0.95), vec2(rx, 0.95), 0.028) * step(abs(u.y), 0.95);
		m = v;
		for (int i = 0; i < 14; i++) {
			float fi = float(i);
			float y = 0.85 - fi * 0.125;
			float side = mod(fi, 2.0) < 0.5 ? -1.0 : 1.0;
			float len = 0.18 + 0.32 * (1.0 - (y + 1.0) * 0.5) * (0.85 + 0.3 * h1(sd + fi));
			vec2 a = vec2(bend * y * y, y);
			vec2 b = a + vec2(side * len, len * 0.45);
			m = max(m, leaf(u, a, b, 0.07 + 0.03 * len));
			v = max(v, seg(u, a, a + (b - a) * 0.85, 0.012) * 0.7);
		}
	} else if (kind < 1.5) {
		// a horsetail: a jointed stem, a ring of thin leaves at every joint
		float sx = 0.04 * sin(u.y * 2.0 + sd * 6.0);
		float st = seg(u, vec2(sx, -0.98), vec2(sx, 0.98), 0.07);
		float jy = fract(u.y * 3.2 + h1(sd) * 0.5);
		float joint = smoothstep(0.08, 0.0, abs(jy - 0.5)) * st;
		m = st * (0.85 + 0.15 * smoothstep(0.0, 0.3, abs(jy - 0.5)));
		v = joint + st * smoothstep(0.02, 0.0, abs(u.x - sx - 0.025)) * 0.5;
		for (int i = 0; i < 6; i++) {
			float y = -0.8 + float(i) * 0.3125 + (h1(sd) * 0.5 - 0.25) / 3.2;
			for (int j = 0; j < 2; j++) {
				float side = j == 0 ? -1.0 : 1.0;
				vec2 a = vec2(sx, y);
				m = max(m, leaf(u, a, a + vec2(side * 0.28, 0.2), 0.03));
			}
		}
	} else if (kind < 2.5) {
		// Annularia: star whorls of narrow leaves along a thin stem
		m = seg(u, vec2(0.0, -0.98), vec2(0.0, 0.98), 0.02);
		v = m;
		for (int w = 0; w < 3; w++) {
			vec2 c = vec2(0.03 * (h1(sd + float(w)) - 0.5), -0.62 + float(w) * 0.62);
			float rw = 0.3 - float(w) * 0.04;
			vec2 q = u - c;
			float an = atan(q.y, q.x);
			float k = 12.0;
			float a0 = (floor(an / 6.28318 * k) + 0.5) / k * 6.28318;
			vec2 dir = vec2(cos(a0), sin(a0));
			m = max(m, leaf(q, vec2(0.0), dir * rw, 0.055));
			v = max(v, seg(q, vec2(0.0), dir * rw * 0.85, 0.01) * 0.7);
		}
	} else {
		// scale-tree bark: a lattice of diamond leaf cushions, each with its scar
		vec2 q = u * vec2(3.2, 2.2);
		vec2 g = vec2(q.x + q.y, q.x - q.y);
		vec2 f = abs(fract(g) - 0.5);
		float edge = smoothstep(0.08, 0.0, min(f.x, f.y));
		vec2 cell = (floor(g) + 0.5);
		vec2 cc = vec2(cell.x + cell.y, cell.x - cell.y) * 0.5;
		float scar = smoothstep(0.12, 0.05, length((q - cc) * vec2(1.0, 0.6)));
		float shape = 1.0 - smoothstep(0.75, 1.0, length(u * vec2(1.5, 1.0)));
		m = (edge * 0.85 + scar * 0.6 + 0.18) * shape;
		v = scar * shape;
	}
	return vec3(clamp(m, 0.0, 1.0), clamp(v, 0.0, 1.0), up);
}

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
			vec2 u = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y) / (q.z * 0.5);
			vec3 pr = print_at(u, imp2[i].x, imp2[i].y);
			if (pr.x <= 0.0) continue;
			float life = imp2[i].z;
			// dark carbon film, a sheen on it; living: green, its veins lit, a pulse running up them
			vec3 carbon = vec3(0.055, 0.05, 0.045);
			vec3 green = mix(vec3(0.07, 0.2, 0.05), vec3(0.22, 0.46, 0.12), pr.y);
			float pulse = smoothstep(0.0, 0.06, fract(pr.z * 1.4 - t * 0.35)) * (1.0 - smoothstep(0.06, 0.3, fract(pr.z * 1.4 - t * 0.35)));
			vec3 pc = mix(carbon, green, life) + vec3(0.25, 0.7, 0.2) * pulse * pr.y * life * 0.8;
			float pa = pr.x * mix(0.42, 0.62, life);
			col = mix(col, pc, pa / max(a + pa, 1e-4));
			a = max(a, pa);
		}
		a *= smoothstep(0.0, -3.0, sd);
		COLOR = vec4(col, a);
	}
}
