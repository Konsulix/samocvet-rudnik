shader_type canvas_item;
// (11.12) The phoenix's card (CardPhoenix): ash on the info panel's slate (over the slate, under the words) — little
// heaps where the ember feathers burned out, and over the whole panel when the skull lies charred, embers winking
// in it; a finger blows it off in a swathe; at the rebirth it lifts away, thinning, the slate clean again.
uniform vec2 size = vec2(300.0, 200.0);
uniform float ash = 0.0;          // the whole panel under ash
uniform float rise = 0.0;         // lifting away (0 .. 1)
uniform float now = 0.0;
uniform vec4 spots[12];           // x, y, radius, how much (a burnt-out feather's heap)
uniform vec4 blown[16];           // where a finger blew it off: x, y, radius, when
uniform float ember = 0.0;        // embers winking in it

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1) * 0.3 + vn(p * 4.3) * 0.15; }

void fragment() {
	vec2 p = UV * size;
	float n = fbm(p * 0.06);
	// the panel's ash: patchy, thicker in drifts
	float cov = smoothstep(1.0 - ash * 1.2, 1.35 - ash * 1.2, n + 0.15 * vn(p * 0.3));
	// the heaps of burnt feathers
	for (int i = 0; i < 12; i++) {
		vec4 s = spots[i];
		if (s.w <= 0.0) continue;
		float d = length(p - s.xy) / s.z;
		cov = max(cov, (1.0 - smoothstep(0.35 + 0.4 * vn(p * 0.4 + float(i)), 1.0, d)) * s.w);
	}
	// blown off by a finger
	for (int i = 0; i < 16; i++) {
		vec4 b = blown[i];
		if (b.w < 0.0) continue;
		float d = length(p - b.xy) / b.z;
		cov *= smoothstep(0.55, 1.0 + 0.3 * vn(p * 0.3), d);
	}
	// lifting away at the rebirth, in drifts, from the top of the panel down
	float lift = smoothstep(0.0, 1.0, rise * 1.6 - (1.0 - UV.y) * 0.5 - n * 0.3);
	cov *= 1.0 - lift;
	// grey flakes, lighter and darker, fine grain
	float g = vn(p * 1.3) * 0.5 + vn(p * 3.7) * 0.5;
	vec3 c = mix(vec3(0.3, 0.29, 0.28), vec3(0.45, 0.44, 0.42), g);
	// embers winking in it
	float ec = step(0.975, h2(floor(p / 2.5))) * (0.5 + 0.5 * sin(now * (3.0 + 4.0 * h2(floor(p / 2.5) + 3.1)) + h2(floor(p / 2.5)) * 6.28));
	c = mix(c, vec3(1.0, 0.45, 0.1), ec * ember * cov);
	COLOR = vec4(c, cov * 0.72);
}
