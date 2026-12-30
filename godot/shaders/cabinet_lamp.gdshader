shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (hooks > 0) VERTEX = cabinet_sway(VERTEX);
}

void fragment() {
	float phase = world.x+world.z;
	float wick = wick_pulse(TIME,phase);
	vec3 flame = world.y > 3. ? vec3(1.,.684,.27) : vec3(.731,.548,.311);
	if (COLOR.a > .05) {
		// Looking through the amber mantle towards the oil flame. Project
		// the view line onto its axis so the wick stays inside on a turn.
		vec3 view = mat3(INV_VIEW_MATRIX) * VIEW;
		float z = dot(UV,view.xz) / max(.08,dot(view.xz,view.xz));
		float y = (COLOR.a-.5)/.3 - z*view.y;
		float x = dot(UV,vec2(view.z,-view.x));
		float dance = .045*sin(phase + 7.3*TIME + y*2.)+.028*sin(13.1*TIME);
		x += dance * (y+.41);
		float heat = 1./(1.+6.2*x*x+.92*(y+.17)*(y+.17));
		float core = 1.-smoothstep(.0,.137,x*x+.135*(y+.29)*(y+.29));
		float mantle = smoothstep(.1,.94,abs(dot(VIEW,NORMAL)));
		flame = mix(vec3(.579,.212,.025),vec3(1.,.555,.074),mantle*.61+heat*.39);
		flame += vec3(.589,.616,.452)*heat*wick + vec3(.084,.18,.453)*core;
		flame *= .84+.16*mantle;
	}
	float dim = night == RAIN ? 1. : (world.y > 3. ? .641 : .871);
	ALBEDO = cabinet_linear(flame * (wick+.035)*dim);
}
