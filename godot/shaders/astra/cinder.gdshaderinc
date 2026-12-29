uniform vec2 summit = vec2(170.0,140.0);

float phoenix() {
	float wake = envelope(clock.y,0.28,1.64,5.75,7.53);
	return max(wake,contact.z);
}

float spark_wave(vec2 p) {
	return peak((length(p-contact.xy)-clock.z*218.0)/53.0);
}

float turbulence(vec2 p) {
	vec2 cell = floor(p);
	vec2 q = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	float x = mix(hash21(cell),hash21(cell+vec2(1.0,0.0)),q.x);
	float y = mix(hash21(cell+vec2(0.0,1.0)),hash21(cell+vec2(1.0)),q.x);
	return mix(x,y,q.y);
}

vec3 hearth(float u) {
	vec3 flame = mix(vec3(0.16,0.002,0.005),vec3(1.28,0.078,0.009),smoothstep(0.03,0.49,u));
	flame = mix(flame,vec3(1.85,0.61,0.013),smoothstep(0.44,0.82,u));
	return mix(flame,vec3(2.19,1.51,0.49),smoothstep(0.74,1.0,u));
}
