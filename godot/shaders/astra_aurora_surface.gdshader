shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
#include "res://shaders/astra/display_skin.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;

void fragment() {
	vec3 r = reflect(-VIEW,NORMAL);
	float edge = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	vec2 at = window.xy+window.zw*SCREEN_UV;
	float surge = arc(at);
	vec2 sample_at = vec2(0.5+0.44*r.x,0.43-0.31*r.y)+0.13*(SCREEN_UV-0.5);
	vec3 sky = texture(sky_map,sample_at).rgb;
	vec3 inner = texture(sky_map,vec2(0.5-0.40*NORMAL.x,0.27+0.23*r.z)).rgb;
	float up = smoothstep(-0.2,0.91,NORMAL.y);
	float catch_light = (0.12+0.51*edge*edge+0.34*up+0.33*surge);
	vec3 tint = sky*catch_light + inner*(0.14+0.25*surge);
	tint += ion(0.08+0.31*edge)*(0.06*up+0.074*edge*edge+0.085*surge)*activity.y;
	ALBEDO = tint;
	ALPHA = smoothstep(0.0,0.74,clock.x)*mix(0.84,0.18,host);
}
