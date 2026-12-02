shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// A kitsune's tail of cold fire (SpecBeastFx.Wisps): a ribbon from the back of the fox's head of light to its tip.
// UV.x across it, UV.y along (0 where it leaves the head, 1 the tip).
// (2.12, by the user's picture of a fire fox: it was a soft blue smear) a drawn flame, not a glow: a clear outline
// with tongues peeling off its edge and running to the tip, each side in its own step, and three flat layers of
// colour inside one another — deep at the edge, the fire's own colour, a pale heart. Laid over what is behind it,
// not added: nine of them one over another stay nine tails, not a white cloud.

uniform vec3 col = vec3(0.1, 0.5, 1.0);
uniform float k = 1.0;               // how much of it there is (it grows out, and draws back)
uniform float seed = 0.0;

float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}

// how far out the flame reaches on one side at v: tongues, each swelling out and cut off sharp on its tip side,
// running toward the tail's tip
// (2.12: straight across the tail they were a saw's teeth, «shards of ice» — swept back now: the further out, the
// further toward the tip, so each tongue leans along the tail and hooks to a point, as a flame's does; few and big)
float reach(float v, float ax, float side) {
	float run = v * 3.1 - ax * 1.5 - TIME * 0.8 + seed + side * 0.43;
	float i = floor(run);
	float f = run - i;
	float big = 0.5 + 0.5 * h2(vec2(i, side + seed));
	// a tongue: a long swell from its root, rounding over and falling away to the next
	float lick = pow(f, 1.25) * (1.0 - smoothstep(0.8, 1.0, f)) * big;
	float sway = (vn(vec2(v * 2.2 - TIME * 0.6, side * 5.0 + seed)) - 0.5) * 0.3;
	return 0.5 + 0.5 * lick + sway;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y;
	float side = x < 0.0 ? 0.0 : 1.0;
	float ax = abs(x);
	float r = reach(v, ax, side);
	// it grows out from the head: only so much of its length is there yet
	float grown = step(v, k * 1.1);
	// the tip: the layers close to a point, the pale heart first
	float close = 1.0 - smoothstep(0.72, 1.0, v);
	float base = smoothstep(0.0, 0.07, v);
	float aa = fwidth(ax) * 1.5 + 0.01;
	float outer = (1.0 - smoothstep(r * close - aa, r * close + aa, ax)) * base;
	float mid = 1.0 - smoothstep(r * 0.6 * close - 0.08 - aa, r * 0.6 * close - 0.08 + aa, ax + (vn(vec2(x * 3.0, v * 9.0 - TIME * 2.0 + seed)) - 0.5) * 0.12);
	float heart = 1.0 - smoothstep(r * 0.24 * close - 0.08 - aa, r * 0.24 * close - 0.08 + aa, ax + (vn(vec2(x * 4.0, v * 12.0 - TIME * 3.0 + seed)) - 0.5) * 0.1);
	// (kept under white: the studio's glow blew the pale heart out into a blaze)
	vec3 deep = col * col * 0.5 + vec3(0.01, 0.0, 0.06);
	vec3 pale = mix(col, vec3(1.0), 0.45) * 0.85;
	vec3 c = mix(deep, col * 0.8, mid);
	c = mix(c, pale, heart);
	ALBEDO = c;
	ALPHA = outer * grown * smoothstep(0.0, 0.2, k) * 0.94;
}
