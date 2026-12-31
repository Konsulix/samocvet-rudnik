shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float stroke;
uniform vec2 size = vec2(446.,892.);
uniform float y0 = -150.;
uniform float rim = 405.;
uniform sampler3D coals : filter_linear, repeat_enable;

void fragment() {
	vec4 c = COLOR;
	float y = UV.y*size.y+y0;
	float title = exp(-pow(abs(y-35.)*.026,2.));
	float stats = exp(-pow(abs(y-rim-35.)*.022,2.));
	float badges = smoothstep(13.,61.,y-rim)*(1.-smoothstep(102.,156.,y-rim));
	vec2 du = TEXTURE_PIXEL_SIZE*vec2(4.,3.);
	vec3 halo = texture(TEXTURE,UV+du).rgb+texture(TEXTURE,UV-du).rgb;
	du.x = -du.x;
	halo += texture(TEXTURE,UV+du).rgb+texture(TEXTURE,UV-du).rgb;
	vec3 heat = max(vec3(.0),halo*.25-c.rgb)*vec3(.31,.18,.1);
	// Convection at a hot edge. No moving overlay on the intact webs.
	if (c.a<.96 && stroke<2.44) {
		vec4 below = texture(TEXTURE,UV+vec2(.0,14.)/size);
		if (max(halo.r,below.r)>.16) {
			vec2 a = UV*size*vec2(.033,.016);
			vec2 wind = texture(coals,vec3(a.x,a.y+stroke*1.6,.6*stroke)).rg;
			vec2 motion = vec2(14.*(wind.r-.5),3.+23.*wind.g*wind.g);
			vec3 lick = texture(TEXTURE,UV+motion/size).rgb;
			heat += vec3(.92,.258,.026)*lick.r*smoothstep(.18,.83,wind.g+.27*below.g)*(1.-c.a);
		}
	}
	vec3 hot = (heat+c.rgb)*(1.-.60*title-max(.76*stats,.64*badges));
	float fade = smoothstep(.0,.13,stroke)*(1.-smoothstep(2.84,3.25,stroke));
	vec2 edge = min(UV,vec2(1.)-UV)*size;
	COLOR = vec4(hot,c.a)*fade*smoothstep(0.,21.,min(edge.x,edge.y));
}
