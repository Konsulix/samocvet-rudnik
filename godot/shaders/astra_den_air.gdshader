shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
uniform float wake;
float fault(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),u.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),u.x),u.y);
}
void fragment(){
	vec2 p=SCREEN_UV;
	float rock=fault(p*vec2(12.,7.))+0.46*fault(38.*p)+0.22*fault(143.*p);
	float r=length((p-vec2(0.4,0.45))*vec2(0.94,1.2));
	float veil=smoothstep(0.33,0.46,r+0.14*(rock-0.8));
	float glow=0.76+0.14*sin(clock.x*9.)+0.1*sin(clock.x*17.);
	vec3 cave=vec3(0.006,0.012,0.028)*(1.-veil);
	cave+=vec3(0.59,0.13,0.022)*glow*(0.52+wake)*rock*rock*(0.56*peak((r-0.39)*4.4)*veil+0.17*p.y);
	cave+=vec3(0.33,0.056,0.01)*wake*peak(1.94*length(p-vec2(0.25,0.35)));
	ALBEDO=cave*(0.11+0.89*smoothstep(0.02,0.24,p.y));
	ALPHA=smoothstep(0.,0.38,clock.x);
}
