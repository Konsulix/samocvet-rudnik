// The same phase drives both the sky and its reflection in hand-cut facets.
uniform vec2 lean = vec2(0.0);
uniform vec2 summit = vec2(165.0,140.0);

vec3 ion(float t) {
	float season = 0.5+0.5*sin(6.28*clock.w+0.52*sin(clock.x*0.54));
	vec3 lower = mix(vec3(0.008,0.94,0.56),vec3(0.09,1.0,0.21),season);
	vec3 upper = mix(vec3(0.20,0.095,0.86),vec3(0.94,0.048,0.48),season);
	float hue = smoothstep(0.0,0.97,t);
	vec3 mid = mix(vec3(0.035,0.61,0.93),vec3(0.05,0.81,0.57),season);
	return mix(mix(lower,mid,smoothstep(0.0,0.54,hue)),upper,smoothstep(0.32,1.0,hue));
}

float breath() {
	return 0.84+0.21*cos(clock.x*0.8726646-2.1)+0.4*contact.z;
}

float arc(vec2 p) {
	return peak((length(p-contact.xy)-(3.0+190.0*clock.z))/57.0);
}

float column(vec2 p) {
	float h = contact.y-p.y;
	float shift = 22.0*sin(h*0.014+clock.x)-22.0*sin(clock.x);
	float axis = mix(contact.x,summit.x,smoothstep(0.0,130.0,h))+shift;
	float width = 17.0+0.40*abs(h);
	float body = peak((p.x-axis)/width);
	return body * contact.z * envelope(h,-42.0,0.0,335.0,440.0)*smoothstep(41.0,84.0,p.y);
}

float linear_noise(float x) {
	float k = floor(x);
	return mix(hash21(vec2(k,5.4)),hash21(vec2(k+1.0,5.4)),smoothstep(0.0,1.0,fract(x)));
}

float stars(vec2 p,float radius,float freq) {
	vec2 z = p*vec2(1.0,1.24)*freq+clock.w*55.0;
	float star = hash21(floor(z));
	vec2 pin = fract(z)-0.25-0.5*fract(star*vec2(41.8,913.5));
	float falloff = dot(pin,pin)*radius;
	float beam = exp2(-falloff*11.0)+0.091*exp2(-falloff*0.96);
	float twinkle = 0.64+0.35*cos(clock.x*(star*2.7+0.4)+star*265.0);
	return beam*smoothstep(0.902,0.999,star)*twinkle;
}
