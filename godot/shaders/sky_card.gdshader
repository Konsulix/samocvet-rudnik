shader_type canvas_item;
// A mine's picture at the top of its card (MinesSky): the part of it that covers the opening, melting away at its foot into
// the window's own stone.

uniform sampler2D pic : filter_linear_mipmap;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec3 c = texture(pic, part.xy + UV * part.zw).rgb;
	float e = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	c *= 0.72 + 0.28 * e;
	COLOR = vec4(c, COLOR.a * (1.0 - smoothstep(0.42, 0.98, UV.y)));
}
