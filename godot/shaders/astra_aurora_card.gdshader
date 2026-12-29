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
		float delta = dot(sheet/frame.xy,vec2(1.42+lean.x*0.15,1.58+lean.y*0.24));
		delta += 0.14*clock.x+0.33*lean.x-0.18*lean.y;
		float wave = sin(6.283*delta);
		float caustic = peak(5.1*wave);
		float diffraction = 0.79+0.21*cos(4.0*(sheet.x+sheet.y)+16.0*delta);
		float edge = 0.49*peak((abs(d)-2.0)*0.63)+0.34*peak(d*0.42)+0.11*peak(d*0.057);
		float band = (0.32+0.58*wave*wave+1.6*caustic)*diffraction;
		vec3 hue = ion(0.5+0.57*cos(delta*8.6+d*0.19));
		hue += vec3(0.75,0.45,0.53)*caustic;
		COLOR = vec4(hue,edge*(band+arc(sheet)*1.76)*breath()*smoothstep(0.09,0.81,clock.x));
	} else {
		vec2 uv = abs((UV-vec2(2.5,0.5))*2.0);
		float beam = peak(uv.x*21.0+uv.y)+peak(uv.y*26.0+uv.x);
		float flare = peak(length(uv)*1.41);
		vec3 hue = mix(vec3(0.23,1.0,0.79),vec3(0.87,1.0,0.96),beam);
		COLOR = vec4(hue,(flare*0.73+beam)*data.a);
	}
}
