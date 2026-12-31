shader_type canvas_item;
render_mode unshaded,blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

vec3 sheen(float u, float groove) {
	float phase = fract(u)-0.5;
	float band = 1.0-smoothstep(0.07,0.33,abs(phase));
	float glint = exp2(-1400.0*phase*phase);
	float ruling = 0.77+0.23*sin((sheet.x+sheet.y)*2.21+u*29.0);
	vec3 hue = 0.54+0.45*cos(vec3(2.94,1.01,-0.87)+phase*13.0+groove*0.16);
	return (hue*band*ruling*0.96 + vec3(0.96,0.88,0.76)*glint*0.74);
}

void fragment() {
	// Outside corner of the embossed plate and the elliptical sill in Reveal.
	vec2 q = abs(sheet-0.5*frame.xy)-0.5*frame.xy+19.5;
	float sd = 19.5-length(max(q,vec2(0.0)))-min(0.0,max(q.x,q.y));
	float outer = envelope(sd,0.54,1.45,4.52,5.25);
	vec2 rib = vec2(max(abs(sheet.x-0.5*frame.x)-0.5*frame.x+27.0,0.0),max(0.0,frame.z+27.0-sheet.y));
	float d = (length(rib/vec2(22.83,24.78))-1.0)*23.8;
	float inner = (1.0-smoothstep(1.94,2.95,abs(d)))*(1.0-smoothstep(59.0,94.0,sheet.y-frame.z));
	float metal = max(outer,inner);
	float u = dot(sheet/frame.xy,vec2(0.91,0.86))+dot(lean,vec2(0.61,0.45));
	vec3 light = max(outer*sheen(u,sd),inner*sheen(u*1.24+0.36+lean.x*0.18,d));
	light += metal*(vec3(0.07,0.043,0.019)+arc(sheet)*vec3(0.58,0.98,0.88));
	COLOR = vec4(light,smoothstep(0.06,0.79,clock.x));
}
