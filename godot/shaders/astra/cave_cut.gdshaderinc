// In layout points, mirrored once for a left-hand strike. A single nail
// travels from the case through the divider into the rock beneath it.
uniform vec4 hit; // age from contact, hand, width, depth of panel
uniform vec3 light;

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.0919,.1137));
	v += dot(v,v.zyx+31.71);
	return fract((v.x+v.z)*v.y);
}

float sat(float v) { return clamp(v,0.,1.); }

float nail_at(float x, float y) {
	float middle = hit.z*.854-.40*y-y*y*(y>0.?.00375:-.00158);
	return (x-middle)/(23.5+.026*y);
}

// (distance from the nail, time since it passed, opening, closure).
vec4 cut(float f, float id, float y, float grit, float nick) {
	float dt = hit.x-(y+id*id*4.9-id*1.48)/737.;
	float closing = 6.58-max(-6.,y)*.00663-id*.061;
	float mend = smoothstep(closing-.50,closing,hit.x);
	float open = smoothstep(-.012,.021,dt)*(1.-mend);
	float scar = .59*nick+grit+.53*sin(.27*y+1.8*id);
	float dist = (f-id)*(23.5+.026*y)+scar*mix(.19,1.,smoothstep(5.,21.,y));
	return vec4(dist,dt,open,mend);
}

float chatter(float y, float id) {
	return sin(.142*y+1.84*id)+.45*sin(.78*y-id*1.64);
}

// Inset into the actual rounded divider (find_frame.py). Its first five
// points are metal. At the bend, the outermost nail enters the rock later.
float inset(float edge, float y) {
	return 27.-length(max(vec2(27.)-vec2(edge,y),vec2(0.)));
}

float margin(vec4 k, float id, float rough, float fleck) {
	float width = 1.43-.13*abs(id)+.32*(fleck-.5)+.14*(rough-.5);
	return abs(k.x)-width*k.z;
}

// Pull down just the edges of a cut. One edge rolls up towards the light.
// Both reliefs reach zero *before* the next cut, including during healing.
vec2 buckle(float dist, float id, float inset_y, float open) {
	float d = abs(dist);
	float twist = sin(1.94*id+.35);
	float crumple = 1.-smoothstep(.85,7.9+1.23*twist,d);
	float ridge = (1.-smoothstep(1.53,4.51+1.08*twist,d))*smoothstep(-.62,.76,dist);
	float curled = (1.-smoothstep(.2,4.75,inset_y))*ridge;
	float depth = open*(1.-smoothstep(5.2,11.,inset_y));
	float draw = crumple*(.88+.34*cos(3.88*id))+.48*ridge;
	return depth*vec2(-.43*draw+.32*ridge,draw-(2.96+.93*twist)*curled);
}
