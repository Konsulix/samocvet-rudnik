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
