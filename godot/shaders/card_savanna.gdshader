shader_type canvas_item;
// (12.12) The lion's card (CardRoar): its info panel's slate is a window onto the savanna at sundown — a hot low sun on
// the horizon, the sky from plum above (where the words are) to burning orange, the air over the plain shimmering,
// acacias black against it, and in front dry grass, blade by blade, swaying in waves of wind, its tips caught gold by
// the sun. The roar: its wave goes out from the muzzle and the grass is flattened away from it as it passes, dust thrown
// up off the plain. Lying down: the sun sinks, the sky dims. Everything in the panel's points (size).
#include "res://shaders/opal.gdshaderinc"

uniform vec2 size = vec2(340.0, 200.0);
uniform vec2 wave_at = vec2(-999.0);   // where the roar went out from, panel points
uniform float wave_r = -1.0;           // its front, points from there (< 0: none)
uniform float wave_k = 0.0;            // how much it still presses (dies away)
uniform float dust = 0.0;
uniform float dusk = 0.0;              // it lies down: the sun sinks
uniform float seed = 0.0;

float hsh(float x) { return fract(sin(x * 91.3458 + seed) * 47453.5453); }

// an acacia: a thin crooked trunk, a flat wide crown with a ragged top
float acacia(vec2 p, vec2 base, float h, float w) {
	vec2 q = p - base;
	float trunk = 1.0 - smoothstep(0.6, 1.3, abs(q.x + q.y * 0.18 * sin(base.x)) - h * 0.025 * (1.0 + 0.6 * smoothstep(-h * 0.2, 0.0, q.y)));
	trunk *= step(-h * 0.78, q.y) * step(q.y, 0.0);
	vec2 c = q - vec2(h * 0.05, -h * 0.85);
	float top = fbm(vec3(p.x * 0.09, base.x, 0.0));
	float crown = 1.0 - smoothstep(0.85, 1.0, length(vec2(c.x / w, (c.y + (top - 0.5) * h * 0.18) / (h * 0.16))));
	// (a couple of branches up into the crown)
	float br = 0.0;
	for (int i = 0; i < 2; i++) {
		float sx = (float(i) * 2.0 - 1.0) * w * 0.55;
		vec2 a = vec2(0.0, -h * 0.5);
		vec2 b = vec2(sx, -h * 0.82);
		vec2 pa = q - a, ba = b - a;
		float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		br = max(br, 1.0 - smoothstep(0.5, 1.2, length(pa - ba * t) - h * 0.015));
	}
	return max(max(trunk, crown), br);
}

void fragment() {
	vec2 p = UV * size;
	float t = TIME;
	float hz = size.y * 0.5;                  // the horizon
	vec2 sun = vec2(size.x * 0.73, hz - size.y * (0.08 - 0.12 * dusk));
	float sr = size.y * 0.085;
	// the air over the plain shimmers: the far things wobble
	float heat = exp(-abs(p.y - hz) / (size.y * 0.09));
	vec2 ph = p + vec2(sin(p.y * 0.9 + t * 5.0) * 0.6, sin(p.x * 0.35 + t * 3.0) * 0.45) * heat;
	// the sky: plum overhead, orange to the horizon, gold round the sun
	float sy = clamp(ph.y / hz, 0.0, 1.0);
	vec3 top = vec3(0.13, 0.05, 0.1);
	vec3 mid = vec3(0.48, 0.13, 0.08);
	vec3 low = vec3(0.95, 0.42, 0.11);
	vec3 sky = mix(top, mid, smoothstep(0.0, 0.62, sy));
	sky = mix(sky, low, smoothstep(0.5, 1.0, sy));
	float sd = length(ph - sun);
	sky += vec3(1.0, 0.55, 0.2) * exp(-sd / (size.y * 0.25)) * 0.55;
	// banks of cloud, lit from below
	float cl = fbm(vec3(ph.x * 0.012 + t * 0.01, ph.y * 0.05, seed));
	float band = smoothstep(0.25, 0.55, sy) * (1.0 - smoothstep(0.75, 0.92, sy));
	sky = mix(sky, vec3(0.3, 0.08, 0.1) + vec3(0.8, 0.35, 0.1) * smoothstep(0.55, 0.9, sy), smoothstep(0.56, 0.68, cl) * band * 0.75);
	// the sun: a hot disc, hazy at its foot
	float disc = 1.0 - smoothstep(sr - 0.8, sr + 0.8, sd);
	sky = mix(sky, vec3(1.0, 0.86, 0.55), disc * (0.85 - 0.3 * smoothstep(hz - sr * 0.6, hz, ph.y)));
	sky *= 1.0 - 0.5 * dusk;
	vec3 col = sky;
	// far hills, a low purple ridge
	float ridge = hz - size.y * (0.025 + 0.035 * fbm(vec3(ph.x * 0.015, seed, 1.0)));
	col = mix(col, vec3(0.32, 0.1, 0.12) * (1.0 - 0.4 * dusk), smoothstep(ridge - 0.6, ridge + 0.6, ph.y));
	// the plain
	float gy = clamp((p.y - hz) / (size.y - hz), 0.0, 1.0);
	vec3 plain = mix(vec3(0.42, 0.17, 0.06), vec3(0.1, 0.04, 0.02), smoothstep(0.0, 0.9, gy));
	plain += vec3(0.5, 0.25, 0.06) * exp(-abs(p.x - sun.x) / (size.x * 0.25)) * (1.0 - gy) * 0.5;
	col = mix(col, plain * (1.0 - 0.45 * dusk), smoothstep(hz - 0.4, hz + 0.8, p.y));
	// acacias, black against the light
	float tr = acacia(ph, vec2(size.x * 0.13, hz + 3.0), size.y * 0.27, size.y * 0.16);
	tr = max(tr, acacia(ph, vec2(size.x * 0.9, hz + 1.0), size.y * 0.2, size.y * 0.1));
	tr = max(tr, acacia(ph, vec2(size.x * 0.5, hz + 0.5), size.y * 0.09, size.y * 0.05) * 0.8);
	col = mix(col, vec3(0.06, 0.02, 0.025), tr);
	// dust off the plain after the roar
	if (dust > 0.001) {
		float dn = fbm(vec3(p.x * 0.03 - t * 0.4 * sign(p.x - wave_at.x), p.y * 0.05 + t * 0.6, seed + 3.0));
		float dz = smoothstep(hz - size.y * 0.25, hz + size.y * 0.2, p.y);
		col = mix(col, vec3(0.75, 0.42, 0.18), smoothstep(0.3, 0.75, dn) * dz * dust * 1.0);
	}
	// the grass: blades in three rows, each rooted below the panel, leaning with the wind; the roar flattens them
	float gtop = hz + size.y * 0.02;
	if (p.y > gtop - size.y * 0.25) {
		for (int L = 0; L < 3; L++) {
			float fl = float(L);
			float cw = 2.6 - fl * 0.5;                    // blade spacing, points
			float hb = size.y * (0.26 + 0.14 * fl);         // how tall, nearer rows taller
			float root = size.y + 2.0;
			float rk = 0.55 + 0.25 * fl;
			vec3 dark = vec3(0.07, 0.03, 0.015) * (1.25 - 0.3 * fl);
			float ci = floor(p.x / cw);
			for (int k = -5; k <= 5; k++) {
				float cell = ci + float(k);
				float r1 = hsh(cell * 1.7 + fl * 31.0);
				float r2 = hsh(cell * 2.3 + fl * 17.0 + 5.0);
				float bx = (cell + r1) * cw;
				float bh = hb * (0.45 + 0.75 * r2);
				float yr = (root - p.y) / bh;
				if (yr < 0.0 || yr > 1.0) continue;
				// the wind: waves running across, gusts
				float wind = sin(bx * 0.045 - t * 1.6 + fl) * 0.55 + sin(bx * 0.013 - t * 0.7 + seed) * 0.6 + sin(bx * 0.11 - t * 2.3) * 0.18;
				float lean = wind * 4.5 * rk + (r1 - 0.5) * 5.0;
				// the roar: pressed flat away from the muzzle as its front passes, a while after
				if (wave_r >= 0.0) {
					float dd = distance(vec2(bx, root - bh * 0.5), wave_at);
					float press = exp(-pow((dd - wave_r) / 34.0, 2.0)) + smoothstep(dd + 10.0, dd - 30.0, wave_r) * 0.45;
					lean += sign(bx - wave_at.x + 0.01) * press * wave_k * bh * 1.1;
				}
				float ex = bx + lean * yr * yr;
				float w = (1.0 - yr) * (0.75 + 0.35 * r2) + 0.15;
				float on = 1.0 - smoothstep(w - 0.45, w + 0.45, abs(p.x - ex));
				if (on <= 0.0) continue;
				// the tips catch the sun
				float lit = smoothstep(0.3, 1.0, yr) * (0.35 + 0.65 * exp(-abs(bx - sun.x) / (size.x * 0.4))) * (1.0 - 0.6 * dusk);
				vec3 bc = mix(dark, vec3(0.95, 0.6, 0.22), lit * (0.55 + 0.45 * r1) * (0.75 + 0.25 * fl));
				col = mix(col, bc, on);
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
