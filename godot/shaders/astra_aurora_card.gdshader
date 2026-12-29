shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"
varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

void fragment() {
	if (UV.x < 1.5) {
		float d = brass(sheet)-2.5;
		float delta = 0.016*sheet.x+0.011*sheet.y - clock.x*0.71;
		float flow = 0.42+0.42*cos(2.4*delta+1.2*sin(2.0*delta));
		vec3 hue = ion(0.52+0.49*sin(delta));
		float edge = 0.6*peak((abs(d)-2.0)*0.72)+0.27*peak(d*0.4)+0.2*peak(d*0.053);
		COLOR = vec4(hue,edge*(flow+0.085+arc(sheet))*breath()*smoothstep(0.18,1.3,clock.x));
	} else {
		vec2 uv = abs((UV-vec2(2.5,0.5))*2.0);
		float light = peak(length(uv)*1.5)+peak(uv.x*9.5+uv.y)+peak(uv.y*13.0+uv.x);
		COLOR = vec4(0.67,1.0,0.95,light*data.a);
	}
}
