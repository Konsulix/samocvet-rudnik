shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

uniform sampler2D sky_map : filter_linear, repeat_disable;
uniform vec2 pool;

void fragment() {
	vec2 p = UV*pool;
	float radius = UV.y < 0.5 ? 22.0 : 19.0;
	vec2 box = abs(p-pool*0.5)-pool*0.5+radius;
	float border = radius-length(max(box,vec2(0.0)));
	float phase = UV.y*153.0-0.77*clock.x+1.23*sin(UV.x*10.0+UV.y*25.0);
	float ripple = linear_noise(phase)+0.48*linear_noise(phase*2.7+clock.x)-0.74;
	vec2 uv = vec2(UV.x,(1.0-UV.y)*(1.0-0.80*UV.y))+vec2(0.0016,0.012)*ripple;
	vec3 reflection = texture(sky_map,uv).rgb;
	vec3 lake = vec3(0.006,0.012,0.026)+reflection*(0.42+0.038*ripple);
	COLOR = vec4(lake,smoothstep(-0.5,0.45,border)*smoothstep(0.0,0.68,clock.x));
}
