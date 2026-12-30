shader_type canvas_item;
render_mode unshaded, blend_add;

// Reflected radiance is applied before the opaque crust and the spray.
// A single, cheap ellipse per pool, bead or moving source.
void fragment() {
	vec2 q = 2.0*UV-1.0;
	float r = max(0.0,1.0-length(q));
	vec3 hue = mix(vec3(1.0,0.194,0.016),vec3(1.0,0.56,0.14),COLOR.g);
	COLOR = vec4(hue,COLOR.a*r*r);
}
