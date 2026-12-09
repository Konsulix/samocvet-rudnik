// (9.12) A word burning under Yaga's gaze (CardYaga): it chars from where the gaze falls, an ember edge eats into
// it, and it is gone; turned back (rad shrinking), it comes back out of the ashes, its edge glowing as it does.
// On a Label: COLOR comes in with its glyph already in it.
shader_type canvas_item;
uniform vec2 at = vec2(0.0);       // the burn's middle, in the label's own points
uniform float rad = 0.0;           // what is burnt away round it
uniform float edge = 9.0;
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.1);
uniform float now = 0.0;
varying vec2 lp;

float yb_h(ivec2 i) {
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float yb_n(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(yb_h(i), yb_h(i + ivec2(1, 0)), f.x), mix(yb_h(i + ivec2(0, 1)), yb_h(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	if (rad > 0.01) {
		float n = yb_n(lp * 0.16) * 0.6 + yb_n(lp * 0.55) * 0.4;
		float d = length(lp - at) + (n - 0.5) * 16.0;
		float gone = 1.0 - smoothstep(rad - 1.2, rad + 1.2, d);
		float charred = 1.0 - smoothstep(rad, rad + edge * 2.4, d);
		float glow = smoothstep(rad - 2.5, rad + 0.5, d) * (1.0 - smoothstep(rad + 0.5, rad + edge, d));
		c.rgb = mix(c.rgb, vec3(0.07, 0.045, 0.03), charred * 0.92);
		c.rgb += ember * glow * (1.6 + 0.5 * sin(now * 17.0 + lp.x * 0.7));
		c.a *= 1.0 - gone;
	}
	COLOR = c;
}
