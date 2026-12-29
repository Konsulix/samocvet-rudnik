// Card points. Clock is elapsed time, cycle time, age of touch and seed.
uniform vec4 frame = vec4(350.0,570.0,400.0,24.0);
uniform vec4 window = vec4(5.0,5.0,340.0,422.0);
uniform vec4 clock = vec4(0.0,0.0,100.0,0.5);
uniform vec3 contact = vec3(0.0);

float hash21(vec2 a) {
	vec3 q = fract(vec3(a.xyx)*vec3(0.1031,0.11369,0.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

float peak(float t) {
	float k = max(0.0,1.0-abs(t));
	return k*k*k;
}

float envelope(float t, float a, float b, float c, float d) {
	return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t));
}

// Signed cross-section of the closest piece of metal, including the sill.
float brass(vec2 p) {
	vec2 g = abs(p-0.5*frame.xy)-0.5*frame.xy+frame.w;
	float outer = frame.w - (length(max(g,vec2(0.0))) + min(0.0,max(g.x,g.y)));
	float r = frame.w+3.0;
	vec2 h = vec2(abs(p.x-0.5*frame.x)-0.5*frame.x+r,frame.z+r-p.y);
	float inner = h.y > 0.0 ? r-length(max(h,vec2(0.0))) : r;
	return abs(outer-2.5) < abs(inner-2.5) ? outer : inner;
}
