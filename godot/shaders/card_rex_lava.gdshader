// The lava in the piece the tyrannosaur bit out of the card's panel (CardRex): a thick liquid filling the bite from
// its bottom — a swollen, slowly heaving surface with a bright skin; molten inside, drifting; then it sets, plate by
// plate from the bite's edge inward: dark crust, the seams between the plates still glowing, narrowing, going red and
// out; at the last the crust is the panel's slate, and it fades (`gone`).
// The bite is CardRex._bite's: a strip from `top` down to the centre line, and under it an arc scalloped by the teeth.
shader_type canvas_item;

uniform vec2 card = vec2(360.0, 640.0);
uniform vec2 c = vec2(180.0, 400.0);     // the middle of the bite's top line (the panel's top edge)
uniform float hw = 82.0;
uniform float deep = 62.0;
uniform float top = 394.0;               // how high the lava may stand
uniform float level = 0.0;               // 0 the bite's bottom .. 1 full
uniform float cool = 0.0;                // 0 molten .. 1 set and cold
uniform float gone = 1.0;
uniform float now = 0.0;

float h21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.y);
}

vec2 h22(vec2 p) {
	return vec2(h21(p), h21(p + 17.31));
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm2(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 + 9.1) * 0.15;
}

// the plates: x — how far to the nearest seam, y — the plate's own number
vec2 plates(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = h22(i + g) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h21(i + g + 5.5);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

vec3 heat_col(float t) {
	vec3 col = mix(vec3(0.16, 0.012, 0.004), vec3(0.72, 0.07, 0.008), smoothstep(0.0, 0.3, t));
	col = mix(col, vec3(1.0, 0.36, 0.03), smoothstep(0.28, 0.62, t));
	col = mix(col, vec3(1.0, 0.8, 0.36), smoothstep(0.66, 1.0, t));
	return col;
}

void fragment() {
	vec2 p = UV * card;
	vec2 d = p - c;
	// inside the bite: how far in from its edge (0 at it)
	float inside;
	if (d.y < 0.0) {
		inside = min(hw * 0.86 - abs(d.x), 40.0) / hw;
	} else {
		float a = atan(d.y / deep, d.x / hw);
		float r = 0.84 + 0.18 * abs(sin(a * 5.0)) + 0.03 * sin(a * 23.0 + 1.3);
		inside = r - length(vec2(d.x / hw, d.y / deep));
	}
	if (inside <= 0.0 || level <= 0.0 || gone <= 0.0) discard;
	// its surface: swollen in the middle, heaving slowly; flat when it is full and setting
	float f = clamp((d.x + hw) / (2.0 * hw), 0.0, 1.0);
	float live = (1.0 - level) + 0.12 * (1.0 - cool);
	float bot = c.y + deep * 1.02;
	float ys = mix(bot, top, level) - sin(f * 3.14159) * 5.0 * live
		+ (sin(f * 9.0 + now * 1.6) * 2.2 + sin(f * 17.0 - now * 1.1) * 1.1) * live;
	ys = max(ys, top);
	float under = p.y - ys;
	if (under < 0.0) discard;
	// it drifts as it rises: slow, turning on itself
	vec2 q = p / 15.0;
	q += vec2(fbm2(q * 0.7 + vec2(0.0, now * 0.07)), fbm2(q * 0.7 + vec2(5.0, -now * 0.05))) * 1.4;
	q.y += now * 0.12 * (1.0 - cool) + level * 1.6;
	vec2 pl = plates(q);
	float seam = pl.x;
	// each plate sets in its own time, the ones by the bite's edge first
	float edge_first = 1.0 - smoothstep(0.0, 0.35, inside);
	float set_k = smoothstep(0.0, 0.3, cool * 1.75 - pl.y * 0.55 + edge_first * 0.3 - 0.12);
	// molten: bright, mottled, a brighter skin just under the surface; dark rafts of scum riding in it
	float churn = fbm2(q * 1.3 + vec2(now * 0.1, 0.0));
	float raft = smoothstep(0.56, 0.72, fbm2(q * 0.55 + vec2(3.0, now * 0.04)));
	float skin = exp(-under / 4.0);
	float molten = clamp(0.5 + 0.4 * churn - 0.42 * raft + 0.55 * skin + 0.12 * sin(now * 2.3 + q.x), 0.0, 1.0);
	// set: a dark plate, hot only at its seams — wide at first, drawing in, going red, going out
	float w = mix(0.3, 0.035, smoothstep(0.1, 0.8, cool));
	float glow = (1.0 - smoothstep(0.0, w, seam)) * (1.0 - smoothstep(0.55, 1.0, cool));
	float crusted = glow * mix(0.95, 0.4, smoothstep(0.2, 0.9, cool));
	float t = mix(molten, crusted, set_k);
	vec3 col = heat_col(t);
	// the crust itself: rough, near black; then the panel's own slate
	float grain = fbm2(p / 3.0);
	vec3 crust = mix(vec3(0.05, 0.036, 0.032), vec3(0.11, 0.112, 0.125), smoothstep(0.7, 1.0, cool)) * (0.75 + 0.5 * grain);
	// (a plate stands a little proud: lit along its upper-left, dark in the seam once it is cold)
	crust *= 0.8 + 0.35 * smoothstep(0.0, 0.25, seam);
	col = mix(col, crust, set_k * (1.0 - glow));
	// the cut edge of the slate throws a shadow on it
	col *= 0.55 + 0.45 * smoothstep(0.0, 0.1, inside);
	COLOR = vec4(col, gone * smoothstep(0.0, 1.5, under));
}
