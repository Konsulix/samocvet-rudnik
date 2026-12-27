shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

uniform float strength = 1.0;
uniform float forward = 0.1;
uniform bool hot = false;
uniform bool beryl = false;
uniform bool strip = false;
varying float phase;

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	p.z += forward;
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),p);
	phase = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z;
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	if (strip) p.x = max(0.,abs(p.x)-.577)*2.28;
	float q = dot(p,p);
	float core = 1./(1.+q*48.);
	float halo = 1./(1.+q*8.);
	float pulse = hot ? hearth_pulse(TIME) : wick_pulse(TIME,phase);
	ALBEDO = hot ? vec3(1.,.212,.022) : vec3(1.,.412,.095);
	if (beryl) ALBEDO = vec3(.123,1.,.733);
	ALPHA = clamp(strength*pulse*(.54*core*core + .115*halo*halo)*(1.-smoothstep(.45,1.,q)),0.,1.);
}
