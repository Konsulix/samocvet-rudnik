shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

varying float front;
varying float highlight;

// Wind the cloth through space. A folded line can turn back on itself,
// stacking luminous folds and casting its own light on either side.
void vertex() {
	float t = clock.x*0.61;
	float x = UV.x;
	float h = 1.0-UV.y;
	float a = x*5.22-2.61+lean.x*0.15+sin(t*0.73)*0.15;
	float curl = 1.55*sin(a*2.3+t*0.76+clock.w*3.4);
	float fold = a*7.7-t*1.05+curl;
	float wave = sin(fold+0.57*sin(1.63*fold+0.3*t));
	float billow = 0.555+0.053*wave+0.038*sin(3.4*a+t);
	float bend = a+0.073*wave+0.052*sin(fold*1.45+t*0.91);
	float foot = -0.061-0.135*cos(a*1.85+1.2*sin(t*0.64))+0.041*wave+0.068*sin(a*2.78+t);
	foot += 0.12*contact.z*sin(a*2.7-5.0*clock.z);
	float hang = 0.395+0.11*cos(a*2.3-t)+0.24*contact.z;
	VERTEX = vec3(sin(bend)*billow*(1.0+0.09*h),foot+(h-0.075)*hang,-cos(bend)*billow);
	front = smoothstep(-0.02,0.4,VERTEX.z);
	highlight = 0.66+0.34*sin(9.4*a+t+curl);
}

void fragment() {
	vec2 at = SCREEN_UV*window.zw+window.xy;
	float angle = UV.x*101.0-clock.x*0.59;
	float knots = linear_noise(angle*0.108);
	float streak = linear_noise(angle*1.9+0.26*clock.x);
	float small = linear_noise(angle*5.7-clock.x*1.3);
	float h = 1.0-UV.y-0.075+(small-0.5)*0.019;
	float energy = exp2(-6.3*max(h,0.0))*smoothstep(-0.029,0.038,h);
	energy *= 0.6+0.42*streak+0.44*small+highlight;
	float taper = envelope(UV.x,0.024,0.17,0.83,0.976);
	float light = energy*(0.31+knots*0.83)*taper;
	float gap = smoothstep(14.0,78.0,abs(at.x-summit.x));
	light *= mix(0.62,0.17+0.36*gap,front);
	light *= smoothstep(0.25,1.84,clock.x)*smoothstep(48.0,83.0,at.y);
	ALBEDO = mix(ion(0.02+1.97*h+0.15*highlight),vec3(0.18,1.0,0.50),peak(h*4.85)*0.48);
	ALPHA = light*(0.42+breath()*0.43+arc(at)*0.48);
}
