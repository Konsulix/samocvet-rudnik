shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

void fragment() {
	vec3 p = (site-centre)/span;
	vec3 r = reflect(-VIEW,NORMAL);
	float sheen = 0.5+0.5*cos(9.0*r.x+2.6*r.y+clock.x*0.85+p.y*5.0);
	float light = max(0.0,r.y*0.55+0.45);
	float edge = pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),2.2);
	vec2 at = window.xy+window.zw*SCREEN_UV;
	float surge = arc(at)+1.55*column(at);
	ALBEDO = ion(0.49+0.45*cos(r.z*3.8+clock.x*0.64+p.x*4.0));
	ALPHA = (0.13+0.87*sheen*sheen)*(light*0.25+edge*0.38+surge)*breath()*
		smoothstep(0.0,0.64,clock.x)*(1.0-host*0.46);
}
