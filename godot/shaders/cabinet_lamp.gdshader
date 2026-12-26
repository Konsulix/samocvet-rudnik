shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float y = world.y > 3.0 ? (world.y-3.451)*4.8 : (world.y-2.035)*7.5;
	float wick = wick_pulse(TIME,world.x+world.z);
	float center = clamp(1.0-y*y,.22,1.0);
	if (world.z < 1.0 && world.y < 3.0) center = .9;
	vec3 flame = mix(vec3(1.,.51,.125),vec3(1.,.986,.735),center);
	ALBEDO = cabinet_linear(flame * (wick+.02));
}
