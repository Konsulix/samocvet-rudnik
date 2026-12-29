shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
varying vec2 sheet;
varying vec4 data;
void vertex(){ sheet=VERTEX; data=COLOR; }
uniform float wake;
void fragment(){
	vec3 fire=vec3(1.,0.38,0.056);
	if(UV.x<1.5){
		float d=brass(sheet)-2.5;
		COLOR=vec4(fire,(0.32+wake*0.6)*(0.79+0.21*sin(sheet.y*0.053-clock.x*5.))*(peak(d*0.31)+0.28*peak(d*0.07)));
	}else if(UV.x<3.5){
		vec2 p=sheet-contact.xy;
		float y=p.y-p.x*0.5;
		float x=p.x+p.y*0.58+0.00072*y*y;
		float finger=clamp(round(x/16.),-1.,2.);
		float cut=abs(x-16.*finger+1.6*hash21(floor(sheet*0.48)));
		float m=envelope(y+finger*7.,-103.,-42.,85.,134.)*smoothstep(y,y+23.,clock.z*840.-95.);
		COLOR=vec4(mix(fire,vec3(1.,0.93,0.6),peak(cut*0.28)),m*contact.z*(peak(cut*0.19)+0.64*peak(cut*0.061)));
	}else{
		COLOR=vec4(fire,data.a*peak(length(UV-vec2(4.5,0.5))*2.));
	}
}
