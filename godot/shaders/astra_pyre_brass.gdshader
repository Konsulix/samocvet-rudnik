shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/pyre_front.gdshaderinc"
uniform vec3 map_x = vec3(1.,0.,0.);
uniform vec3 map_y = vec3(0.,1.,0.);
varying vec2 sheet;

void vertex() {
	vec3 world = vec3((MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy,1.);
	sheet = vec2(dot(world,map_x),dot(world,map_y));
}

void fragment() {
	vec2 p = sheet;
	float d = edge_of_fire(p);
	vec4 base = COLOR;
	float glow = .5+.5*sin(p.x*.08+rhythm.x*1.52+.037*p.y+sin(.095*p.y));
	base.rgb *= vec3(1.,.85,.75)*(.94+.26*glow);
	base.rgb += vec3(.25,.099,.009)*(.18+.80*glow*glow+.47*heat.y);
	vec2 edge = abs(p-frame.xy*.5)-frame.xy*.5+frame.w;
	float band = frame.w-length(max(edge,0.))-min(.0,max(edge.x,edge.y));
	float bevel = max(peak((band-1.)*1.65),peak((p.y-frame.z)*1.87));
	base.rgb += vec3(.74,.49,.21)*bevel*(.23+.82*glow);
	COLOR = scorch(p,d,base);
}
