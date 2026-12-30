shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/cinder.gdshaderinc"

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 at = p*window.zw+window.xy;
	float hot = phoenix();
	float t = clock.x;
	vec2 drift = vec2(p.x*6.4+clock.w*8.6,p.y*3.8+t*1.06);
	float smoke = turbulence(drift+1.67*turbulence(0.76*drift));
	float flame = turbulence(drift*2.15+vec2(0.0,t*0.76)+smoke);
	float wisp = turbulence(drift*vec2(5.3,1.28)+flame*1.39);
	float bed = smoothstep(0.77,1.09,p.y+(smoke-0.45)*0.205+0.082*flame+0.092*wisp);
	float edge = edge_of_fire(at);
	float active = 0.052+0.17*hot+0.21*contact.z;
	vec3 ash = mix(vec3(0.009,0.001,0.008),vec3(0.022,0.001,0.003),p.y);
	ash += vec3(0.19,0.036,0.03)*smoke*smoke*active;
	ash += hearth(0.27+0.45*bed+0.21*wisp)*bed*active;
	vec2 back = (p-vec2(0.5,0.388))*vec2(1.0,1.28);
	ash += vec3(0.83,0.17,0.01)*peak(1.84*length(back))*(0.6+0.57*smoke)*active;
	ash += vec3(0.94,0.17,0.006)*spark_wave(at)*smoke*0.19;
	ash += vec3(0.67,0.08,0.003)*pow(wisp,4.0)*pow(smoothstep(0.52,0.99,p.y),1.2);
	ash += vec3(0.29,0.03,0.001)*peak((length(back)-0.323)*10.0)*hot*smoke;
	ash *= smoothstep(-1.0,23.0,edge);
	ash += fringe(edge)*(0.78+1.35*flame);
	vec2 spark = p*vec2(26.0,35.0);
	spark.y += t*4.1;
	spark.x += sin(spark.y*0.2+t*1.69);
	vec2 pin = fract(spark)-0.5;
	float seed = hash21(floor(spark));
	float bits = peak(length(pin*vec2(5.6,2.6)))*smoothstep(0.872,0.992,seed);
	ash += vec3(1.54,0.32,0.008)*bits;
	ALBEDO = ash*(0.15+0.85*smoothstep(0.02,0.21,p.y));
	// Leave a soft shadow under the name, favourite and close glyphs.
	float title = 0.91*(1.0-smoothstep(0.082,0.185,p.y));
	ALPHA = smoothstep(0.0,0.47,t)*max(title,smoothstep(-6.0,1.0,edge));
}
