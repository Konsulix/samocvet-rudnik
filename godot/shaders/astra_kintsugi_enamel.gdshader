shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

void fragment() {
	vec2 p = UV*vec2(window.z,frame.y-frame.z-window.x*2.0);
	vec2 at = p+vec2(window.x,frame.z+window.y);
	float d = abs(p.x-0.5*window.z)/window.z;
	vec2 waves = p/17.64;
	float ripple = 0.0;
	for (int i=0; i<2; i++) {
		vec2 local = fract(waves+0.5*float(i))-0.5;
		float x = length(vec2(local.x*1.1,local.y+0.263));
		float strip = 1.0-smoothstep(0.0,0.038,abs(x-0.463));
		strip += 0.56*peak((x-0.314)*22.0)+0.4*peak((x-0.194)*19.0);
		ripple += strip*smoothstep(-0.15,0.26,local.y+0.12);
	}
	float gloss = 0.5+0.5*sin(0.056*p.x+0.71*clock.x+0.021*p.y);
	float foil = flakes(p*0.32)+0.31*flakes(p*0.99);
	float reflection = (ripple*0.16+foil*0.5+0.019*gloss)*(0.35+gloss*0.59+wax(at));
	vec3 base = vec3(0.014,0.035,0.039);
	vec3 gold = vec3(0.99,0.72,0.25);
	COLOR = vec4(base+gold*reflection*(0.39+0.92*d),(0.27+0.26*envelope(fracture.z,0.05,0.47,1.92,2.43))*smoothstep(0.05,0.91,clock.x));
}
