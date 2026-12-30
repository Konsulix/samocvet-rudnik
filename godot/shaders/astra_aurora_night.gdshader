shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

void fragment() {
	vec2 size = vec2(window.z,frame.y-frame.z-2.0*window.x);
	vec2 p = UV*size;
	vec2 box = abs(p-size*0.5)-size*0.5+15.0;
	float border = 15.0-length(max(box,vec2(0.0)));
	float motion = p.x*0.03+lean.x*0.79+0.58*clock.x;
	float feather = linear_noise(motion*15.0+UV.y*1.72);
	float edge = 0.6+0.4*sin(motion+0.4*cos(2.45*motion));
	float shade = exp2(-p.y/(14.0+36.0*edge));
	vec3 light = ion(0.55+0.53*sin(0.7*motion+lean.y+UV.y*0.98));
	float glints = stars((p+254.0)/window.z,21.0,41.0);
	vec3 sky = vec3(0.014,0.023,0.073)+vec3(0.49,0.7,0.87)*glints;
	sky += light*shade*breath()*(0.085+edge*0.1+0.077*feather);
	COLOR = vec4(sky,0.94*smoothstep(-0.2,0.95,border)*smoothstep(0.0,0.59,clock.x));
}
