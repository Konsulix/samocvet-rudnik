shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_melt.gdshaderinc"

// One batch of spray and, during quenching, a second under the text.
vec4 sprite(vec2 uv, float kind, vec4 data) {
	vec2 q = 2.0*uv-1.0;
	float rr = dot(q,q);
	if (rr>1.0) { discard; }
	float t = data.r;
	float k = data.g;
	float light = data.b;
	float r = sqrt(max(0.0,rr));
	if (kind < 1.5) {
		// Very hot, needle-shaped sparks with a soft corona.
		float core = 1.0-smoothstep(0.0,0.52,r);
		return vec4(blackbody(light*(0.6+0.59*core)-0.25*t),data.a*(0.49*(1.0-r)+0.97*core));
	}
	if (kind < 3.5) {
		// Rain and little ejected globules are heavier and rounder.
		float core = 1.0-smoothstep(0.09,0.71,r);
		vec3 rgb = blackbody(light*(0.51+0.58*core)-0.2*t);
		float spot = 1.0-smoothstep(0.0,0.24,length(q+vec2(0.27,0.22)));
		return vec4(rgb+vec3(0.95,0.79,0.56)*spot,data.a*(1.0-smoothstep(0.48,0.87,r)));
	}
	if (kind < 5.5) {
		vec2 z = q*0.36 + k;
		float swirl = texture(basalt,z-vec2(0.13*t,-0.41*t)).r;
		float cloud = texture(basalt,z*1.63+vec2(0.23,0.19)*swirl+t*0.25).r;
		float body = smoothstep(0.19,0.76,0.62*cloud+0.38*swirl);
		vec3 rgb = mix(vec3(1.0,0.45,0.11),vec3(0.85,0.84,0.85),smoothstep(0.0,0.53,t));
		float opacity = body * (1.0-smoothstep(0.02,0.91,r+0.18*(swirl-0.47)));
		return vec4(rgb,data.a*opacity);
	}
	// Splinters of basalt tumble on the way down. Only the torn face is
	// still red. The two dull facets take turns catching the overhead light.
	vec3 chip = texture(basalt,q*0.092+k).rgb;
	float cut = 0.87*q.x + (k-0.64)*q.y;
	float back = -q.x*0.93-0.39*q.y;
	float top = -q.y+q.x*(k-0.48);
	float d = max(max(cut,back),max(top,0.92*q.y+0.43*q.x));
	d += 0.27*(chip.r-0.43) + 0.08*(chip.b-0.36);
	float lip = smoothstep(0.39,0.79,d);
	float fold = smoothstep(0.13,0.18,chip.r-0.47+0.61*q.x+0.25*q.y);
	float sky = clamp((0.69-0.42*fold+0.24*top)*(0.42+0.55*sin(t*10.0+k*TAU)),0.0,1.0);
	float hot = light*(1.0-t)*(smoothstep(0.03,0.68,cut)+0.26*(1.0-smoothstep(0.0,0.13,chip.g)));
	vec3 rgb = vec3(0.053,0.045,0.051)+0.11*chip.b+vec3(0.59,0.55,0.51)*sky*sky;
	rgb = mix(rgb,blackbody(hot),smoothstep(0.07,0.28,hot));
	rgb += vec3(0.56,0.47,0.32)*lip*max(0.0,top)*sky;
	return vec4(rgb,data.a*(1.0-smoothstep(0.63,0.82,d)));
}

void fragment() {
	COLOR = sprite(vec2(fract(UV.x),UV.y),UV.x,COLOR);
}
