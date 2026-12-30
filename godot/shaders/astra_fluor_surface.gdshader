shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

// A separate, linear exposure. Red carries light, green its deep component,
// blue identifies the surface for the fine bevel in the final exposure.
uniform int habit; // 0 matrix, 1 quartz, 2 amethyst, 3 fluorite, 4 calcite, 5 bone, 6 metal, 7 opaque, 8 accessory, 9 agate
uniform vec4 widths[16];
uniform vec4 crowns[16];
uniform vec4 axes[30];
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 offset;
uniform bool repaired;
uniform bool partial;
uniform vec3 center;
uniform vec3 half_size;
uniform float span;
uniform mat3 frame_basis;
uniform bool mounted_sections;
uniform float uv_scale;
uniform bool young;
varying vec3 site;
varying vec3 axis;
varying vec4 cell;
varying flat vec4 spin;

void vertex() {
	site = VERTEX;
	axis = NORMAL;
	cell = CUSTOM0;
	spin = CUSTOM1;
	if (habit==9) site = mounted_sections ? cell.xyz : transpose(frame_basis)*VERTEX;
}

vec3 unit(vec3 v) { return v*inversesqrt(max(dot(v,v),0.0000001)); }
float high(vec3 x) { return max(max(x.x,x.y),x.z); }
float low(vec3 x) { return min(min(x.x,x.y),x.z); }
float sq(float x) { return x*x; }
float lobe(float x) { return 1.0/(1.0+x*x); }
float hash(vec3 p) {
	p = fract(p*vec3(0.1031,0.11369,0.13787));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

vec3 triplet(vec3 p) {
	return vec3(p.x,-0.5*p.x+0.8660254*p.z,-0.5*p.x-0.8660254*p.z);
}

mat3 rhomb(vec3 a) {
	vec2 b = -0.5*a.xz;
	vec2 c = vec2(a.z,-a.x)*0.8660254;
	return mat3(a,vec3(b.x+c.x,a.y,b.y+c.y),vec3(b.x-c.x,a.y,b.y-c.y));
}

// Clip the refracted sightline to the crystal. A narrower replica of
// the same hull is buried in it at each pause in growth.
float exit_time(vec3 slack, vec3 speed) {
	return low(mix(vec3(50.0),slack/max(speed,vec3(0.00001)),step(vec3(0.00001),speed)));
}

float chord(vec3 a,vec3 b,vec3 width) {
	return low((width-sign(b)*a)/max(abs(b),vec3(0.00001)));
}

vec2 growth(vec3 p, vec3 d, int id, vec4 attr, float radius) {
	float h = max(0.1,abs(cell.w));
	vec3 u = p;
	vec3 v = d;
	float travel;
	float crown = 0.0;
	if (habit<=2) {
		vec4 r = vec4(vec3(0.8660254),0.0);
		vec4 cap = vec4(0.0,0.0,1.275,1.275);
		float delay = 0.5*attr.b;
		if (habit==1 && !young) {
			r = widths[id];
			cap = crowns[id];
			delay = 0.0;
		}
		vec3 a = triplet(p);
		vec3 b = triplet(d);
		vec3 q = a-triplet(vec3(cap.x,0,cap.y));
		travel = chord(a,b,r.xyz);
		travel = min(travel,exit_time(h-p.y-q*cap.z,d.y+b*cap.z));
		travel = min(travel,exit_time(h-p.y+q*cap.w+delay,d.y-b*cap.w));
		if (d.y< -0.0001) travel = min(travel,-p.y/d.y);
		u = a/max(r.xyz,vec3(0.1));
		v = b/max(r.xyz,vec3(0.1));
		vec3 inside = q+b*(0.39*max(travel,0.0));
		crown = (p.y+0.39*max(travel,0.0)*d.y+high(max(inside*cap.z,-inside*cap.w-delay)))/h;
	} else if (habit==4 && !young) {
		int i = min(id,9)*3;
		mat3 m = rhomb(axes[i].xyz);
		m[1] *= axes[i+1].w;
		m[2] *= axes[i+2].w;
		u = p*m;
		v = d*m;
		travel = chord(u,v,vec3(1));
		for (int j=1; j<=2; j++) {
			mat3 extra = rhomb(axes[i+j].xyz);
			travel = min(travel,chord(p*extra,d*extra,vec3(1)));
		}
	} else if (habit==3 && cell.w<1.5) {
		vec3 a = vec3(p.x+p.y-p.z,p.y+p.z-p.x,p.z+p.x-p.y)/h;
		vec3 b = vec3(d.x+d.y-d.z,d.y+d.z-d.x,d.z+d.x-d.y)/h;
		u = a;
		v = b;
		float w = dot(p,vec3(1))/h;
		float rate = dot(d,vec3(1))/h;
		travel = min(chord(u,v,vec3(1)),(1.0-sign(rate)*w)/max(abs(rate),0.00001));
	} else {
		if (habit==4) {
			u.y = p.y/h-0.5;
			v.y /= h;
		}
		travel = chord(u,v,vec3(1));
	}

	travel = clamp(travel,0.0,3.8);
	vec3 mid = u+0.43*travel*v;
	vec3 far = u+0.86*travel*v;
	float seed = attr.r;
	float wide = high(abs(mid));
	float zone = max(wide,crown);
	float shell = high(abs(far));
	float shift = 0.042*(seed-0.5);
	float fog = texture(grain,mid.xy*0.39+mid.z*vec2(-0.19,0.22)+seed).r;
	float inclusions = texture(grain,far.xz*1.04+far.y*vec2(0.28,0.63)).g;
	zone += shift+0.028*(fog-0.5);
	float footprint = clamp(fwidth(zone),0.002,0.13);
	float band = 0.56*lobe((zone-0.66)/(0.042+0.4*footprint))
		+0.41*lobe((zone-0.81)/(0.012+0.47*footprint))
		+0.24*lobe((zone-0.50)/(0.022+0.36*footprint));
	float phantom = lobe((shell-0.83+shift)*43.0);
	float width = clamp(0.42+radius*2.7,0.48,1.0);
	float thick = (0.12+0.88*smoothstep(0.0,1.85,travel))*width;
	float heart = (0.32+0.39*(1.0-smoothstep(0.25,0.88,wide)))*thick;
	float rim = habit==1 ? step(0.85,attr.b) : habit==2 ? smoothstep(0.18,0.37,attr.a) : 0.0;
	float layers = (band+0.28*phantom)*(0.29+0.71*thick);
	float density = 0.57+0.48*fog+0.31*inclusions;
	return vec2((heart+layers)*density+0.27*rim,heart*(0.63+0.37*fog));
}

vec4 relief(vec3 p,vec3 w) {
	return texture(grain,p.yz)*w.x+texture(grain,p.zx)*w.y+texture(grain,p.xy)*w.z;
}

void fragment() {
	vec3 n = unit(NORMAL);
	float incidence = clamp(dot(n,VIEW),0.0,1.0);
	float rim = sq(1.0-incidence);
	vec3 p = site/span;
	vec3 w = axis*axis;
	vec2 light = vec2(0.0);
	float mark = 0.53+0.26*n.x+0.20*n.y;
	if (habit==0) {
		vec3 dust = p*83.0;
		float speck = smoothstep(0.968,1.0,hash(floor(dust)));
		float grain_size = 1.0-smoothstep(0.15,0.42,length(fract(dust)-0.5));
		light.x = speck*grain_size*0.81;
		mark = 0.0;
	} else if (habit<=4) {
		vec3 d = unit(transpose(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))*refract(-VIEW,n,0.65));
		d += 2.0*cross(-spin.xyz,cross(-spin.xyz,d)+spin.w*d);
		light = growth(cell.xyz,d,clamp(int(round(UV.x)),0,15),COLOR,UV.y);
		vec3 ray = reflect(-VIEW,n);
		float face = 0.46+0.52*smoothstep(-0.82,0.85,ray.x*0.88+ray.y*0.54)
			+0.27*lobe((ray.y-0.43*ray.x-0.27)*6.0);
		light *= face*(0.64+0.36*incidence)*(young ? 0.73 : 1.0);
		light.x += 0.05+0.18*rim;
		mark += 0.11*(COLOR.r-0.5);
	} else if (habit==5) {
		vec3 q = site+offset;
		w *= w;
		w /= max(0.0001,dot(w,vec3(1)));
		vec4 rock = relief(q*0.49,w);
		vec4 pores = relief(q*1.76,w);
		float hollow = smoothstep(0.05,0.49,COLOR.r);
		float crack = 1.0-smoothstep(0.025,0.065+0.8*fwidth(rock.g),rock.g);
		float vein = crack*(0.24+0.64*pores.r);
		if (repaired) {
			// Trace the three folds of the existing gold repairs (skull.gdshader).
			vec3 line = abs(fract(vec3(dot(q,vec3(2.07,0.75,-0.86)),
				dot(q,vec3(-1.32,2.38,1.04)),dot(q,vec3(0.78,1.06,2.53)))
				+0.21*rock.r+0.095*pores.r)-0.5);
			float weld = low(line);
			float coat = partial ? smoothstep(-0.02,0.02,UV2.x+0.125*(rock.r-0.5)
				+0.076*(pores.r-0.5)+0.103*crack-0.008) : 1.0;
			vein += 1.19*coat*(1.0-smoothstep(0.008,0.019+0.66*fwidth(weld),weld));
		}
		float pit = smoothstep(0.68,0.9,pores.b);
		float ridge = smoothstep(0.48,0.94,COLOR.g);
		float bone = 0.036+0.56*rim+0.60*vein+0.52*pit+0.25*ridge+0.09*UV.y;
		light = hollow*vec2(bone,0.46*vein+0.4*pit+0.09*ridge);
		mark *= hollow;
	} else if (habit==9) {
		// Read the agate's own relief map in the section plane.
		vec4 section = texture(grain,clamp(site.xy*uv_scale+0.5,vec2(0.002),vec2(0.998)));
		float band = abs(fract(7.0*section.r+0.18*section.g)-0.5);
		float vein = lobe(band/(0.042+0.4*fwidth(band)));
		light = vec2(0.075+0.47*vein+0.33*rim+0.21*section.r,0.30*vein);
	} else {
		vec4 ore = relief(site*1.52,w);
		float pit = smoothstep(0.61,0.88,ore.a);
		float vein = lobe((ore.r-0.43)*52.0);
		float seam = habit==6 ? (1.0-smoothstep(0.0,0.058,UV.x))*COLOR.b : 0.0;
		float line = 0.34*vein+0.44*pit+0.39*seam;
		float edge = 0.57*rim+0.18*lobe((incidence-0.32)*11.0);
		light = vec2(0.026+edge+line,line*0.72);
		if (habit==7) {
			float seam_ore = lobe((ore.g-0.48)*36.0);
			light += vec2(0.14*seam_ore+0.39*rim,0.15*seam_ore);
		}
		if (habit==8) {
			// Accessory minerals without a calibrated hull. Estimate a
			// chord in the part's own bounds, then shade by the real face.
			vec3 ray = unit(transpose(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))*refract(-VIEW,n,0.68));
			vec3 start = (site-center)/half_size;
			vec3 dir = ray/half_size;
			float len = max(0.0,chord(start,dir,vec3(1.0)));
			vec3 inside = start+0.44*len*dir;
			float zone = high(abs(inside))+0.075*(ore.r-0.5);
			float band = 0.48*lobe((zone-0.59)*16.0)+0.32*lobe((zone-0.77)*32.0);
			float mass = 0.09+0.42*smoothstep(0.0,0.32,len/span);
			float plane = 0.69+0.26*n.x+0.29*n.y;
			light = vec2((mass+band)*plane+0.18*rim,0.74*mass*plane);
		}
	}
	vec3 data = vec3(light,mark);
	ALBEDO = data*data;
}
