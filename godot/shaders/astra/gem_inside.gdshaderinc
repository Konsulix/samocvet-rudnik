// All inclusions share a single sight line through the polished window.
// The spectral paths that light the pavilion stay independent of this ray.
uniform mat3 inner_axes;
uniform vec4 inner_origin; // centre, inverse girdle radius
uniform bool has_plume = false;
uniform vec4 plume;
uniform sampler2D fibres : repeat_disable, filter_linear_mipmap;

// The demantoid's three fans meet at the chromite grain. Intersect their
// planes separately, so a turn parts the strands all the way up the bow.
vec4 horsetail(vec3 p, vec3 d, float reach, mat3 frame) {
	vec3 u = vec3(plume.xy,0.0);
	vec3 v = vec3(-plume.y,plume.x,0.0);
	vec3 s = vec3(dot(p,u)+0.13,dot(p,v)+0.33,p.z-plume.z+0.17);
	vec3 ray = vec3(dot(d,u),dot(d,v),d.z);
	vec3 a = vec3(-0.39,0.17,0.45);
	vec3 b = vec3(-0.145,-0.025,0.22);
	vec3 den = vec3(ray.z)+ray.x*a+ray.y*b;
	vec3 safe = mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),den))*max(abs(den),vec3(0.05));
	vec3 t = -(s.z+s.x*a+s.y*b)/safe;
	vec3 cover = smoothstep(vec3(0.0),vec3(0.048),min(t,reach-t))*smoothstep(vec3(0.12),vec3(0.48),abs(den));
	t = clamp(t,vec3(0.0),vec3(reach));
	vec3 h = s.y+ray.y*t;
	vec3 bow = h*(0.43-1.11*h);
	vec3 x = 0.385 + (s.x+ray.x*t+bow)*plume.w;
	vec3 y = 0.79 - h*0.99;
	vec3 hair = vec3(texture(fibres,vec2(x.x,y.x)).r,
	                 texture(fibres,vec2(x.y,y.y)).g,
	                 texture(fibres,vec2(x.z,y.z)).b);
	vec3 weight = hair*cover*exp2(-0.74*t);
	float fill = dot(weight,vec3(1.0,0.86,0.77));
	// A strip light travels across each fan at a different height.
	float glance = dot(frame*u,vec3(-0.62,0.53,0.57));
	vec3 phase = 13.0*h+5.0*x+vec3(1.2,3.8,5.1)+glance*8.0+ray.x*4.0;
	vec3 shine = 0.5+0.5*cos(phase);
	float silk = dot(shine,weight)/max(0.001,dot(weight,vec3(1.0)));
	vec3 gold = mix(vec3(0.57,0.19,0.018),vec3(1.32,0.74,0.15),silk);
	gold += vec3(1.21,1.05,0.62)*smoothstep(0.80,1.0,silk);
	float alpha = 1.0-exp2(-4.6*fill);
	float r = length(s+ray*clamp(-dot(s,ray),0.0,reach));
	float grain = 1.0-smoothstep(0.016,0.037,r);
	return vec4(mix(gold,vec3(0.076,0.03,0.008),grain),max(grain,alpha));
}

vec3 through_window(vec3 light, vec3 p, vec3 incident, vec3 n, mat3 world, vec3 dye) {
	// Borrow the table normal across the crown to keep one coherent
	// image. At a grazing angle restore the actual facet's refraction.
	vec3 up = inner_axes[2];
	float crown = smoothstep(0.36,0.75,dot(n,up))*smoothstep(0.18,0.73,-dot(incident,up));
	vec3 lens = mix(n,up,0.84*crown);
	lens *= inversesqrt(max(dot(lens,lens),0.0001));
	vec3 ray = refract(incident,lens,0.56);
	float travel;
	next_face(p,ray,travel);
	vec3 start = transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w;
	vec3 dir = transpose(inner_axes)*ray;
	float reach = travel*inner_origin.w;
	vec4 layer = horsetail(start,dir,reach,world*inner_axes);
	float facing = smoothstep(0.04,0.45,-dot(incident,n));
	float transmission = facing*(0.44+0.56*crown);
	vec3 tint = mix(vec3(1.0),dye,0.13);
	return mix(light,layer.rgb*tint+light*0.15,layer.a*transmission);
}
