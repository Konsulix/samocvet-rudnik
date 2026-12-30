shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;

// Diffuse spill on the studio's own dark ground. Fixed falloff, no front.
uniform vec3 tint;
uniform vec3 pool;

void fragment() {
	vec2 p = (SCREEN_UV - pool.xy) * vec2(4.6, 5.1);
	ALBEDO = tint * 0.095;
	ALPHA = pool.z * exp2(-dot(p,p));
}
