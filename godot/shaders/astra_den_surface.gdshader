shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled,blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
uniform float wake;
void fragment(){
	float rim=pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),2.);
	float lamp=0.55+0.17*sin(clock.x*10.)+0.28*wake;
	ALBEDO=vec3(1.,0.29,0.045);
	ALPHA=lamp*(0.34*rim+0.16*max(0.,-NORMAL.x)+contact.z*0.079);
}
