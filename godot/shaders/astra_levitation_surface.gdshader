shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled,blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
uniform float lift;
void fragment(){
	float edge=pow(clamp(1.0-dot(NORMAL,VIEW),0.,1.),2.);
	float y=(site.y-centre.y)/span;
	ALBEDO=mix(vec3(0.01,0.69,1.),vec3(1.,0.61,0.18),smoothstep(0.07,0.4,y));
	ALPHA=lift*(0.46*edge+0.27*peak((y+0.32)*3.0)+0.38*peak((y+0.52-fract(clock.x*0.52))*18.0));
}
