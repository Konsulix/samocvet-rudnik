shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
uniform sampler2D rock : source_color,filter_linear_mipmap;
uniform sampler2D ochre : source_color,filter_linear_mipmap;
uniform sampler2D hand : source_color,filter_linear_mipmap;
uniform sampler2D paw : source_color,filter_linear_mipmap;
uniform vec3 mark;
void fragment(){
	vec2 q=UV;
	vec2 p=vec2(min(q.x,1.-q.x)*1.84,q.y);
	float glow=peak(length(p)*0.84)*(0.85+0.09*sin(11.*clock.x)+0.06*sin(18.*clock.x));
	vec3 stone=texture(rock,q*vec2(0.69,0.41)).rgb;
	float drawing=texture(ochre,vec2(q.x,1.26*q.y)).a;
	vec3 tint=vec3(0.24,0.099,0.053)+vec3(0.86,0.31,0.054)*glow;
	vec3 col=stone*tint*0.72+vec3(0.14,0.041,0.006)*drawing;
	if(mark.z<7.){
		vec2 h=(q-mark.xy)*vec2(4.5,2.1)+0.5;
		vec2 b=h-vec2(mark.x>0.5?-1.24:1.24,0.03);
		float print1=texture(hand,h).a*envelope(mark.z,0.,0.3,4.7,6.1);
		float print2=texture(paw,b).a*envelope(mark.z,0.49,0.75,5.2,6.7);
		col+=vec3(0.35,0.082,0.013)*(print1+print2);
	}
	float groove=abs(fract((q.x+q.y*0.33)*19.)-0.5);
	float scar=envelope(q.x+q.y*0.33,0.42,0.46,0.62,0.66)*envelope(q.y,0.,0.09,0.48,0.62);
	col+=vec3(0.91,0.36,0.06)*scar*peak(4.*groove)*envelope(clock.z-q.y*0.46,0.09,0.24,0.44,2.96);
	vec2 edge=min(q,1.-q)*vec2(frame.x,frame.y-frame.z);
	COLOR=vec4(col,0.91*smoothstep(2.,11.,min(edge.x,edge.y)));
}
