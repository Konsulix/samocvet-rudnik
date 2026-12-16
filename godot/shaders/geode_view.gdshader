shader_type canvas_item;
// The 3D geode's picture (GeodeOpen): it fades out toward its square's edge, so a chunk flying out never meets a straight cut.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= smoothstep(0.5, 0.38, length(UV - 0.5));
	COLOR = c * COLOR;
}
