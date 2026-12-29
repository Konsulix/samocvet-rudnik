shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
varying vec2 sheet;
varying vec4 data;
void vertex(){ sheet=VERTEX; data=COLOR; }
uniform float lift;
void fragment(){
	if(UV.x<1.5){
		float d=brass(sheet)-2.5;
		float y=sheet.y/frame.y;
		float h=peak((fract(y+clock.x*0.39)-0.5)*3.5);
		COLOR=vec4(0.26,0.91,1.,lift*(0.39+h)*(peak(d*0.3)+0.27*peak(d*0.068)));
	}else if(UV.x<3.5){
		vec2 q=UV-vec2(2.5,0.5);
		COLOR=vec4(1.,0.75,0.38,data.a*peak(q.x*3.)*(peak(q.y*3.)+0.75*peak(q.y*14.)));
	}else if(UV.x<5.5){
		float d=length(sheet-contact.xy)-clock.z*305.;
		float edge=min(min(sheet.x,frame.x-sheet.x),min(sheet.y-48.,frame.z-sheet.y));
		COLOR=vec4(0.46,0.94,1.,data.a*smoothstep(0.,8.,edge)*(peak(d*0.42)+0.4*peak(d*0.054)));
	}else{
		float x=UV.x-6.;
		float k=floor(clock.x*16.);
		float h=x*9.;
		float n=mix(hash21(vec2(floor(h),k)),hash21(vec2(floor(h)+1.,k)),fract(h));
		float d=(UV.y-0.5)-(n-0.5)*0.52*sin(x*PI);
		COLOR=vec4(0.47,0.88,1.,data.a*(peak(10.*d)+0.37*peak(2.*d)));
	}
}
