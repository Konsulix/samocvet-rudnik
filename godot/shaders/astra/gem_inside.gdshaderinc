// All inclusions share a single sight line through the polished window.
// The spectral paths that light the pavilion stay independent of this ray.
uniform mat3 inner_axes;
uniform vec4 inner_origin; // centre, inverse girdle radius
uniform bool has_plume = false;
uniform bool has_rutile = false;
uniform float rutile_depth;
#include "res://shaders/astra/common/rutile.gdshaderinc"
uniform vec4 plume;
uniform sampler2D fibres : repeat_disable, filter_linear_mipmap;

// The demantoid's three fans meet at the chromite grain. Intersect their
// planes separately, so a turn parts the strands all the way up the bow.
vec4 horsetail(vec3 p, vec3 d, float reach, mat3 frame, float front) {
	vec3 u = vec3(plume.xy,0.0);
	vec3 v = vec3(-plume.y,plume.x,0.0);
	vec3 s = vec3(dot(p,u)+0.08,dot(p,v)+0.37,p.z-plume.z);
	vec3 ray = vec3(dot(d,u),dot(d,v),d.z);
	vec3 a = vec3(-0.39,0.17,0.45);
	vec3 b = vec3(-0.145,-0.025,0.22);
	vec3 den = vec3(ray.z)+ray.x*a+ray.y*b;
	vec3 safe = mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),den))*max(abs(den),vec3(0.05));
	vec3 t = -(s.z+s.x*a+s.y*b)/safe;
	vec3 cover = smoothstep(vec3(0.0),vec3(0.048),min(t,reach-t))*smoothstep(vec3(0.12),vec3(0.48),abs(den));
	t = clamp(t,vec3(0.0),vec3(reach));
	vec3 h = s.y+ray.y*t;
	vec3 bow = h*(0.43-1.11*h)+h*h*vec3(0.08,-0.05,0.02);
	vec3 x = 0.385 + (s.x+ray.x*t+bow)*plume.w;
	vec3 y = 0.79 - h*0.99;
	// Keep the near fan in focus. A longer path through the glass
	// softens the fine strands without widening the whole plume.
	vec3 depth = smoothstep(vec3(0.08),vec3(0.43),t)*front;
	vec3 blur = 0.42*depth;
	vec3 hair = vec3(texture(fibres,vec2(x.x,y.x),blur.x).r,
	                 texture(fibres,vec2(x.y,y.y),blur.y).g,
	                 texture(fibres,vec2(x.z,y.z),blur.z).b);
	// Some outer fibres run off the edge of the source scan.
	cover *= smoothstep(vec3(0.0),vec3(0.07),min(min(x,1.0-x),y));
	vec3 weight = hair*cover*exp2(-0.88*t-0.52*depth);
	float fill = dot(weight,vec3(1.0,0.86,0.77));
	// A strip light travels across each fan at a different height.
	float glance = dot(frame*u,vec3(-0.62,0.53,0.57));
	vec3 phase = 13.0*h+5.0*x+vec3(1.2,3.8,5.1)+glance*8.0+ray.x*4.0;
	vec3 shine = 0.5+0.5*cos(phase);
	float silk = dot(shine,weight)/max(0.001,dot(weight,vec3(1.0)));
	vec3 gold = mix(vec3(0.47,0.13,0.009),vec3(1.25,0.64,0.09),silk);
	gold += vec3(1.6,1.42,0.83)*smoothstep(0.76,1.0,silk);
	float alpha = 1.0-exp2(-4.4*fill);
	alpha *= 1.0-front*0.27*smoothstep(0.24,0.76,h.y);
	// A chipped dark seed with one polished edge, at the common root.
	vec3 q = s+ray*clamp(-dot(s,ray),0.0,reach);
	float r = dot(abs(q),vec3(0.8,1.0,0.91))+0.27*q.x-0.18*q.y;
	float grain = 1.0-smoothstep(0.021,0.031,r);
	vec3 ore = vec3(0.026,0.012,0.006)+gold*smoothstep(0.004,0.014,q.y-0.55*q.x)*0.63;
	return vec4(mix(gold,ore,grain),max(grain,alpha));
}

// In the table view, let the same pavilion return that lights the
// surrounding glass light the metal. Bright facets shine through it.
vec3 lit_metal(vec3 light, vec3 metal, float front, float leak) {
	float energy = dot(light,vec3(0.24,0.65,0.11));
	float glow = smoothstep(0.02,0.38,energy);
	vec3 lit = metal*vec3(0.94,1.08,1.12)*(0.68+0.68*glow);
	return mix(metal+leak*light,lit+light*(0.39+0.46*glow),front);
}

vec3 through_window(vec3 light, vec3 p, vec3 incident, vec3 n, mat3 world, vec3 dye) {
	// Borrow the table normal across the crown to keep one coherent
	// image. At a grazing angle restore the actual facet's refraction.
	vec3 up = inner_axes[2];
	// Even the steep wedges of a rose (normal.y = 0.48) share the
	// dome's image. The vertical girdle keeps its own normal.
	float crown = smoothstep(0.08,0.48,dot(n,up))*smoothstep(0.10,0.49,-dot(incident,up));
	float back = smoothstep(0.20,0.61,-dot(n,up))*smoothstep(0.30,0.82,dot(incident,up));
	vec3 lens = mix(mix(n,-up,0.84*back),up,0.92*crown);
	lens *= inversesqrt(max(dot(lens,lens),0.0001));
	vec3 ray = refract(incident,lens,0.56);
	float travel;
	next_face(p,ray,travel);
	vec3 start = transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w;
	vec3 dir = transpose(inner_axes)*ray;
	float reach = travel*inner_origin.w;
	float facing = smoothstep(0.04,0.45,-dot(incident,n));
	float transmission = facing*(0.44+0.56*crown);
	float front = crown*smoothstep(0.66,0.92,-dot(incident,up));
	vec3 tint = mix(vec3(1.0),dye,0.13);
	mat3 frame = world*inner_axes;
	if (has_plume) {
		vec4 layer = horsetail(start,dir,reach,frame,front);
		light = mix(light,lit_metal(light,layer.rgb*tint,front,0.15),layer.a*transmission);
	}
	if (has_rutile) {
		float pixel = max(0.001,0.48*length(fwidth(start)));
		vec4 spray = rutile(start+vec3(0,0.94,-rutile_depth),dir,reach,pixel,frame,0.59+0.88*front);
		vec3 metal = spray.rgb*tint*vec3(0.82,0.65,0.49);
		light = mix(light,lit_metal(light,metal,front,0.0),spray.a*transmission);
	}
	return light;
}
