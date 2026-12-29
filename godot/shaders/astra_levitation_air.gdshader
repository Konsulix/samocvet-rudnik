shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
uniform float lift;
float dial(vec2 p,float r,float speed,float ticks){
	float d=length(p)-r;
	float a=atan(p.y,p.x+0.00001)+speed*clock.x;
	float tick=abs(fract(a*ticks/TAU+0.5)-0.5);
	return peak(d*290.0)+0.4*peak((d+0.012)*290.0)
		+peak(tick*6.0)*envelope(d,-0.032,-0.029,-0.003,0.0);
}
void fragment(){
	vec2 p=(SCREEN_UV-vec2(0.5,0.47))*vec2(window.z/window.w,1.0);
	float r=length(p);
	vec3 sky=mix(vec3(0.002,0.005,0.018),vec3(0.008,0.138,0.176),peak(r*1.35)+0.18*lift);
	vec2 cells=p*47.0;
	float star=hash21(floor(cells));
	sky+=vec3(0.8,0.86,1.0)*step(0.79,star)*peak(length(fract(cells)-vec2(star,1.0-star))*6.0);
	vec3 gilt=vec3(1.0,0.56,0.16)*(0.48+0.4*sin(clock.x+8.0*p.x+6.0*p.y));
	sky+=smoothstep(0.12,0.2,SCREEN_UV.y)*gilt*(dial(p,0.374,0.08,96.)+dial(p,0.319,-0.21,36.));
	vec2 foot=(p-vec2(0.0,0.358))*vec2(1.0,4.7);
	float ring=length(foot);
	sky+=vec3(0.02,0.76,1.)*(0.6*peak((ring-0.212)*36.)+0.47*peak((ring-0.269)*57.)+0.53*peak(ring*2.7))*lift;
	sky+=gilt*dial(foot,0.304,0.29,64.);
	sky+=vec3(0.013,0.19,0.29)*lift*peak(p.x*3.5)*smoothstep(-0.15,0.36,p.y)*(1.0-smoothstep(0.35,0.37,p.y));
	ALBEDO=sky;
	ALPHA=smoothstep(0.,0.46,clock.x);
}
