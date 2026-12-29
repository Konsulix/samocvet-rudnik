shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/cinder.gdshaderinc"
varying vec2 sheet;
varying vec4 data;

void vertex() {
	sheet = VERTEX;
	data = COLOR;
}

void fragment() {
	if (UV.x < 1.5) {
		float d = brass(sheet)-2.5;
		vec2 wind = sheet*vec2(0.037,0.025)+vec2(0.0,clock.x*1.1);
		float flame = turbulence(wind+turbulence(wind*1.85));
		float energy = flame*0.89+0.25*phoenix()+0.42*spark_wave(sheet);
		float band = 0.76*peak((abs(d)-2.0)*0.66)+0.36*peak(d*0.4)+0.23*peak(d*0.067);
		float front = edge_of_fire(sheet);
		float light = band*energy*0.63*smoothstep(0.07,0.94,clock.x)*smoothstep(-2.0,26.0,front);
		vec3 hue = hearth(energy)*light+fringe(front)*peak(d*0.079);
		COLOR = vec4(hue,1.0);
	} else {
		vec2 pin = (UV-vec2(2.5,0.5))*2.0;
		float beam = peak(length(pin))+1.12*peak(length(pin*vec2(6.2,1.55)));
		COLOR = vec4(1.0,0.45,0.07,data.a*beam);
	}
}
