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
	fog *= smoothstep(-1.,18.,d);
	COLOR = vec4(.016,.008,.013,tint.a*fog);
}
