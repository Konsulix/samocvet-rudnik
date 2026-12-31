shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"
uniform sampler2D sky_map : source_color, filter_linear, repeat_disable;

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rim = 1.0-clamp(dot(n,VIEW),0.0,1.0);
	float top = smoothstep(-0.15,0.95,n.y);
	float light = (top+0.82*rim*rim)*clamp(COLOR.r,0.0,1.0);
	float x = clamp(SCREEN_UV.x+0.16*n.x,0.0,1.0);
	vec3 sky = texture(sky_map,vec2(x,0.30)).rgb + texture(sky_map,vec2(x,0.47)).rgb;
	float surge = arc(window.xy+window.zw*SCREEN_UV);
	vec3 tint = ion(0.35-0.21*crest(x))*(0.065+0.11*crest(x))*activity.y;
	ALBEDO = vec3(0.004,0.012,0.032)+(tint+0.40*sky)*light+tint*surge*0.52;
	ALPHA = (0.89-0.14*top)*smoothstep(0.0,0.76,clock.x);
}
