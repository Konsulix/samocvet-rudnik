// Common clock for the living plumage, bone and the mineral's internal light.
// seconds, age since ignition (negative in repose), breath, wing radiance
uniform vec4 rhythm = vec4(0.,-20.,.5,0.);
// charring, flash, returning coat, wing pressure
uniform vec4 heat = vec4(0.);
uniform sampler3D coals : filter_linear, repeat_enable;

float peak(float d) {
	return exp(-d*d);
}

vec3 unit(vec3 v) {
	return v*inversesqrt(max(dot(v,v),.0000001));
}

// Linear radiance, including the part above white that lights the air.
vec3 firelight(float x) {
	float k = clamp(x,0.,1.4);
	vec3 soot = mix(vec3(.006,.001,.002),vec3(.39,.009,.001),smoothstep(.0,.32,k));
	vec3 copper = mix(soot,vec3(1.43,.107,.002),smoothstep(.26,.55,k));
	vec3 flame = mix(copper,vec3(2.84,.77,.024),smoothstep(.50,.83,k));
	return mix(flame,vec3(5.2,2.77,.64),smoothstep(.77,1.26,k));
}
