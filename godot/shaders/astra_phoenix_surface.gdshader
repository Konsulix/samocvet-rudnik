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
	float burned = envelope(clock.z,0.18,0.78,2.95,3.8);
	float seam = peak((sin(dot(pos,vec3(23.0,18.0,17.0))+r.x*5.7)+sin(18.4*pos.z))/0.42);
	float coal = burned*(0.44*seam+0.84*flare+0.064);
	float light = (0.15+0.43*phoenix())*(back*back*0.38+flare)+surge*0.52+coal;
	ALBEDO = hearth(0.31+0.42*back+0.38*surge+0.42*coal);
	ALPHA = light*smoothstep(0.08,0.72,clock.x)*(1.0-host*0.44);
}
