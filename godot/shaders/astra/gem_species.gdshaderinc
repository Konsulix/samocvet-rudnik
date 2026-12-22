// Distances in girdle radii. Return zero coverage at either glass
// boundary, including the moving cuts and the shallow back of a rose.
float sheet_ray(vec3 p, vec3 d, vec3 n, float level) {
	float den = dot(d,n);
	return abs(den)<0.055 ? -1.0 : (level-dot(p,n))/den;
}

float sheet_mask(float t, float reach) {
	return smoothstep(0.0,0.038,min(t,reach-t));
}

#ifdef GEM_JARDIN
uniform sampler2D jardin : repeat_enable, filter_linear_mipmap;
#endif
#ifdef GEM_SILK_MAP
uniform sampler2D silk_map : repeat_disable, filter_linear_mipmap;
#endif

#ifdef GEM_TRAPICHE
uniform float section_tint;
// Project the six expanding carbon seams on the same three axes as the
// beryl section. Around the young hexagon each pair meets at a corner.
vec3 trapiche_star(vec3 light, vec3 p, vec3 d, float reach, float visibility) {
	float t = sheet_ray(p,d,vec3(0.016,-0.032,1),0.065);
	if (t<=0.0 || t>=reach) return light;
	vec2 q = (p+d*t).xy;
	float k = section_tint;
	vec4 dust = textureLod(jardin,q*0.91+k,1.3);
	vec4 grit = textureLod(jardin,q*2.15-k,1.5);
	float a = 0.26+0.93*k;
	q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
	q += 0.023*(dust.rg-0.5)+0.011*(grit.rg-0.5);
	vec3 coord = abs(vec3(q.x,0.5*q.x+0.866025*q.y,0.5*q.x-0.866025*q.y));
	float spoke = min(coord.x,min(coord.y,coord.z));
	float r = max(coord.x,max(coord.y,coord.z));
	float margin = r-(0.094+0.10*k);
	float ore = 0.69*dust.b+0.24*grit.g+0.26*dust.a;
	float seam = spoke-0.019-0.062*max(0.0,margin)-0.02*ore;
	float ink = min(max(seam,-margin),abs(margin)-0.017-0.017*grit.b);
	float carbon = 1.0-smoothstep(-0.013,0.018,ink+0.024*(ore-0.54));
	float edge = 1.0-smoothstep(0.0,0.046,abs(ink-0.024));
	float window = 1.0-smoothstep(0.46,0.74,r);
	vec3 green = light*(0.68+0.42*ore)+vec3(0.031,0.156,0.068)*(0.51+0.67*edge+0.22*ore);
	vec3 black = vec3(0.002,0.009,0.004)+vec3(0.08,0.043,0.016)*grit.a*grit.a;
	green = mix(green,black+light*0.061,carbon);
	return mix(light,green,visibility*sheet_mask(t,reach)*window);
}
#endif

#ifdef GEM_SILK
// As in the rough, a pair of fibre beds catches the strip light at
// different depths. The returning stripe moves across the tubes.
vec3 cats_eye(vec3 light, vec3 p, vec3 d, vec3 eye, float reach, float visibility) {
	float shift = -0.78*eye.x+0.19*(fract(seed)-0.5);
	float band = 0.0;
	for (int i=0; i<2; i++) {
		float j = float(i);
		float t = sheet_ray(p,d,vec3(-0.094-0.037*j,0.062,1),0.115-0.175*j);
		if (t<=0.0 || t>=reach) continue;
		vec2 q = (p+t*d).xy;
		float h = textureLod(silk_map,0.5+q*vec2(0.55-1.11*j,0.58),0.91).b;
		float x = q.x+shift*(1.0+0.14*j)+(0.06+0.26*fract(seed))*q.y+0.055*q.y*q.y;
		float gleam = exp2(-x*x*(256.0-127.0*j))+0.32*exp2(-x*x*26.0);
		float mask = (1.0-smoothstep(0.46,0.81,length(q)))*sheet_mask(t,reach);
		band += mask*(0.34+0.84*h)*gleam*(1.0-0.51*j);
	}
	return light+visibility*band*vec3(0.94,0.81,0.44);
}
#endif
