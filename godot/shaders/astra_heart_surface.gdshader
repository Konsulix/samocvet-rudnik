shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled,blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
uniform vec4 star;
const vec3 rose=vec3(1.,0.063,0.127);

void fragment(){
	vec3 p=(site-mix(centre,crown,0.14))/span;
	float r=length(p);
	float f=abs(dot(face,vec3(0.37,0.41,0.82)));
	float vein=peak(2.*sin(18.*p.y+11.*p.x+sin(25.*p.z+f)));
	float power=star.z+contact.z;
	ALBEDO=mix(rose,vec3(1.,0.51,0.06),vein*0.81);
	ALPHA=(0.17+power*0.78)*(peak(r*1.6)+0.45*vein+0.27*f)
		+0.34*peak((r-star.w*0.72)*9.);
}
