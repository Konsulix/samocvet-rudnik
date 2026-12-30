shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled,blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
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
	vec3 p=(site-centre)/span;
	vec2 at=window.xy+window.zw*SCREEN_UV;
	float d=excitation(at);
	float facet=dot(face,vec3(0.39,0.61,0.42));
	float zone=max(abs(p.x+0.29*p.y),max(abs(p.z),abs(p.y-0.12)));
	float f=zone*36.+facet*1.45+clock.w*12.;
	float strata=0.5+0.5*sin(f*1.84+0.31*sin(f*4.77));
	float color=0.5+0.5*sin(f+1.3*sin(p.y*8.)+p.x*4.);
	float edge=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),1.8);
	float section=peak((strata-0.64)*5.0);
	float light=lamp.y*smoothstep(-0.02,0.052,d);
	ALBEDO=phosphor(color*0.74+0.16*clock.w);
	ALPHA=(light*(0.068+0.46*strata*strata+0.32*edge+0.28*section)+0.41*peak(d*12.)+flash(at))*(1.-host*0.64);
}
