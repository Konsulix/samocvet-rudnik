shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float edge=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),1.8);
	float grain=fract(52.982*fract(dot(floor(local.xy*vec2(122.,45.)+local.z*71.),vec2(0.067,0.0058))));
	float rim=clamp(dot(NORMAL,vec3(-0.72,0.55,0.29)),0.,1.);
	vec3 amber=vec3(1.,0.33,0.055);
	vec3 coat=COLOR.rgb*(0.31+1.32*rim)*(0.59+0.63*grain);
	coat+=amber*(0.32+0.47*rim)*edge*(0.28+0.94*grain);
	if(COLOR.r>0.96 && COLOR.b<0.21) coat+=2.6*amber;
	ALBEDO=coat;
	ALPHA=strength;
}
