shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
varying vec2 sheet;
varying vec4 data;
void vertex(){ sheet=VERTEX; data=COLOR; }
uniform vec4 star;
const vec3 rose=vec3(1.,0.063,0.127);

void fragment(){
	if(UV.x<1.5){
		float d=brass(sheet)-2.5;
		float delta=length(sheet-star.xy)-star.w*465.;
		COLOR=vec4(1.,0.21,0.14,(peak(d*0.35)+0.41*peak(d*0.07))*(0.31+star.z+1.6*peak(delta*0.012)));
	}else if(UV.x<3.5){
		vec2 q=2.*(UV-vec2(2.5,0.5));
		float r=length(q);
		float a=atan(q.y,q.x+0.00001);
		float rays=peak(sin(4.*a)*12.*r)*peak(r)*(1.2+0.8*cos(4.*a));
		vec3 hue=mix(rose,vec3(1.,0.79,0.32),peak(r*4.)+0.54*rays);
		float jets=peak(q.x*63.)*peak(q.y)+peak(q.y*49.)*peak(q.x);
		float plasma=peak((r-0.177-0.018*sin(9.*a+clock.x*5.))*18.);
		float fade=envelope(sheet.y,55.,64.,frame.z-10.,frame.z)*envelope(sheet.x,5.,24.,frame.x-24.,frame.x-5.);
		COLOR=vec4(hue,fade*(0.59+star.z+contact.z)*(peak(r*1.24)+2.8*peak(r*6.)+rays+1.86*jets+plasma*(star.z+contact.z)*0.68));
	}else{
		vec2 q=UV-vec2(4.5,0.5);
		COLOR=vec4(1.,0.68,0.24,data.a*peak(q.x*2.)*peak(q.y*2.));
	}
}
