shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"

uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;
uniform float horizon = 0.95;

void fragment() {
	vec2 uv = vec2(SCREEN_UV.x,SCREEN_UV.y/max(0.01,horizon));
	vec3 night = texture(sky_map,uv).rgb;
	float luma = dot(night,vec3(0.21,0.72,0.07));
	ALBEDO = mix(night,vec3(luma),0.13)*1.65;
	ALPHA = smoothstep(0.0,0.68,clock.x);
}
