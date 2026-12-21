shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
varying vec2 pane;

void vertex() {
	pane = VERTEX.xy - vec2(.84,.5);
}

void fragment() {
	// Occluded by the stone reveal and the two depths of leadwork.
	vec2 p = pane;
	float veil = texture(cloud, p*1.72).r;
	float cloudlet = texture(cloud, p*.84+vec2(.52,.61)).g;
	float haze = exp(-2.2*length(p-vec2(.04,.04)));
	float light = (.26+veil*cloudlet*4.45)*haze;
	ALBEDO = vec3(.001,.009,.019) + vec3(.056,.41,.62)*light;
}
