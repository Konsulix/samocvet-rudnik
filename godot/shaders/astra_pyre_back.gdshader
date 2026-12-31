shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/pyre_front.gdshaderinc"
uniform bool panel;
uniform vec2 source = vec2(175.,230.);
uniform vec3 ore;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

void fragment() {
	vec2 p = sheet;
	float d = edge_of_fire(p);
	if (d< -5.) discard;
	vec3 c;
	if (!panel) {
		vec2 q = abs(p-vec2(frame.x*.5,frame.z*.5+14.))-vec2(frame.x*.5-24.,frame.z*.5-10.);
		float r = length(max(q,0.))+min(max(q.x,q.y),0.)-19.;
		if (r>.0) discard;
		vec2 from = (p-source)*vec2(.0074,.0087);
		float haze = exp(-dot(from,from));
		float drift = rhythm.x*.086;
		vec2 path = p*.014+vec2(drift*.4,drift);
		float mist = turbulence(path+turbulence(path*1.24));
		vec3 ambient = mix(vec3(.036,.044,.058),ore*.46,.26);
		c = vec3(.009,.007,.012)+ambient*haze*(.69+.55*mist);
		c += vec3(.15,.057,.01)*haze*haze*(.42+.47*mist)*(.62+.52*rhythm.z);
		c += vec3(.45,.095,.006)*heat.y*haze*(.49+.71*mist);
		c *= .41+.59*smoothstep(14.,106.,p.y);
	} else {
		vec2 q = p*.09+front.w;
		float glow = turbulence(q)*.61+turbulence(q*2.7)*.39;
		float light = .51+.42*sin(.046*p.x+.038*p.y+1.56*rhythm.x+2.6*glow);
		c = mix(vec3(.021,.012,.017),vec3(.26,.053,.008),glow*light);
		c += vec3(.29,.084,.013)*peak((p.y-frame.z)*.083);
	}
	COLOR = scorch(p,d,vec4(c,1.));
}
