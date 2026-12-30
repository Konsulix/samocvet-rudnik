shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_melt.gdshaderinc"

// The entire spray, including the puffs and ballistic scale, is one draw.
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
		return vec4(blackbody(light*(0.6+0.59*core)-0.25*t),data.a*(0.41*(1.0-r)+0.87*core));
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
	if (kind < 7.5) {
		// Polygonal chips turn over; a hairline of red survives on one face.
		vec3 chip = texture(basalt,q*0.066+k).rgb;
		float d = max(dot(abs(q),vec2(0.81,0.47)),abs(q.y+0.26*q.x));
		d = max(d,0.97*q.x-0.38*q.y)+0.21*(chip.b-0.47);
		float edge = smoothstep(0.54,0.79,d);
		float heat_in = light*(1.0-t)*(0.29+0.89*edge+0.34*(1.0-chip.g));
		vec3 rgb = mix(vec3(0.068,0.061,0.071)+chip.b*0.17,blackbody(heat_in),smoothstep(0.08,0.27,heat_in));
		rgb += vec3(0.35,0.24,0.16)*edge*max(0.0,-q.y);
		return vec4(rgb,data.a*(1.0-smoothstep(0.68,0.85,d)));
	}
	// Radiance on the nearest material. No backbuffer or full-screen bloom.
	float body = (1.0-r)*(1.0-r);
	return vec4(mix(vec3(1.0,0.20,0.015),vec3(1.0,0.64,0.21),light),data.a*body);
}

void fragment() {
	COLOR = sprite(vec2(fract(UV.x),UV.y),UV.x,COLOR);
}
