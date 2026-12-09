// (9.12) A word burnt to ash by Yaga's gaze (CardYaga): it heats — glows orange from inside like iron — then
// crumbles from the top down, charred, an ember edge running down through it; turned back (crumble going to 0) it
// comes back up out of its ashes, its edge glowing. On a Label: COLOR comes in with its glyph already in it.
shader_type canvas_item;
uniform float heat = 0.0;
uniform float crumble = 0.0;
uniform vec2 ty = vec2(0.0, 20.0);   // the text's top and bottom in the label's own points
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
	float fl = 0.85 + 0.15 * sin(now * 19.0 + lp.x * 0.9);
	vec3 hot = mix(c.rgb, mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.85, 0.5), heat * heat) * 1.7 * fl, heat);
	if (crumble > 0.0) {
		float n = yb_n(lp * 0.3) * 0.7 + yb_n(lp * 0.8) * 0.3;
		float fy = mix(ty.x - 4.0, ty.y + 4.0, crumble) + (n - 0.5) * 7.0;
		float gone = 1.0 - smoothstep(fy - 0.6, fy + 0.6, lp.y);
		float edge = smoothstep(fy - 0.8, fy + 0.4, lp.y) * (1.0 - smoothstep(fy + 0.4, fy + 4.5, lp.y));
		// (below the front it is charred, cracks of red in it)
		float cr = smoothstep(0.5, 0.75, yb_n(lp * 0.45 + vec2(0.0, now * 0.6)));
		vec3 charred = mix(vec3(0.07, 0.035, 0.025), vec3(0.75, 0.15, 0.03) * fl, cr * 0.7);
		hot = mix(hot, charred, smoothstep(0.0, 0.15, crumble) * 0.85);
		hot += ember * edge * 2.2 * fl;
		c.a *= 1.0 - gone;
	}
	c.rgb = hot;
	COLOR = c;
}
