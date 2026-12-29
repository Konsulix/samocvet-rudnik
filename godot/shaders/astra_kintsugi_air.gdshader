shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

void fragment() {
	vec2 p = SCREEN_UV;
	float dark = 1.0-smoothstep(0.061,0.223,p.y);
	float dust = flakes(vec2(31.0*p.x+0.76*sin(clock.x+5.0*p.y),42.0*p.y+clock.x*0.64));
	float burst = envelope(fracture.z,0.0,0.39,1.62,2.44);
	ALBEDO = vec3(0.97,0.61,0.09)*dust*2.35*burst;
	ALPHA = clamp(dark*0.83+dust*burst*1.7,0.0,1.0);
}
