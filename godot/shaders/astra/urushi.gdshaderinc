// The front of the repair passes once down the find. A fingertip burnishes
// the gilding again locally, throwing a reflection onto the surrounding brass.
uniform vec4 fracture = vec4(175.0,177.0,100.0,0.0);
uniform sampler2D aurotex : source_color, repeat_enable, filter_linear_mipmap;

vec3 leaf(float glint) {
	vec3 base = mix(vec3(0.13,0.022,0.003),vec3(0.99,0.42,0.032),smoothstep(0.04,0.6,glint));
	return mix(base,vec3(1.82,1.35,0.51),smoothstep(0.48,1.0,glint));
}

float wax(vec2 p) {
	return peak((length(p-contact.xy)-clock.z*232.0)/57.0);
}

float laying() {
	return smoothstep(1.53,3.18,fracture.z);
}

float wash(float x) {
	float k = floor(x);
	return mix(hash21(vec2(k,5.4)),hash21(vec2(k+1.0,5.4)),smoothstep(0.0,1.0,fract(x)));
}

float ridge(float x) {
	return wash(x)*0.72+wash(3.1*x)*0.23+wash(12.4*x)*0.05;
}

float flakes(vec2 p) {
	vec2 cell = floor(p);
	float seed = hash21(cell);
	vec2 at = fract(p)-0.25-0.5*fract(seed*vec2(54.0,213.0));
	return smoothstep(0.8,0.991,seed)*peak(length(at)*3.82);
}
