// The same phase drives both the sky and its reflection in hand-cut facets.
vec3 ion(float t) {
	return mix(vec3(0.055,1.0,0.4),vec3(0.32,0.15,1.0),smoothstep(0.0,0.96,t));
}

float breath() {
	return 0.85+0.18*cos(clock.x*0.8726646-2.1)+0.4*contact.z;
}

float arc(vec2 p) {
	return peak((length(p-contact.xy)-(3.0+190.0*clock.z))/57.0);
}
