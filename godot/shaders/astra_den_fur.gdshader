shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength;
uniform float jaw;
varying vec3 local;
void vertex(){
	local=VERTEX;
	float lip=smoothstep(0.065,0.21,VERTEX.z)*(1.-smoothstep(-0.034,0.003,VERTEX.y));
	vec2 hinge=vec2(-0.018,0.057);
	float a=lip*jaw*0.38;
	VERTEX.yz=hinge+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.yz-hinge);
}
void fragment(){
	vec3 n=faceforward(NORMAL,-VIEW,NORMAL);
	float edge=pow(clamp(1.-dot(n,VIEW),0.,1.),2.);
	vec3 strands=floor(local*vec3(328.,128.,142.));
	vec3 noise=fract(strands*vec3(0.109,0.091,0.093));
	noise+=dot(noise,noise.yzx+19.19);
	float grain=fract((noise.x+noise.y)*noise.z);
	float rim=clamp(dot(n,vec3(-0.72,0.52,0.29)),0.,1.);
	vec3 amber=vec3(1.,0.33,0.055);
	vec3 coat=vec3(0.012,0.007,0.012)+vec3(0.125,0.032,0.006)*rim*rim*(0.39+0.63*grain);
	coat+=amber*(0.13+0.7*rim)*edge*(0.53+0.53*grain);
	vec3 p=vec3(abs(local.x),local.yz);
	float eye=length((p-vec3(0.105,0.165,0.141))*vec3(1.,1.62,0.48));
	coat+=amber*(2.9*(1.-smoothstep(0.016,0.025,eye))+0.55*(1.-smoothstep(0.02,0.058,eye)));
	float mouth=smoothstep(-0.034,-0.017,local.y)*(1.-smoothstep(-0.01,0.006,local.y));
	coat*=1.-0.74*smoothstep(0.285,0.317,local.z)*smoothstep(0.017,0.039,local.y);
	coat+=vec3(0.136,0.039,0.005)*smoothstep(0.221,0.301,local.z)*(1.-mouth);
	coat=mix(coat,vec3(0.028,0.003,0.008),mouth*smoothstep(0.15,0.213,local.z));
	ALBEDO=coat;
	ALPHA=strength*smoothstep(-0.55,-0.15,local.z)*smoothstep(-0.26,-0.13,local.y);
}
