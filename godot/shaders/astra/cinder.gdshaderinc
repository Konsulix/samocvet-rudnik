uniform vec2 summit = vec2(170.0,140.0);

float phoenix() {
	float idle = 0.91+0.075*cos(clock.x*1.19)+0.015*sin(clock.x*2.7);
	float rise = smoothstep(0.09,1.52,clock.x);
	float ash = envelope(clock.z,0.15,0.88,2.89,3.78);
	return (1.0-ash)*max(rise*idle,contact.z);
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

// Negative on the burnt side, in card points. The very same irregular
// front traverses the paper, the metal, the firebird and the window.
float edge_of_fire(vec2 p) {
	if (clock.z >= 3.94) return 999.0;
	vec2 rest = max(contact.xy,frame.xy-contact.xy);
	float horizon = length(rest)+85.0;
	float progress = clamp(min(clock.z/1.61,(3.94-clock.z)/1.59),0.0,1.0);
	float smoke = turbulence(0.033*p+clock.w*9.0);
	float rough = turbulence(0.087*p+1.57*smoke);
	float ash = turbulence(0.32*p+2.86*rough);
	return length(contact.xy-p)+37.0*(smoke-0.5)+22.0*(rough-0.5)+9.0*(ash-0.5)+24.0-horizon*progress;
}

vec3 fringe(float d) {
	return vec3(1.49,1.13,0.39)*peak(d*0.26)
		+vec3(1.29,0.244,0.012)*peak((d-0.32)*0.081)
		+vec3(0.65,0.049,0.003)*peak(d*0.024);
}
