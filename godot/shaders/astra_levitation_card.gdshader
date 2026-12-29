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
	}else{
		vec2 q=UV-vec2(2.5,0.5);
		COLOR=vec4(1.,0.75,0.38,data.a*peak(q.x*3.)*(peak(q.y*3.)+0.75*peak(q.y*14.)));
	}
}
