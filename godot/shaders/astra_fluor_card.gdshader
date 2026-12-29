shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
varying vec2 sheet;
varying vec4 data;
void vertex(){ sheet=VERTEX; data=COLOR; }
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
	vec3 tint=phosphor(0.5+0.5*sin(sheet.y*0.028+sheet.x*0.016-clock.x*1.5));
	if(UV.x<1.5){
		float d=brass(sheet)-2.5;
		COLOR=vec4(tint,(lamp.y+flash(sheet))*(peak(d*0.31)+0.41*peak(d*0.073)));
	}else if(UV.x<3.5){
		float y=UV.y-0.5;
		float gate=envelope(sheet.y,54.,65.,frame.z-10.,frame.z)*envelope(sheet.x,5.,24.,frame.x-24.,frame.x-5.);
		COLOR=vec4(0.49,0.38,1.,gate*(peak(y*28.)+0.43*peak(y*3.)));
	}else{
		vec2 q=UV-vec2(4.5,0.5);
		COLOR=vec4(tint,data.a*(peak(17.*q.x)*peak(2.*q.y)+peak(17.*q.y)*peak(2.*q.x)+peak(2.*length(q))));
	}
}
