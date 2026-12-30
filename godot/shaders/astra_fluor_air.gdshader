shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
uniform vec2 lamp;
vec3 phosphor(float hue){
	vec3 green=vec3(0.045,1.0,0.59);
	vec3 violet=vec3(0.35,0.074,1.);
	return mix(mix(green,violet,smoothstep(0.14,0.49,hue)),vec3(1.,0.055,0.43),smoothstep(0.56,0.89,hue));
}
float excitation(vec2 p){
	return lamp.x-(p.y-(p.x-0.5*frame.x)*0.186)/frame.z;
}
float flash(vec2 p){
	float d=length(p-contact.xy)-clock.z*275.;
	return contact.z*(peak(d*0.018)+0.4*peak(d*0.064));
}
void fragment(){
	vec2 p=SCREEN_UV;
	float d=excitation(window.xy+p*window.zw);
	float uv=lamp.y*smoothstep(-0.02,0.05,d);
	vec3 sky=mix(vec3(0.011,0.013,0.05),vec3(0.14,0.027,0.35),peak(length(p-0.5)*1.6));
	vec2 q=(p-0.5)*vec2(0.81,1.);
	float a=atan(q.y,q.x+0.00001);
	float cut=abs(fract(a*12./TAU+0.5)-0.5);
	float r=length(q)*cos(cut*TAU/12.);
	float band=fract(r*8.+clock.x*0.15);
	float glow=peak((band-0.5)*11.)+peak((band-0.5)*2.)*0.24;
	sky+=phosphor(0.5+0.5*sin(a*3.+clock.x))*(glow*0.083+0.037*peak(9.*cut))*uv;
	sky+=vec3(0.28,0.054,0.94)*peak(6.*d);
	ALBEDO=sky*smoothstep(0.01,0.22,p.y)*(0.4+0.6*smoothstep(0.08,0.23,p.y));
	ALPHA=smoothstep(0.,0.47,clock.x);
}
