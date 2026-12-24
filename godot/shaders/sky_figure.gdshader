shader_type canvas_item;
render_mode blend_premul_alpha;
// A keeper drawn on the Mines tab's sky (MinesSky): light out of the sky, not a picture laid on it. The gold is added, and
// just under it the sky is held back a little, or over the blue haze the gold would turn white.

void fragment() {
	COLOR = vec4(COLOR.rgb * COLOR.a, COLOR.a * 0.62);
}
