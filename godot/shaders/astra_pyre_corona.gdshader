shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float stroke;
uniform vec2 size = vec2(460.,700.);
uniform float y0 = -90.;
uniform float rim = 405.;
uniform sampler3D coals : filter_linear, repeat_enable;

void fragment() {
	vec4 c = COLOR;
	float y = UV.y*size.y+y0;
	float title = exp(-pow(abs(y-35.)*.026,2.));
	float stats = exp(-pow(abs(y-rim-34.)*.022,2.));
	vec2 du = TEXTURE_PIXEL_SIZE*vec2(4.,3.);
	vec3 halo = texture(TEXTURE,UV+du).rgb+texture(TEXTURE,UV-du).rgb;
	du.x = -du.x;
	halo += texture(TEXTURE,UV+du).rgb+texture(TEXTURE,UV-du).rgb;
	vec3 heat = max(vec3(.0),halo*.25-c.rgb)*vec3(.31,.18,.1);
	// Convection at a hot edge. No moving overlay on the intact webs.
	if (c.a<.96 && stroke<2.44) {
		vec4 below = texture(TEXTURE,UV+vec2(.0,12.)/size);
		if (max(halo.r,below.r)>.16) {
			vec2 a = UV*size*vec2(.033,.016);
			vec2 wind = texture(coals,vec3(a.x,a.y+stroke*1.6,.6*stroke)).rg;
			vec2 motion = vec2(9.*(wind.r-.5),4.+13.*wind.g*wind.g);
			vec3 lick = texture(TEXTURE,UV+motion/size).rgb;
			heat += vec3(.79,.24,.036)*lick.r*smoothstep(.22,.85,wind.g+.18*below.g)*(1.-c.a);
		}
	}
	vec3 hot = (heat+c.rgb)*(1.-.56*title-.68*stats);
	float fade = smoothstep(.0,.13,stroke)*(1.-smoothstep(2.84,3.25,stroke));
	COLOR = vec4(hot,c.a)*fade;
}
