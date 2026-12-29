shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"
varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

void fragment() {
	if (UV.x < 1.5) {
		float d = brass(sheet)-2.5;
		float t = (sheet.y+sheet.x*0.63)*0.024-clock.x*0.91;
		float gild = 0.4+0.33*sin(t+0.6*sin(t*1.2));
		float stroke = peak((abs(d)-2.0)*1.13)+0.41*peak(d*0.54);
		float grain = 0.55+0.45*hash21(floor(sheet*1.57));
		float swell = wax(sheet)+0.83*peak((laying()*1.23-sheet.y/frame.y-0.1)*12.4);
		float light = (gild+1.11*swell)*(stroke*grain+0.16*peak(d*0.069));
		COLOR = vec4(leaf(0.66+0.28*swell),light*smoothstep(0.12,0.94,clock.x));
	} else {
		vec2 q = abs(UV-vec2(2.5,0.5))*2.0;
		float glint = peak(length(q))+1.08*peak(q.x*4.7+q.y*2.1);
		COLOR = vec4(1.0,0.73,0.17,glint*data.a);
	}
}
