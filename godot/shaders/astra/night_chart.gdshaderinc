// The studio and the lining have separate clips. Both measure the sky in
// the same card coordinates, including when a second row of badges appears.
uniform vec4 frame = vec4(350.0,568.0,405.0,0.0);
uniform bool paper = false;
uniform bool split = false;
// radians, angle exposed by the shutter, clock, dimming during ignition
uniform vec4 turn = vec4(0.0);
// light above the lettering, in points, z = elevation, w = irradiance
uniform vec4 sun = vec4(0.0,0.0,150.0,0.0);
uniform vec3 wave = vec3(0.0,0.0,-5.0);

mat2 roll(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c,s),vec2(-s,c));
}

vec2 pole() {
	if (split && paper) return vec2(frame.x*.53, mix(frame.z,frame.y,.42));
	return vec2(frame.x*.496,frame.z*.565);
}

float theta() {
	return turn.x * (paper && split ? .55 : 1.0);
}

// A circular gravity wave expands through the inlay. The stars move
// with its leading crest and slip back behind it.
vec2 crest(vec2 p) {
	float r = length(p-wave.xy);
	float t = wave.z;
	float k = smoothstep(0.,.042,t)*(1.-smoothstep(.38,1.22,t));
	float x = (r - (12. + 397.*t - 69.*t*t)) / (7.5+max(t,0.)*14.);
	float first = exp2(-x*x);
	float back = exp2(-.84*(x+1.91)*(x+1.91));
	return k*vec2(first-.57*back,first+.31*back);
}
