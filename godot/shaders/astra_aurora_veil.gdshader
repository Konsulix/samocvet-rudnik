shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

varying float facing;
varying float highlight;

// Project a winding sheet of finite thickness. The angular warp has a
// strictly positive slope: 0.95 - (7.7+1.55*2.3)*(0.044+1.45*0.016) > 0.
// Only the two large turns can double back. cos(bend) fades both branches
// over a wide screen distance before each turn, even as the cloth moves.
void vertex() {
	float t = clock.x*0.274;
	float h = 1.0-UV.y;
	float a = UV.x*5.22-2.61+lean.x*0.15+sin(t*0.73)*0.15;
	float curl = 1.55*sin(a*2.3+t*0.76+clock.w*3.4);
	float fold = a*7.7-t*1.05+curl;
	float wave_y = sin(fold+0.57*sin(1.63*fold+0.3*t));
	float billow = 0.52+0.038*wave_y+0.029*sin(3.4*a+t);
	float bend = 0.95*a+0.044*sin(fold)+0.016*sin(fold*1.45+t*0.91);
	float foot = -0.024-0.108*cos(a*1.85+1.2*sin(t*0.64))+0.036*wave_y+0.055*sin(a*2.78+t);
	float hang = 0.432+0.11*cos(a*2.3-t)+0.10*contact.z;
	float z = -cos(bend)*billow;
	// Fan out by projected altitude, independent of the slope of the hem.
	float y = foot+(h-0.12)*hang;
	float x = sin(bend)*(0.54*(1.0-z/2.4)+0.085*y);
	VERTEX = vec3(x,y,z);
	facing = cos(bend);
	highlight = 0.58+0.42*sin(9.4*a+t+curl);
}

void fragment() {
	vec2 p = SCREEN_UV;
	float surge = arc(on_card(p));
	float angle = UV.x*101.0-clock.x*0.32;
	float knots = linear_noise(angle*0.108);
	float streak = linear_noise(angle*1.9+0.14*clock.x);
	float small = linear_noise(angle*5.7-clock.x*0.63);
	float h = 1.0-UV.y-0.12+(small-0.5)*0.026+surge*0.026;
	float energy = exp2(-5.6*max(h,0.0))*envelope(h,-0.058,0.079,0.66,0.86);
	energy *= 0.46+0.38*streak+0.43*small+0.56*highlight;
	float taper = envelope(UV.x,0.028,0.20,0.80,0.972)*smoothstep(0.06,0.65,abs(facing));
	float light = energy*(0.23+knots*0.77)*taper;
	light *= 0.083+0.23*crest(p.x)+0.25*surge;
	light *= smoothstep(0.25,1.84,clock.x)*smoothstep(0.06,0.20,p.y);
	ALBEDO = ion(1.34*h+0.085*highlight);
	ALPHA = light*activity.y;
}
