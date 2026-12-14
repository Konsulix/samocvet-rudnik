shader_type spatial;
render_mode unshaded, shadows_disabled;
// (14.12) the lurker's eyes on its card (CardLurker): two embers on its head of light
uniform vec3 col : source_color = vec3(0.95, 0.85, 0.25);
void fragment() {
	ALBEDO = col;
}
