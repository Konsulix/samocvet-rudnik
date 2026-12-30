shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"

varying float side;

void vertex() {
	// Just inside each orbital rim. Let the brow and the crystal in an
	// occupied socket occlude the light as the skull turns.
	side = MODELVIEW_MATRIX[0].z;
	float scale = max(.0001,length(MODELVIEW_MATRIX[0].xyz));
	vec3 at = MODELVIEW_MATRIX[3].xyz+vec3(VERTEX.xy*scale,0.);
	POSITION = PROJECTION_MATRIX*vec4(at,1.);
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	float k = texture(coals,vec3(p*.32+vec2(.55,.41+rhythm.x*.22),.27+rhythm.x*.071)).g;
	float radius = dot(p,p);
	float light = peak(radius*1.78)*(.52+.48*k);
	float pulse = .21+.16*rhythm.z+.12*heat.x+.47*heat.y+.20*rhythm.w;
	ALBEDO = firelight(light*pulse+.053);
	ALPHA = (.23+.51*smoothstep(.04,.72,abs(side)))*light;
}
