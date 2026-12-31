shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/pyre_front.gdshaderinc"
varying vec2 sheet;
varying vec4 tint;

void vertex() {
	sheet = VERTEX;
	tint = COLOR;
}

void fragment() {
	vec2 q = abs(UV*2.-1.);
	float fog = max(0.,1.-smoothstep(.0,1.,length(q*q)));
	float d = edge_of_fire(sheet);
	float threshold = 1.-smoothstep(20.,64.,abs(d));
	if (tint.g<.5) {
		fog = (1.-smoothstep(.0,1.,q.y*q.y))*threshold;
	} else {
		fog *= max(.62*threshold,smoothstep(-3.,17.,d));
	}
	COLOR = vec4(.016,.008,.013,tint.a*fog);
}
