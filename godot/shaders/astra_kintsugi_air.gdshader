shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

// Sumi ink, a vermilion sun and distant ridgelines in washes of indigo.
void fragment() {
	vec2 p = SCREEN_UV;
	float t = clock.x;
	float k = clock.w;
	float fibre = hash21(floor(p*vec2(574.0,710.0)));
	float mist = ridge(p.x*2.7+p.y*16.0+0.059*t);
	vec3 sky = mix(vec3(0.011,0.024,0.029),vec3(0.39,0.237,0.104),smoothstep(0.09,0.61,p.y));
	sky *= 0.8+0.29*mist+0.18*fibre;
	vec2 center = vec2(0.697+0.14*(k-0.5),0.323+0.15*(1.0-smoothstep(0.0,2.1,t)));
	vec2 orb = (p-center)*vec2(1.0,1.24);
	float radius = length(orb);
	float pearl = 1.0-smoothstep(0.137,0.141,radius+0.003*fibre);
	vec3 pigment = mix(vec3(1.0,0.136,0.026),vec3(0.38,0.012,0.003),smoothstep(0.16,0.476,p.y));
	sky = mix(sky,pigment*(0.78+0.36*fibre),pearl);
	sky += vec3(0.56,0.24,0.02)*peak((radius-0.151)/0.005);
	float cloud = ridge(p.y*95.0+0.1*t)+0.22*ridge(p.x*7.0-0.16*t);
	sky = mix(sky,vec3(0.62,0.37,0.16),0.65*smoothstep(0.896,1.0,cloud)*envelope(p.y,0.25,0.36,0.57,0.8));
	for (int i=0; i<3; i++) {
		float layer = float(i);
		float u = p.x*5.2+k*2.9+layer*11.83+0.014*layer*sin(t*0.43);
		float y = 0.656+0.109*layer-0.31*ridge(u)+0.035*(ridge(7.0*u)-0.5);
		float density = smoothstep(y-0.003,y+0.006,p.y);
		vec3 rock = mix(vec3(0.064,0.075,0.068),vec3(0.002,0.01,0.015),0.49*layer);
		rock += vec3(0.072,0.045,0.031)*smoothstep(0.01,0.18,p.y-y)*mist;
		sky = mix(sky,rock*(0.68+0.4*fibre),density);
	}
	float water = smoothstep(0.802,0.809,p.y);
	float tide = wash(p.y*561.0+0.8*sin(9.0*p.x+t)+0.4*wash(p.x*11.0+0.32*t));
	float glint = hash21(floor(vec2(18.0*p.x+0.23*t,589.0*p.y+0.54*sin(12.0*p.x+0.6*t))));
	float wake = max(0.0,0.22+0.32*tide-abs(p.x-center.x)*1.85);
	sky = mix(sky,vec3(0.002,0.014,0.016)+vec3(0.57,0.164,0.017)*wake*tide*tide*glint,water);
	vec2 trail = vec2(28.0*p.x+0.63*sin(t+p.y*12.7),39.0*p.y+1.89*t);
	sky += vec3(0.83,0.49,0.097)*flakes(trail)*smoothstep(0.09,0.24,p.y);
	float polished = wax(p*window.zw+window.xy);
	sky += vec3(0.86,0.39,0.043)*polished*flakes(0.73*trail);
	ALBEDO = sky;
	ALPHA = smoothstep(0.0,0.55,t);
}
