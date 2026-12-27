shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
// Only depth: the cabinet's own machine is seen through it (LapStudy).
void fragment() {
	ALBEDO = vec3(0.);
	ALPHA = 0.;
}
