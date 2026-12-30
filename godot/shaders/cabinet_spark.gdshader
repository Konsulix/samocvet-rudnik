shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A spark thrown up by the fire: a round ember, white-hot, then red.
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s,INV_VIEW_MATRIX[1]*s,INV_VIEW_MATRIX[2]*s,MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float q = max(0.,1.-dot(p,p));
	ALBEDO = mix(vec3(1.,.20,.02),vec3(1.,.72,.30),q*COLOR.a)*q*q*COLOR.a*1.6;
}
