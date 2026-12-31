uniform vec2 lean;
uniform vec3 activity; // azimuth of the brightest fold, energy, cyan fraction
uniform vec4 green;
uniform vec4 crown_tint;
uniform vec3 previous = vec3(0.0,0.0,-100.0);

float linear_noise(float x) {
	float k = floor(x);
	return mix(hash21(vec2(k,5.4)),hash21(vec2(k+1.0,5.4)),smoothstep(0.0,1.0,fract(x)));
}

vec3 ion(float h) {
	vec3 middle = mix(vec3(0.044,0.78,0.57),vec3(0.055,0.68,0.94),activity.z);
	return mix(mix(green.rgb,middle,smoothstep(0.0,0.24,h)),crown_tint.rgb,smoothstep(0.15,0.47,h));
}

float crest(float x) {
	float d = (x-activity.x)*5.5;
	return exp2(-d*d);
}

// Card coordinates, shared by the brass, the facets and the actual sky.
float wave(vec2 delta, float age) {
	float d = (length(delta)-205.0*age)/47.0;
	return exp2(-d*d)*envelope(age,0.0,0.13,1.34,2.52);
}

float arc(vec2 p) {
	return max(wave(p-contact.xy,clock.z),wave(p-previous.xy,clock.x-previous.z));
}

vec2 on_card(vec2 uv) {
	return window.xy+vec2(window.z,frame.z)*uv;
}
