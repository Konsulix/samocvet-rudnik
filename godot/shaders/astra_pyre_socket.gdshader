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
	vec3 flow = vec3(p*.32+vec2(.55,.41+rhythm.x*.129),.27+rhythm.x*.062);
	vec4 d = texture(coals,flow);
	float k = texture(coals,flow*2.7+.13*d.r).g;
	float radius = dot(p,p);
	float coal = peak((radius-.22)*7.4)*smoothstep(.24,.75,k+.17*d.r);
	float light = peak(radius*1.98)*(.25+.55*k+.2*d.r);
	float pulse = .095+.135*rhythm.z+.13*heat.x+.53*heat.y+.26*rhythm.w;
	ALBEDO = firelight(light*pulse+.19*coal+.018);
	ALPHA = (.17+.42*smoothstep(.04,.72,abs(side)))*light;
}
