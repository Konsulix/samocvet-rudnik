shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The wheel and the card share the same clipped triangles. The same live
// planes bound the internal light paths, including the moving cuts.
uniform vec3 body : source_color;
uniform vec3 body2 : source_color;
uniform int matte_count;
uniform int habit_count;
uniform vec4 habit[16];
uniform float zone_k = 0.0;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
uniform float crust = 0.0;
uniform int count;
uniform vec4 shell[128];
uniform int n_target = 0;
uniform vec4 target[24];
uniform float pulse = 0.0;
uniform float flash = 0.0;
uniform float display = 0.0;
uniform float sweep = 1.0;
uniform float fresh = 10000.0;
uniform float polish = 1.0;
uniform vec3 touch;
uniform int break_count = 0;
uniform vec4 breaks[3];
uniform vec4 break_axis[3];
uniform vec3 impact;
uniform float shock = 0.0;
uniform float load_k = 0.0;
uniform float heat = 0.0;            // the wheel's heat in the stone (Lapidary): its lower side and its edges glow
uniform float stroke_score = 1.0;

varying vec3 point;
varying flat vec3 normal;
varying flat float face;

void vertex() {
	point = VERTEX;
	normal = NORMAL;
	face = UV2.x;
}

// The studio is a small dome around the cut. Point and direction both
// matter: a nearby window slides across a facet as the stone is turned.
float panel(vec2 p, vec2 extent, float penumbra) {
	vec2 d = abs(p) - extent;
	return 1.0 - smoothstep(-penumbra,penumbra,max(d.x,d.y));
}

vec3 studio_light(vec3 r) {
	const vec3 amber = vec3(1.0,0.78,0.52);
	const vec3 ice = vec3(0.58,0.81,1.0);
	float high = smoothstep(-0.15,0.64,r.y);
	float hood = smoothstep(0.58,0.94,r.z);
	vec3 sky = mix(ice*0.024,vec3(0.48,0.54,0.65),high);
	vec3 c = sky * (1.0-0.98*hood) * (0.32+0.68*abs(r.z));
	float under = smoothstep(-0.15,0.63,-r.y);
	vec3 beam = normalize(vec3(-0.47,0.75,0.46));
	float shade = dot(beam,r);
	float pocket = dot(r,normalize(vec3(0.3,0.85,-0.41)));
	c += vec3(1.0,0.75,0.9) * (0.46*smoothstep(0.18,1.0,pocket) + 2.2*smoothstep(0.93,0.995,pocket));
	c += vec3(0.67,0.75,1.0) * smoothstep(0.16,0.83,shade)*0.37;
	c += ice*under*0.49*max(0.0,1.0-abs(2.6*r.x-r.z));
	// Cross bars in the high arched window, a dark flag against the sky.
	vec2 w = vec2(r.z + 0.26*r.y, r.y - 0.26*r.z);
	float frame = panel(w - vec2(-0.03,0.17),vec2(0.54,0.65),0.033)*step(0.0,r.x);
	float bars = smoothstep(0.016,0.037,abs(w.x-0.1))*smoothstep(0.025,0.046,abs(w.y-0.31));
	c += ice*frame*bars*(0.26 + 2.7*high)*(0.35+0.95*smoothstep(-0.28,0.53,w.x));
	c *= 1.0-0.96*panel(r.xz-vec2(-0.24,0.17),vec2(0.17,0.55),0.026);
	// Broad silk over the bench, brass rim and hot core of the lamp.
	vec2 silk = vec2(r.x+0.38*r.y,r.y-0.38*r.x);
	float box = panel(silk-vec2(-0.34,0.12),vec2(0.45,0.38),0.048)*step(r.z,0.0);
	c += box * vec3(1.0,0.95,0.89)*(0.48+smoothstep(-0.17,0.5,silk.y)*1.32);
	float lamp = dot(r,normalize(vec3(-0.73,0.64,0.35)));
	c += amber * (0.8*smoothstep(0.76,0.95,lamp)+13.0*smoothstep(0.977,0.996,lamp));
	c += amber * 4.8 * (1.0-smoothstep(0.003,0.014,abs(lamp-0.94)));
	// Reflections off the steel and two small return lights near the lens.
	vec2 steel = vec2(r.x-0.31*r.z,r.z+0.31*r.x);
	c += mix(amber,ice,smoothstep(-0.3,0.2,r.x)) * step(r.y,0.0) * (
		panel(steel-vec2(0.24,0.29),vec2(0.51,0.16),0.026)*1.6 +
		panel(steel+vec2(0.41,0.36),vec2(0.095,0.51),0.045)*2.1);
	c += vec3(6.7,7.1,8.0) * smoothstep(0.977,0.997,dot(r,normalize(vec3(0.48,0.16,0.85))));
	c += vec3(9.4,6.3,4.0) * smoothstep(0.984,0.999,dot(r,normalize(vec3(-0.37,-0.36,0.84))));
	// A broken crescent of reflected light on the steel below the cut.
	float dist = length(vec2(r.x+0.26,r.z-0.12));
	float crescent = 1.0-smoothstep(0.018,0.136,abs(dist-0.51));
	c += vec3(0.75,0.85,1.0)*crescent*under*(1.0+2.4*r.x);
	c += vec3(1.0,0.84,0.64)*smoothstep(0.94,1.0,dot(r,normalize(vec3(-0.48,-0.83,0.16))))*4.8;
	c *= 1.0-0.92*panel(silk-vec2(0.105,0.31),vec2(0.08,0.35),0.033)*step(0.0,r.z);
	// Narrow facets of the brass reflector. Alternating flags split up
	// broad whites, leaving pockets of black between the highlights.
	vec3 flag = normalize(vec3(0.72,0.35,-0.61));
	float mirror = dot(r,flag);
	float lip = 1.0-smoothstep(0.006,0.032,abs(mirror-0.18));
	float blind = smoothstep(0.18,0.22,mirror) - smoothstep(0.39,0.44,mirror);
	float cross_light = dot(r,normalize(vec3(-0.49,0.78,0.51)));
	float black = smoothstep(-0.36,-0.33,cross_light)-smoothstep(-0.12,-0.07,cross_light);
	c *= 1.0 - 0.94*max(blind,black);
	c += vec3(2.4,1.98,1.7)*lip*smoothstep(-0.11,0.25,r.z);
	return max(vec3(0.0),c) + vec3(0.003,0.002,0.006);
}

// Inside a convex stone the nearest positive plane intersection is the
// next exit. Compare fractions before dividing. The normal stored by the
// game may have been rounded for the card.
int next_face(vec3 p, vec3 ray, out float travel) {
	int hit = -1;
	travel = 9.0;
#ifdef GEM_TIGHT_LOOP
	float divisor = 1.0;
#endif
	for (int i = 0; i < count; i++) {
		vec4 plane = shell[i];
		float den = dot(plane.xyz,ray);
		float gap = plane.w - dot(plane.xyz,p);
#ifdef GEM_TIGHT_LOOP
		// Defer division until the winning face is known. All accepted
		// denominators are positive, so cross products keep the order.
		bool nearer = den > 0.00001 && gap > 0.000003 && gap*divisor < travel*den;
		travel = nearer ? gap : travel;
		divisor = nearer ? den : divisor;
		hit = nearer ? i : hit;
#else
		if (den > 0.00001 && gap > 0.000003 && gap < travel*den) {
			travel = gap / den;
			hit = i;
		}
#endif
	}
#ifdef GEM_TIGHT_LOOP
	travel /= divisor;
#endif
	return hit;
}

#include "res://shaders/astra/gem_inside.gdshaderinc"

vec3 pigment(vec3 p) {
#ifdef GEM_COLOUR
	return strata_colour(transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w);
#else
	return mix(body,body2,zone_k * smoothstep(-0.25,0.25,p.x+p.y*0.3));
#endif
}

// Light returned by the polished wheel beneath the cut. For a finite
// reflector the footprint at exit changes even across one flat facet.
vec3 returned_light(vec3 dir, vec3 origin) {
	vec3 l = studio_light(dir);
	// The lamp crosses the reflected field as the holder rises. It
	// appears only in facets whose internal path reaches the moving light.
	if (display > 0.0 && sweep < 1.0) {
		float arc = dir.x + 0.29*dir.y - 0.22*origin.z;
		float delta = arc-mix(-1.6,1.6,sweep);
		float pulse_k = sin(PI*sweep);
		float beam = (1.0-smoothstep(0.024,0.21,abs(delta)));
		l += vec3(2.6,2.1,1.8)*pulse_k*(beam*beam + 0.071);
	}
	vec3 q = origin + dir * (1.42 - 0.38*dot(origin,dir));
	vec2 v = vec2(q.x+0.38*q.y-0.29*q.z,q.z+0.57*q.y);
	float d = abs(dot(q,normalize(vec3(-0.42,0.09,0.87)))+0.32);
	float dark = smoothstep(0.035,0.06,d) - smoothstep(0.26,0.37,d);
	float strip = 1.0 - smoothstep(0.004,0.03,d);
	float slit = panel(v-vec2(-0.48,0.46),vec2(0.11,0.46),0.018);
	float point_a = smoothstep(0.69,0.96,1.0-length(v-vec2(0.82,0.42)));
	float point_b = smoothstep(0.74,0.98,1.0-length(v+vec2(0.3,1.5)));
	return l*(1.0-0.98*dark) + (vec3(3.9,3.8,3.5)*strip+vec3(2.0,3.4,4.1)*slit)
		+ vec3(6.7,4.8,2.4)*point_a + vec3(3.2,5.6,7.2)*point_b;
}

// Keep the reflected fraction at an exit and continue through the stone.
// Each wavelength can hit a different facet, or internally reflect where
// the others escaped. Attenuation follows the length inside each zone.
float channel(vec3 p, vec3 incident, vec3 n, mat3 world, float index, vec3 band, vec3 path_dye) {
	vec3 ray = refract(incident,n,1.0/index);
	float energy = 1.0;
	float sum = 0.0;
	float f0 = (index-1.0)/(index+1.0);
	f0 *= f0;
	for (int b = 0; b < 7; b++) {
		float travel;
		int hit = next_face(p,ray,travel);
		if (hit < 0) break;
#ifdef GEM_WINDOW_DYE
		vec3 dye = path_dye;
#else
		vec3 dye = pigment(p + ray * (travel*0.5));
#ifdef GEM_COLOUR
		dye = mix(path_dye,dye,b==0 ? 0.48 : 0.2);
#endif
#endif
		float ink = max(0.017,dot(dye,band));
		energy *= pow(ink,0.308*travel);
		p += ray * travel;
		vec3 plane = normalize(shell[hit].xyz);
		float cos_a = clamp(dot(plane,ray),0.0,1.0);
		float k = 1.0-index*index*(1.0-cos_a*cos_a);
		if (hit < matte_count) {
			// A second view of the weathered surface through a clear facet.
			vec4 veil = textureLod(skin,p.xy*0.36+p.z*vec2(0.19,-0.23)+fract(seed),1.6);
			float key = max(0.0,dot(world*plane,normalize(vec3(-0.6,0.83,0.3))));
			sum += energy*(0.09+0.43*veil.b+veil.a*1.14)*(0.34+1.48*key);
			// A chip can be seen through the table. Its shell-like
			// ridges interrupt the return even on the opposite side.
			for (int j = 0; j < break_count; j++) {
				if (dot(plane,break_axis[j].xyz) < 0.999) continue;
				vec3 q = (p-breaks[j].xyz)/breaks[j].w;
				vec2 uv = vec2(q.x+0.41*q.y,q.z-0.7*q.y);
				vec4 flaw = textureLod(skin,uv*0.19+fract(seed),1.85);
				float ridge = abs(fract(1.7*length(uv+vec2(0.39,-0.72))+0.8*flaw.b)-0.25);
				sum += energy*(0.035+0.32*flaw.b+0.24*(1.0-smoothstep(0.01,0.17,ridge)));
			}
			energy *= 0.34;
		} else if (k > 0.0) {
			float ct = sqrt(k);
			vec3 out_ray = index*ray + (ct-index*cos_a)*plane;
			float fresnel = f0 + (1.0-f0)*pow(1.0-ct,5.0);
			vec3 dir = normalize(world * (out_ray + (p+vec3(0.0,0.27,0.0))*0.65));
			sum += energy*(0.9-0.9*fresnel)*dot(returned_light(dir,world*(p+vec3(0.0,0.27,0.0))),band);
			energy *= mix(0.13,1.0,fresnel);
		}
#ifdef GEM_WINDOW_DYE
		// Once the return falls below 1.8%, stop splitting this path.
		if (energy < 0.018) break;
#else
		if (energy < 0.007) break;
#endif
		ray = reflect(ray,plane);
	}
	return sum + energy*0.075;
}

vec3 interior(vec3 p, vec3 incident, vec3 n, mat3 world, vec3 dye) {
	float pale = smoothstep(0.1,0.51,min(dye.x,min(dye.y,dye.z)));
	float spread = mix(0.014,0.021,pale);
	float index = mix(1.795,1.91,pale);
	vec3 light;
	// For violet zones and layered colours, use one sample behind the
	// entrance for all three wavelengths. Keep their paths, lengths,
	// dispersion and total internal reflection independent.
	vec3 path_dye = dye;
#ifdef GEM_WINDOW_DYE
	vec3 middle = p + refract(incident,n,1.0/index)*(0.37/max(inner_origin.w,0.0001));
	path_dye = mix(dye,pigment(middle),0.34);
#endif
	light.r = channel(p,incident,n,world,index-spread,vec3(1,0,0),path_dye);
	light.g = channel(p,incident,n,world,index,vec3(0,1,0),path_dye);
	light.b = channel(p,incident,n,world,index+spread,vec3(0,0,1),path_dye);
	vec3 tint = pow(max(dye,vec3(0.006)),vec3(0.4));
	return light * (0.65*tint + 0.28) * (1.01-0.57*pale) + tint*0.006;
}

// A phantom is a smaller crystal buried by a later growth phase. Clip
// each sight line against two scaled copies of the original habit. Keep
// the centres fixed in the stone, even after the first window opens.
vec3 growth(vec3 p, vec3 ray, float depth, vec3 dye) {
	vec3 c = vec3(0.0,-0.27,0.0);
	vec2 enter = vec2(0.0);
	vec2 leave = vec2(depth);
	vec2 inclination = vec2(0.0);
	for (int i = 0; i < habit_count; i++) {
		vec4 plane = habit[i];
		float den = dot(ray,plane.xyz);
		if (abs(den) < 0.00001) continue;
		float h = plane.w - dot(plane.xyz,c);
		vec2 t = (vec2(0.81,0.58)*h - dot(plane.xyz,p-c))/den;
		if (den < 0.0) {
			inclination = mix(inclination,vec2(-den),step(enter,t));
			enter = max(enter,t);
		} else {
			leave = min(leave,t);
		}
	}
	vec2 thick = max(vec2(0.0),leave-enter);
	vec2 cap = smoothstep(vec2(0.0),vec2(0.046),thick);
	vec2 lace = cap * exp(-thick * 9.2);
	vec3 near_p = p + ray*clamp(enter.x,0.0,depth);
	vec3 far_p = p + ray*clamp(enter.y,0.0,depth);
	vec4 mist = textureLod(skin,near_p.xy*0.34+near_p.z*vec2(0.29,0.09)+fract(seed),1.25);
	vec4 feather = textureLod(skin,far_p.yz*0.44+far_p.x*vec2(-0.2,0.36)-fract(seed),0.7);
	float cloud = smoothstep(0.28,0.92,mist.b*0.46+feather.b*0.82);
	float frost = dot(lace,vec2(0.68,0.37))*(0.14+cloud+mist.b);
	frost += dot(cap * (1.0-inclination),vec2(0.15,0.23))*(0.42+mist.b);
	vec3 ice = pow(max(dye,vec3(0.005)),vec3(0.25));
	vec3 haze = (0.29*ice+0.031) * frost + ice * cloud * (0.026 + 0.068*cap.x);
	haze += ice*(0.43*mist.a*cap.x + 0.76*feather.a*cap.y);
	return haze;
}

vec3 raw_crystal(vec3 p, vec3 n, vec3 view, mat3 world, vec3 dye, float perimeter, vec2 uv, vec3 t, vec3 b) {
	vec3 wn = world*n;
	vec4 etch = texture(skin,uv);
	float rind = 1.0 - smoothstep(0.0,0.024 + 0.09*etch.b,perimeter);
	float frost = smoothstep(0.55,0.97,etch.b + rind*0.33);
	float lip = 1.0 - smoothstep(0.0,0.009,perimeter);
	vec2 slope = (etch.rg-0.5) * (0.037 + frost*0.21 + rind*0.12);
	// The horizontal growth steps break the reflection without turning
	// the entire prism into sandpaper.
	float level = p.y*4.25 + 0.06*etch.b + fract(seed);
	float strata = texture(skin,vec2(uv.x*0.18,level*0.44)).g - 0.5;
	slope.y += strata*0.14;
	vec3 normal_m = normalize(n-t*slope.x-b*slope.y);
	vec3 rough = normalize(mix(world*normal_m,world*normalize(p+vec3(0,0.27,0)),rind*rind*0.39));
	vec3 incident = transpose(world)*-view;
	vec3 inside = refract(incident,normalize(mix(n,normal_m,0.16)),0.64);
	float depth;
	int hit = next_face(p,inside,depth);
	vec3 rear = -n;
	if (hit >= 0) rear = normalize(shell[hit].xyz);
	depth = min(depth,3.8);
	vec3 exit_p = p+inside*depth;
	vec3 key = normalize(vec3(-0.67,0.82,0.49));
	vec3 back = normalize(vec3(0.85,0.57,-0.41));
	float lit = max(dot(rough,key),0.0);
	float cool = max(dot(rough,back),0.0);
	vec3 r = reflect(-view,rough);
	float rim = 1.0 - clamp(dot(view,rough),0.0,1.0);
	float thin = exp2(-depth*1.41);
	vec3 tint = pow(max(dye,vec3(0.008)),vec3(0.36 + depth*0.26));
	vec3 light = normalize(world * (reflect(inside,rear) + exit_p*0.31));
	vec3 core = studio_light(light);
	vec3 through = studio_light(normalize(world*(rear+exit_p*0.19)));
	vec3 field = min(vec3(1.7),core*0.38 + through*0.24);
	float line = 1.0-smoothstep(0.0,0.042,abs(fract(level) - 0.17));
	line *= 0.21+smoothstep(-0.09,0.1,strata);
	float value = 0.034 + 0.2*thin + lit*0.021 + 0.067*cool;
	float height = mix(p,exit_p,0.29).y;
	float zone = smoothstep(-0.83,0.78,height);
	float basal = 1.0-smoothstep(-1.0,-0.6,height+0.07*etch.b);
	vec3 cloud = growth(p,inside,depth,dye);
	vec3 col = tint*(value + field*(0.098 + 0.41*thin) + line*0.074);
	col *= (1.23-0.58*zone)*(0.93 + 0.08*etch.b);
	// Secondary return in the clear core, attenuated by the frost.
	vec3 ray = reflect(inside,rear);
	float reflected;
	int second = next_face(exit_p,ray,reflected);
	if (second >= 0) {
		vec3 rear2 = normalize(shell[second].xyz);
		vec3 q = exit_p+ray*reflected;
		vec3 bounce = normalize(world*(reflect(ray,rear2)+0.43*q));
		vec3 core_light = studio_light(bounce);
		vec3 back_tint = pow(max(dye,vec3(0.005)), vec3(0.56+0.16*(depth+reflected)));
		col += min(vec3(2.1),core_light)*back_tint*(0.21 - 0.11*frost);
	}
	col += cloud*(0.25 + lit*0.19 + 0.15*thin);
	// In the prism, milky quartz gives way to deeper violet sectors.
	if (habit_count == 13) {
		float band = smoothstep(-0.47,-0.36,height) - smoothstep(-0.31,-0.24,height);
		float amethyst = smoothstep(0.16,0.46,dye.b-max(dye.r,dye.g));
		col *= mix(vec3(1.0), vec3(0.74+0.79*zone,0.63+0.25*zone,0.78+0.27*zone),amethyst);
		col += pow(max(dye,vec3(0.004)),vec3(0.29))*(0.09*basal+band*(0.012+0.039*etch.b));
	}
	vec3 glint = studio_light(normalize(r+world*(p+vec3(0,0.27,0))*0.16));
	col += min(vec3(3.0),glint)*(0.011 + 0.3*pow(rim,4.0))*(1.0-frost*0.49);
	col += vec3(0.49,0.74,1.0)*(0.005*cool+rim*rim*0.037);
	col += (0.34 + 0.43*tint)*(0.003 + 0.073*frost*frost)*(0.21+lit+cool*0.73);
	float flash_angle = dot(r,normalize(vec3(-0.48,0.77,0.48)));
	col += vec3(1.0,0.85,0.69)*smoothstep(0.975,0.999,flash_angle)*(0.58+0.52*strata);
	col += (0.18+0.9*lit+0.41*cool)*(etch.a*(0.021+0.26*frost)+lip*(0.12+0.38*etch.b));
	return col;
}

// Irregular, forked planes of fracture fanning out from one impact.
// Coordinates are in the stone, so a line continues across facet seams.
float splinter(vec3 offset, vec3 axis, float span) {
	vec3 u = normalize(cross(axis,abs(axis.y) < 0.94 ? vec3(0,1,0) : vec3(1,0,0)));
	vec3 v = cross(axis,u);
	vec2 local = vec2(dot(offset,u),dot(offset,v))/span;
	float crack = 0.0;
	for (int k = 0; k < 7; k++) {
		float i = float(k);
		float a = 0.91*i+0.21*sin(i*8.25+seed)+0.53;
		vec2 dir = vec2(cos(a),sin(a));
		float x = dot(dir,local);
		float y = dot(vec2(dir.y,-dir.x),local);
		float reach = 0.68+0.24*sin(i*14.23+1.6);
		float bend = 0.046*abs(sin(14.0*x+i*2.7))+0.017*abs(sin(33.0*x-i))+0.006*sin(91.0*x);
		float d = abs(y+bend);
		float fork = abs(y+0.026+(x-0.31)*0.55+bend*0.49);
		if (x > 0.31 && x < 0.57) d = min(d,1.42*fork);
		float cut = smoothstep(0.0,0.07,x)*(1.0-smoothstep(reach*0.44,reach,x));
		crack = max(crack,(1.0-smoothstep(0.001,0.013,d))*cut);
	}
	return crack*(1.0-smoothstep(0.47,1.0,length(offset)/span));
}

vec3 broken_face(vec3 p, vec3 n, vec3 view, mat3 world, vec3 base, vec3 dye, float edge) {
	vec3 center = p;
	float size = 0.02;
	for (int i = 0; i < break_count; i++) {
		if (abs(break_axis[i].w-face) < 0.5) {
			center = breaks[i].xyz;
			size = breaks[i].w;
		}
	}
	vec3 rel = (p-center)/size;
	vec3 u = normalize(cross(n,abs(n.y) < 0.94 ? vec3(0,1,0) : vec3(1,0,0)));
	vec3 v = cross(n,u);
	vec2 uv = vec2(dot(rel,u),dot(rel,v));
	vec4 grit = texture(skin,uv*0.28+fract(seed));
	// Conchoidal steps are nested around the lip hit by the wheel.
	vec2 delta = uv + vec2(0.51,-0.36);
	float rings = length(delta*vec2(0.87,1.25)) + grit.b*0.074;
	float crest = fract(3.9*rings+0.19*sin(rings*14.0));
	float lip = 1.0-smoothstep(0.0,0.16,abs(crest-0.21));
	vec3 curl = normalize(n+(u*delta.x+v*delta.y)*(0.35*crest-0.18)+u*(grit.r-0.5)*0.44);
	vec3 r = reflect(-view,world*curl);
	vec3 reflected = min(vec3(2.0),studio_light(r));
	vec3 milk = pow(max(dye,vec3(0.02)),vec3(0.22));
	float crack = splinter(p-center,n,size);
	return base*0.36 + milk*(0.059+grit.b*0.11+0.12*crest) + reflected*0.18
		+ vec3(0.86,0.87,0.96)*(lip*(0.016+0.19*grit.b)+0.39*crack+edge*0.22+0.52*grit.a);
}

void fragment() {
	vec3 n = normalize(normal);
	mat3 world = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 view = normalize(mat3(INV_VIEW_MATRIX) * VIEW);
	vec3 wn = world * n;
	vec3 refl = reflect(-view, wn);
	float rim = 1.0 - clamp(dot(view, wn), 0.0, 1.0);
	vec3 dye = pigment(point);
	float edge = 1.0 - smoothstep(0.0, clamp(fwidth(UV.x)*1.25,0.006,0.017), UV.x);
	vec3 c;
	if (UV.y < 0.5 || UV.y > 1.5) {
		// Work in the local tangent frame of this growth face.
		vec3 t = normalize(cross(abs(n.y) < 0.96 ? vec3(0,1,0) : vec3(1,0,0), n));
		vec3 b = cross(n,t);
		vec2 uv = vec2(dot(point,t), dot(point,b)) * 0.47 + fract(seed * vec2(0.13,0.27) + face * vec2(0.61,0.31));
		c = raw_crystal(point,n,view,world,dye,UV.x,uv,t,b);
		if (UV.y > 1.5) {
			c = broken_face(point,n,view,world,c,dye,edge);
		}
	} else {
		vec3 ray = transpose(world) * -view;
		c = interior(point, ray, n, world, dye);
#ifdef GEM_ZONE_CALCITE
		// Suspended chalk scatters light even over a dark pavilion facet.
		float chalk = smoothstep(0.21,0.76,min(dye.x,min(dye.y,dye.z)));
		c = mix(c,c*0.68+vec3(0.31,0.278,0.238),chalk);
#endif
#ifdef GEM_WINDOW
		{
#else
		if (has_plume || has_rutile) {
#endif
			c = through_window(c, point, ray, n, world, dye);
		}
		if (crust > 0.0) {
			float length_in;
			vec3 into = refract(ray,n,0.64);
			next_face(point,into,length_in);
			c += growth(point,into,length_in,dye)*crust*0.53;
		}
		c = mix(c, studio_light(normalize(refl + world * point * 0.17)), 0.014 + 0.79 * pow(rim, 5.0));
#ifdef GEM_MALACHITE_MIRAGE
		c = malachite_hall(c, point, 1.0-rim, refl, world);
#endif
#ifdef GEM_LIVING_TIDE
		c = copper_flood(c, point, 1.0-rim, refl);
#endif
#ifdef GEM_IRID
		c = polished_film(c, point, 1.0-rim, refl);
#endif
		float glitter = smoothstep(0.76,0.98, dot(refl,vec3(-0.54,0.77,0.34)));
		c += edge * (0.008 + 0.14 * max(refl.y, 0.0) + glitter * 0.71);
		if (display > 0.0) {
			vec3 pos = world*(point+vec3(0,0.27,0));
			float band = abs(pos.x - pos.y*0.43 - mix(-2.2,2.2,sweep));
			float ribbon = 1.0-smoothstep(0.0,0.25,band);
			vec3 key = normalize(vec3(-0.57+0.18*sin(TIME*1.6),0.73,0.44));
			float glint = smoothstep(0.986,0.999,dot(normalize(refl + 0.34*pos),key));
			vec3 delta = normalize(refl-0.45*pos)-normalize(vec3(0.62,0.53,0.58));
			vec2 spike = abs(vec2(delta.x+0.26*delta.y,delta.y-0.26*delta.x));
			float pin = (1.0-smoothstep(0.0,0.009,min(spike.x,spike.y)))
				* (1.0-smoothstep(0.0,0.104,length(delta)));
			pin += 1.0-smoothstep(0.0,0.029,length(delta));
			float gleam = pow(max(0.0,dot(refl,normalize(vec3(0.35,0.83,0.46)))),8.0);
			vec3 pearl = vec3(1.0,0.89,0.71);
			c += (pearl*(ribbon*(0.047+glitter*0.6+edge*1.9) + glint*0.29)
				+ vec3(0.75,0.87,1.0)*(pin*0.86 + edge*(0.036+gleam*0.69))
				+ c*0.21 + pow(max(dye,vec3(0.006)),vec3(0.39))*0.008) * display;
		}
		if (face >= fresh && polish < 1.0) {
			// Grooves and beads are in the facet's tangent frame. The
			// advancing wet edge crosses the whole polygon, however narrow.
			vec3 u = normalize(cross(abs(n.y) < 0.96 ? vec3(0,1,0) : vec3(1,0,0),n));
			vec3 v = cross(n,u);
			vec2 local = vec2(dot(point,u),dot(point,v));
			float arc = local.y + local.x*(0.14*local.x+0.08);
			vec4 grit = texture(skin,vec2(local.x*0.063,arc*0.56)+fract(seed));
			vec4 grain = texture(skin,local*0.62+fract(seed*1.41));
			float wash = 0.11*(grain.b-0.36) + 0.087*(grit.b-0.44) + 0.046*sin(arc*6.8+seed);
			float front = UV2.y + wash - mix(-0.2,1.26,polish);
			float clear = 1.0-smoothstep(-0.121,0.072,front);
			float sand = smoothstep(0.39,0.76,grit.g + 0.074*sin(arc*113.0+grit.b));
			float furrow = smoothstep(0.51,0.78,grit.r+0.24*grit.b);
			float skim = 1.0-smoothstep(0.004,0.042,abs(front));
			float roll = 1.0-smoothstep(0.0,0.135,abs(front+0.011));
			float clean = step(0.99,stroke_score);
			float chip = 1.0-step(0.5,stroke_score);
			vec3 powder = mix(dye*0.24,vec3(0.7,0.78,0.84),0.073+0.23*grit.b+0.19*sand+0.21*grain.b);
			powder *= 0.33+0.21*(1.0-rim)+0.29*grit.r;
			powder += vec3(0.52,0.65,0.84)*furrow*(0.067+grain.b*0.11);
			c = mix(c,powder,(1.0-clear)*(0.93-0.22*chip));
			vec3 hot = mix(vec3(0.56,0.83,1.0),vec3(1.0,0.74,0.32),clean);
			hot = mix(hot,vec3(1.0,0.1,0.018),chip);
			float sparkle = smoothstep(0.54,0.81,grain.r+0.17*grit.g);
			float meniscus = skim*(0.21+0.72*clean)*(0.47+furrow*0.46+sparkle);
			c += hot*(meniscus+roll*roll*(0.11+0.65*sparkle) + edge*0.26*(1.0-clear));
			c += (vec3(0.4,0.61,1.0)+dye)*roll*clear*furrow*0.27;
		}
	}
	// Short white feathers extend beyond the permanent fracture lip.
	for (int i = 0; i < break_count; i++) {
		vec3 rel = point-breaks[i].xyz;
		float span = min(0.65,breaks[i].w*1.63);
		if (length(rel) < span && UV.y < 1.5) {
			float feather = splinter(rel,normalize(break_axis[i].xyz),span);
			c += vec3(0.38,0.41,0.55)*feather;
		}
	}
	if (shock > 0.0) {
		float flash_line = splinter(point-impact,normalize(impact+vec3(0,0.27,0)),1.54);
		c = mix(c,c*0.29,flash_line);
		c += vec3(3.1,0.49,0.13)*flash_line*shock;
		if (face >= fresh && UV.y > 1.5) c += vec3(1.0,0.14,0.03)*shock*(0.1+edge);
	}
	if (heat > 0.0) {
		float low = smoothstep(0.35,-0.95,(MODEL_MATRIX*vec4(point,0.0)).y / length(MODEL_MATRIX[1].xyz));
		float h = heat*heat;
		c = mix(c, c*vec3(1.35,0.62,0.42), h*(0.25+0.55*low));
		c += mix(vec3(0.55,0.2,0.03),vec3(1.0,0.1,0.015),heat) * h * (low*low*0.42 + edge*(0.25+0.8*low) + pow(rim,3.0)*0.35);
	}
	if (load_k > 0.0) {
		vec3 rel = (MODEL_MATRIX*vec4(point,1.0)).xyz-touch;
		float dist = length(rel.xz);
		float edge_lit = exp(-max(0.0,rel.y)*490.0);
		float bounce = exp(-max(0.0,rel.y)*97.0);
		vec3 spark = stroke_score < 0.5 ? vec3(1.0,0.064,0.009) : (stroke_score > 0.99 ? vec3(1.0,0.56,0.13) : vec3(0.39,0.75,1.0));
		c += spark * load_k * (bounce*0.47+edge_lit*2.8) * (1.0-smoothstep(0.025,0.084,dist));
	}
	// Mark the boundary of the whole volume to be removed, without
	// drawing the buried portions of the other planes through the stone.
	if (n_target > 0) {
		float d = -10.0;
		for (int i = 0; i < n_target; i++) {
			d = max(d, dot(target[i].xyz, point) - target[i].w);
		}
		float line = 1.0 - smoothstep(0.002,0.019,abs(d));
		float halo = 1.0 - smoothstep(0.015,0.11,abs(d));
		c *= 1.0 - halo*0.70;
		c += vec3(0.075,0.026,0.006) * step(0.0,d) * (0.29 + pulse * 0.26 + halo);
		c += vec3(1.45,0.97,0.41) * line;
	}
	ALBEDO = mix(c, vec3(1.3), flash);
}
