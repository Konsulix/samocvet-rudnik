#include "res://shaders/astra/rime.gdshaderinc"

// xy: first drop to freeze on this footprint, z: seconds since it
// froze (negative until then), w: age of the footprint.
uniform vec4 return_a;
uniform vec4 return_b;

// x removes old frost, y grows fresh ice even during the global thaw.
// The clear patch stays open until the cold actually reaches each point.
vec2 footprint(vec2 p, vec4 warm, vec4 seed, float vein, float rough) {
	if (warm.w < 0.1) { return vec2(0.0); }
	float mask = eroded(p,warm,rough*6.0);
	float arrival = length(p-seed.xy)*0.008 + vein*0.28 + rough*0.12;
	float growth = smoothstep(0.0,0.24,seed.z-arrival);
	return vec2(mask*(1.0-growth),mask*growth);
}

// Project the same arrival field on the glass and on the facets.
// Coarse moisture bends the front without breaking it into pixels.
uniform vec2 focus;
float front_age(vec2 p) {
	float travel = length(p-focus)*0.0081;
	vec2 uv = abs(fract(p/576.0+vec2(0.11,0.3))*2.0-1.0);
	float bend = textureLod(corona,uv,3.54).a-0.5;
	float split = textureLod(corona,abs(fract(uv*1.39+0.12)*2.0-1.0),2.82).a-0.5;
	return phase-0.29-travel+(bend*0.68+split*0.24)*smoothstep(0.0,0.55,travel);
}
