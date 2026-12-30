shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform mat3 to_scan;
uniform vec4 wick; // left torch, right torch, phase, the first knock
varying vec3 site;

void vertex() { site = to_scan*VERTEX; }

float flame(vec3 p, vec3 n) {
	float inverse = inversesqrt(max(.0001,dot(p,p)));
	float key = max(0.,dot(n,p)*inverse);
	return key*key*min(1.48,5.23*inverse*inverse);
}

void fragment() {
	vec3 n = (FRONT_FACING ? NORMAL : -NORMAL)*inversesqrt(max(.00001,dot(NORMAL,NORMAL)));
	float left = flame(vec3(-1.77,-1.81+.14*sin(wick.z*4.3),-5.818)-VERTEX,n);
	float right = flame(vec3(1.74,-1.96+.173*sin(wick.z*6.2),-6.243)-VERTEX,n);
	float light = left*wick.x*wick.x+.779*right*wick.y*wick.y;
	light *= smoothstep(.032,.59,COLOR.r);
	vec3 rgb = vec3(.258,.087,.014)*light;
	if (wick.w>.001) {
		// eye_deep and eye_front of the bear scan. The first flicker
		// catches the actual floor of the socket before its chipped lip.
		vec3 inside = vec3(.2093,.0295,-.0387);
		vec3 rim = vec3(.3501,.0717,.0317);
		vec3 bone = vec3(abs(site.x),site.yz);
		vec3 trench = bone-inside;
		vec3 ray = rim-inside;
		float t = clamp(dot(trench,ray)/dot(ray,ray),0.,1.);
		float r = length(trench-ray*t);
		float low = 1.-smoothstep(.049,.173,r);
		float pupil = 1.-smoothstep(.031,.158,length(trench));
		float catch_light = low*(1.-.75*t)*(.93+.117*sin(wick.z*18.6));
		rgb += vec3(.86,.279,.063)*wick.w*(.76*catch_light+.43*pupil);
	}
	ALBEDO = rgb;
	ALPHA = 1.;
}
