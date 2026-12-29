shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,shadows_disabled,fog_disabled,blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/cinder.gdshaderinc"

void fragment() {
	vec2 at = window.xy+SCREEN_UV*window.zw;
	vec3 pos = (site-centre)/span;
	vec3 r = reflect(-VIEW,NORMAL);
	float back = 0.5+0.5*sin(7.5*r.x+4.0*pos.y+clock.x*2.15);
	float flare = 0.53*pow(clamp(1.0-dot(NORMAL,VIEW),0.0,1.0),2.2);
	float surge = spark_wave(at);
	float light = (0.25+0.6*phoenix())*(back*back*0.46+flare)+surge*0.78;
	ALBEDO = hearth(0.31+0.42*back+0.38*surge);
	ALPHA = light*smoothstep(0.08,0.72,clock.x)*(1.0-host*0.44);
}
