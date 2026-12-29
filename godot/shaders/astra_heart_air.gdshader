shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
uniform vec4 star;
const vec3 rose=vec3(1.,0.063,0.127);

void fragment(){
	vec2 p=SCREEN_UV;
	vec2 q=(p-0.5)*vec2(0.82,1.);
	float r=length(q);
	float a=atan(q.y,q.x+0.00001);
	float dust=hash21(floor(vec2(r*218.,a*69.)));
	float wave=sin(a*2.+r*13.-clock.x*0.46)+0.29*sin(r*43.+a*5.-clock.x*0.68);
	vec3 sky=mix(vec3(0.006,0.003,0.024),vec3(0.31,0.012,0.125),peak(r*1.58));
	sky+=vec3(0.29,0.027,0.18)*(0.28+0.78*dust)*peak(0.66*wave)*peak((r-0.27)*3.2);
	for(int i=0;i<2;i++){
		vec2 u=q*(46.+18.*float(i));
		float seed=hash21(floor(u));
		vec2 pos=fract(u)-vec2(seed,fract(63.*seed));
		float s=peak(length(pos)*(4.7+float(i)*3.));
		sky+=mix(vec3(0.49,0.72,1.),vec3(1.,0.61,0.21),seed)*s*step(0.78,seed)*(0.63+0.36*sin(seed*54.+clock.x*3.));
	}
	float front=r-0.62*star.w;
	sky+=rose*(0.39*peak(front*20.)+0.13*peak(front*5.))*(1.+contact.z);
	ALBEDO=sky*smoothstep(0.0,0.18,p.y);
	ALPHA=smoothstep(0.,0.47,clock.x);
}
