// The mesh is already a curved, overlapping wing in the high pose.
// UV2 marks how far to follow the ulna and then the hand. Pin each
// shaft to its own bone, the outer web follows the air a moment later.
uniform float stroke = -10.;
uniform float hand = 1.;
uniform float roll = 0.;
const vec3 SHOULDER = vec3(6.,-3.,0.);
const vec3 ELBOW = vec3(48.,25.,-20.);
const vec3 WRIST = vec3(82.,108.,9.);

mat3 around_x(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(1.,0.,0.),vec3(0.,c,s),vec3(0.,-s,c));
}
mat3 around_y(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(c,0.,-s),vec3(0.,1.,0.),vec3(s,0.,c));
}
mat3 around_z(float a) {
	float c = cos(a), s = sin(a);
	return mat3(vec3(c,s,0.),vec3(-s,c,0.),vec3(0.,0.,1.));
}

vec3 flying(vec3 original, inout vec3 n, float t_web, vec3 grain, vec2 joints, float clock, float span, out vec2 air_lift) {
	float t = clamp(t_web,0.,1.);
	float seed = grain.r;
	float kind = grain.g;
	float rank = grain.b;
	float flight = 1.-smoothstep(.15,.55,kind);
	float finger = 1.-smoothstep(.02,.13,kind);
	float left = hand*.5+.5;
	float k = clock-.032*left;
	float lag = t*t*(.011+.061*flight+.044*finger*rank+.014*seed);
	float arm = k-lag*.42;
	float elbow = k-.054-lag*.72;
	float wrist = k-.103-lag;
	float tucked = 1.-smoothstep(.002,1.08,arm);
	float reach = smoothstep(.47,1.33,arm)*(1.-smoothstep(1.42,1.89,arm));
	float fold = 1.-smoothstep(.05,1.20,elbow);
	float unfurl = 1.-smoothstep(.13,1.16,wrist);
	float blow = smoothstep(1.424,1.921,arm);
	float drive = smoothstep(1.409,1.923,elbow);
	float follow = smoothstep(1.376,1.944,wrist);
	float stop = peak((arm-1.955)*9.1);
	float air = peak((arm-1.693)*5.75)-.49*peak((arm-2.043)*9.);
	float bow = peak((arm-.661)*3.16);
	vec3 p = original;
	air_lift = vec2(air,reach);
	float turn = -.97*unfurl+.138*reach-.17*follow;
	float dip = -1.02*unfurl+.13*reach+.28*air-.056*follow;
	float loose = sin(11.9*arm+seed*3.1+t*3.4+hand)*(.07+.22*bow+.66*abs(air));
	// Feather twists about its own quill. The last fingers cup into the
	// air at the end of the downstroke and spring back after the wrist.
	float flex = t*t*(flight+.25)*(.6*loose+air-.35*bow);
	p.z += flex*(7.3+4.*rank);
	p.y += flex*(5.+rank*7.6)+t*loose*1.63;
	p.x += flex*(3.+1.3*seed);
	n = around_x(flex*.24)*n;
	mat3 palm = around_z(turn)*around_y(.48*unfurl+.089*hand-.23*air)*around_x(dip);
	p = mix(p,WRIST+palm*(p-WRIST),joints.y);
	n = mix(n,palm*n,joints.y);
	mat3 forearm = around_z(.55*fold-.275*drive-.054*reach)*around_y(.46*fold+.16*air)
		*around_x(-.24*fold-.15*reach+.14*drive);
	p = mix(p,ELBOW+forearm*(p-ELBOW),joints.x);
	n = mix(n,forearm*n,joints.x);
	mat3 armature = around_z(-1.04*tucked+.108*reach-1.265*blow-.154*stop+roll)
		*around_y(.91*tucked-.27*blow+.028*hand)*around_x(.24*bow-.17*air);
	p = SHOULDER+armature*(p-SHOULDER);
	n = armature*n;
	float ash = smoothstep(1.818,2.67,k-.09*seed);
	p += vec3(42.+58.*seed,-73.-103.*span,36.*seed)*ash;
	p.x *= hand;
	n.x *= hand;
	n = unit(n);
	return p;
}
