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

#ifdef GEM_OPTICS
#include "res://shaders/astra/common/optics.gdshaderinc"
#endif
#ifdef GEM_ENHYDRO
#include "res://shaders/astra/common/enhydro.gdshaderinc"

vec3 wet_seam(vec3 light, vec3 origin, vec3 dir, float reach, mat3 frame) {
	vec3 p = transpose(pocket_basis)*(origin-pocket_origin);
	vec3 ray = transpose(pocket_basis)*dir;
	// Fold the whole channel in the same coordinates as the gas.
	// Sample the bend near the middle of the water path, including on
	// a tilted card. The bubble and its contact point stay together.
	float mid = clamp(-dot(p,ray),0.0,reach);
	float u = (p.x+mid*ray.x)/cavity.x;
	float k = fract(seed)*TAU;
	float bend = 0.21*sin(7.7*u+k)+0.085*sin(17.2*u-k)+0.05*sin(32.0*u);
	float width = 0.91+0.12*cos(9.4*u+k)+0.07*sin(22.7*u);
	p.y = (p.y-bend*cavity.y)/width;
	ray.y /= width;
	vec3 inv = reciprocal(ray);
	vec3 first, last;
	vec2 hit = wet_interval(p,ray,inv,first,last);
	if (hit.y<=hit.x || hit.x>=reach) return light;
	vec3 lip = p+ray*hit.x;
	vec3 wall = lip/cavity.xyz;
	float path = (min(hit.y,reach)-hit.x)/cavity.z;
	float grain = textureLod(skin,wall.xy*vec2(0.54,0.12)+fract(seed),1.0).g;
	float rim = 1.0-smoothstep(0.04,0.69,abs(path-0.68+0.33*grain));
	rim += 0.58*smoothstep(0.76,1.0,abs(wall.y))*(0.37+grain);
	mat3 sky = frame*pocket_basis;
	float glint = clamp(0.5-0.57*(sky*first).y-0.26*(sky*last).x,0.0,1.0);
	vec3 wet = light*mix(water_color,vec3(1),0.14)*(0.35+0.32*glint);
	wet += water_color*(0.024+glint*0.095+rim*(0.12+0.68*grain)*(0.27+glint));

	// The dark ring is total reflection at the water/air boundary.
	vec3 stretch = vec3(gas_squash,1,1);
	vec3 delta = (lip-bubble)*stretch;
	vec3 beam = ray*stretch;
	beam *= inversesqrt(max(0.001,dot(beam,beam)));
	float t = -dot(delta,beam);
	vec3 v = (delta+t*beam)/max(0.001,cavity.w);
	float r2 = dot(v,v);
	if (t>0.0 && r2<1.17) {
		vec3 n = (v-beam*sqrt(max(0.0,1.0-r2)))*stretch;
		n *= inversesqrt(max(0.001,dot(n,n)));
		vec3 gleam = sky*reflect(ray,n);
		float key = smoothstep(0.75,0.99,dot(gleam,vec3(-0.57,0.75,0.33)));
		float arc = smoothstep(0.13,0.93,gleam.x*0.52-gleam.y*0.85);
		vec3 gas = mix(0.46*light+water_color*(0.05+0.15*r2),vec3(0.007,0.019,0.026),smoothstep(0.35,0.59,r2));
		gas += vec3(1.0,0.97,0.89)*key*2.7+water_color*arc*smoothstep(0.51,0.83,r2)*1.62;
		wet = mix(wet,gas,1.0-smoothstep(0.84,1.17,r2));
	}
	return mix(light,wet,smoothstep(0.0,0.23,path));
}
#endif

#ifdef GEM_IRIS_VEIL
uniform bool beryl_veil;
#define seed veil_seed
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#undef seed
#endif
#ifdef GEM_VEILS
uniform sampler2D veil_clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D veil_striae : repeat_enable, filter_linear_mipmap;
#endif
#ifdef GEM_FIRE_PLUME
// Use the four iron oxide prints in the alpha channel of quartz_growth.
// The sheets branch out of one stem and cross at different depths.
vec3 oxide_fan(vec3 light, vec3 p, vec3 d, float reach, mat3 frame, float visible) {
	for (int i=0; i<3; i++) {
		float side = float(i)-1.0;
		vec3 n = vec3(side*0.49,0.12*side,1.0);
		float den = dot(d,n);
		if (abs(den)<0.08) continue;
		float t = (0.058+0.07*side-dot(p,n))/den;
		vec3 x = p+d*clamp(t,0.0,reach);
		float k = fract(seed+float(i)*0.37);
		float h = (x.y+0.52)/(1.11-0.18*abs(side));
		float u = x.x-h*(0.24*side+0.25*(k-0.5));
		vec2 uv = vec2(0.5+u*(1.17+0.45*abs(side)),h);
		float gap = min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
		if (gap<=0.0) continue;
		vec2 tile = vec2(mod(floor(k*4.0),2.0),floor(2.0*k));
		vec2 at = (uv+tile)*0.5;
		float iron = textureLod(veil_striae,at,1.8).a;
		float dust = textureLod(veil_striae,at,4.2).a;
		vec3 rust = textureLod(veil_clouds,uv+tile*0.207,1.4).rgb;
		float mask = smoothstep(0.0,0.06,min(gap,min(t,reach-t)))*smoothstep(0.08,0.42,abs(den));
		mask *= min(0.95,smoothstep(0.024,0.67,iron)+0.4*smoothstep(0.03,0.36,dust)*rust.g);
		float heat_v = 0.62*h+0.28*rust.g+0.23*rust.r-0.26*iron;
		vec3 red = mix(vec3(0.22,0.009,0.001),vec3(1.13,0.15,0.013),smoothstep(0.03,0.52,heat_v));
		float fire = heat_v+0.19*(frame*n).x+0.46*max(0.0,iron-dust);
		red = mix(red,vec3(1.94,0.91,0.12),smoothstep(0.57,0.98,fire));
		light = mix(light,red+light*0.32,visible*mask);
	}
	return light;
}
#endif

#ifdef GEM_MINERAL
uniform sampler2D mineral_map : repeat_enable, filter_linear_mipmap;
uniform float flank;
const vec4 spin = vec4(0,0,0,1);
#define growth mineral_map
#define seed mineral_seed
#define shell mineral_shell
#ifdef GEM_CHLORITE
// Two growth ledges, each with a separate carpet and ragged tufts.
vec3 garden_shelves(vec3 light, vec3 p, vec3 d, float reach, float visible) {
	for (int i=0; i<2; i++) {
		float side = float(i)*2.0-1.0;
		vec3 n = vec3(0.11*side,-0.24,1);
		float den = dot(d,n);
		if (abs(den)<0.09) continue;
		float t = (0.057+0.082*side-dot(p,n))/den;
		vec3 q = p+clamp(t,0.0,reach)*d;
		vec2 uv = q.xy+vec2(0.16*side,0.13+0.15*side);
		uv.y += 0.13*uv.x*side;
		vec4 bed = textureLod(growth,uv*1.27+side*0.39,1.55);
		vec4 tuft = textureLod(growth,uv*3.47+vec2(0.13*side,0.37),0.84);
		float island = 0.58*bed.b+0.41*tuft.b+0.23*tuft.a+0.18*bed.a;
		float h = 0.24*island+0.066*sin(13.0*uv.x+bed.b*2.7)-uv.y;
		float edge = min(0.41-abs(uv.x)+0.13*(bed.b-0.42),min(uv.y+0.085,h));
		edge -= 0.37*uv.x*uv.x;
		float mask = smoothstep(-0.035,0.042,edge)*smoothstep(0.27,0.57,island);
		mask *= smoothstep(0.0,0.04,min(t,reach-t))*smoothstep(0.09,0.36,abs(den));
		float fleck = 0.49*tuft.g+0.54*tuft.b+0.26*bed.b+0.38*tuft.a;
		vec3 herb = mix(vec3(0.004,0.017,0.012),vec3(0.088,0.21,0.027),smoothstep(0.39,0.93,fleck));
		herb += vec3(0.32,0.37,0.071)*smoothstep(0.79,1.21,fleck+0.3*exp2(-25.0*abs(h)));
		light = mix(light,herb+light*0.12,visible*mask*0.95);
	}
	return light;
}
#endif
#ifdef GEM_ANOMALY
uniform float core_tone;
#define ECLIPSE_MOTION 1.0
#define body eclipse_body
#include "res://shaders/astra/common/eclipse.gdshaderinc"
#undef body
#undef ECLIPSE_MOTION
#endif
#undef shell
#undef seed
#undef growth
#endif

#ifdef GEM_INKSPOTS
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#endif

#ifdef GEM_ZONED
#include "res://shaders/astra/common/zoned.gdshaderinc"
uniform vec3 smoke_band;
uniform vec3 tip_band;
#endif

#ifdef GEM_BANDS
uniform vec4 band_strata;
uniform vec3 band_rim;
uniform vec3 band_water;
uniform vec3 band_pearl;
#endif

#ifdef GEM_COLOUR
// Both the entry window and the midpoints of the spectral paths sample
// the same deposit. Internal reflections carry colour across the border.
vec3 strata_colour(vec3 p) {
	float k = fract(seed);
	float y = p.y+(0.75-1.42*k)*p.x+0.29*p.z;
	vec3 dye = body;
#ifdef GEM_BANDS
	float u = p.x+0.29*p.z;
	float level = p.y+dot(p.xz,band_strata.xy)+0.107*sin(4.16*u+band_strata.w*TAU)
		+0.058*sin(2.94*p.z+6.27*u);
	float width = band_strata.z;
	float seam = smoothstep(-width-0.05,-width+0.05,level);
	float end = smoothstep(width-0.05,width+0.05,level);
	end *= 0.65+0.35*smoothstep(0.009,0.055,abs(level-width-0.16));
	dye = mix(mix(band_water,band_pearl,seam),band_rim,end);
#endif
#ifdef GEM_AMETRINE
	float gold = 1.0-smoothstep(-0.15,0.07,y);
	dye = mix(vec3(0.28,0.054,0.78),vec3(1.0,0.63,0.043),gold);
#endif
#ifdef GEM_ZONED
	vec3 depth = vec3(0.0);
#ifdef GEM_ZONE_CALCITE
	// The spar's cloudy interval lies between two slim white echoes.
	// The rest of the crystal keeps its own honey, rose or blue water.
	vec3 absorption = -log2(max(body,vec3(0.005)));
	vec3 haze = textureLod(skin,p.xy*vec2(0.56,0.83)+p.z*0.25+k,1.3).rgb;
	float milk = growth_zones(0.5+0.54*y,haze.r,k,0.41*absorption+vec3(0.17),0.28*absorption,depth);
	float height_v = y+0.16*(k-0.5)+0.16*(haze.r-0.5)+0.052*(haze.g-0.5);
	float cloud = 1.0-smoothstep(0.049,0.22,abs(height_v-0.012));
	float echo = 1.0-smoothstep(0.004,0.065,min(abs(height_v-0.32),abs(height_v+0.41)));
	vec3 chalk = mix(vec3(0.97,0.94,0.89),body,0.085);
	dye = mix(body*exp2(-depth),chalk,cloud*(0.62+0.36*haze.g)+echo*(0.21+0.39*haze.r)+0.15*milk);
#else
	float milk = growth_zones(0.5+0.54*y,0.5,k,smoke_band,tip_band,depth);
	float line = 1.0-smoothstep(0.009,0.038,abs(y+0.14+0.16*(k-0.5)));
	// In green fluorite the violet stratum supplies blue light of its
	// own. Attenuating the host alone would leave almost no blue.
#ifdef GEM_VIOLET
	float blue = 1.0-smoothstep(-0.15,0.025,y+0.12*(k-0.5));
	dye = mix(body,vec3(0.31,0.062,0.79),blue);
	dye = mix(dye,vec3(0.46,0.28,0.89),0.52*milk);
	dye += line*vec3(0.24,0.21,0.18)+depth*vec3(0.024,0.006,0.14);
#elif defined(GEM_ZONE_EMERALD)
	// Blue arrives with the last growth. Even the pale foot is beryl.
	float blue_tip = smoothstep(0.13,0.35,y+0.16*(k-0.5));
	vec3 green = body*exp2(-0.49*depth);
	dye = mix(green,vec3(0.008,0.47,0.79),blue_tip);
	dye = mix(dye,vec3(0.046,0.61,0.28),0.46*milk);
	dye += line*vec3(0.006,0.056,0.038);
#elif defined(GEM_ZONE_QUARTZ)
	// A smoky belt, its narrow echo and the cool termination.
	dye = mix(body,vec3(0.96,0.98,1.0),0.86*milk);
	float quartz_tip = smoothstep(0.39,0.6,y+0.16*(k-0.5));
	dye *= exp2(-depth*mix(vec3(2.36,2.13,1.94),vec3(1.18,1.07,1.0),quartz_tip));
	dye += line*vec3(0.18,0.19,0.21);
#elif defined(GEM_ZONE_CUPRITE)
	// The opaque foot of the octahedron is gunmetal, with one silver seam.
	dye = mix(body,vec3(0.031,0.024,0.037),0.99*milk)*exp(-depth);
	dye += line*vec3(0.061,0.053,0.072);
	dye = min(dye,vec3(1));
#else
	dye = mix(dye,vec3(0.83,0.89,0.97),0.64*milk);
	dye = min(vec3(1.0),dye*exp2(-depth*1.15)+line*vec3(0.19,0.17,0.24));
#endif
#endif
#endif
#ifdef GEM_INK
	// A brief chromium-poor growth interval under the blue cap.
	float height = p.y+0.16*(k-0.5)*p.x-0.076*p.z-0.21-0.115*(k-0.5);
	float cap = smoothstep(-0.02,0.048,height);
	float collar = smoothstep(-0.14,-0.071,height)*(1.0-cap);
	dye = mix(dye,vec3(0.13,0.53,0.79),0.66*collar);
	dye = mix(dye,vec3(0.009,0.027,0.71),cap);
#endif
	return dye;
}
#endif

#ifdef GEM_MALACHITE_MIRAGE
// The arcade is a colour in reflection. The table shows the nearest
// arch. Steep facets catch slivers of a more distant row as it turns.
vec3 malachite_hall(vec3 light, vec3 p, float cosine, vec3 reflection, mat3 world) {
	vec3 q = world*(p-inner_origin.xyz)*inner_origin.w;
	float k = fract(seed);
	vec2 uv = q.xy+reflection.xy*vec2(0.35,0.21);
	uv.y -= 0.079*sin(3.0*k+uv.x);
	float x = abs(fract(uv.x*0.71+0.52+0.12*(k-0.5))-0.5);
	float y = uv.y*0.88+0.101;
	float r = length(vec2(x,max(y,0.0)));
	float mask = (1.0-smoothstep(0.35,0.86,length(q.xy)))*smoothstep(0.24,0.86,cosine);
	mask *= smoothstep(-0.51,-0.08,y)*(1.0-smoothstep(0.33,0.63,y));
	if (mask<=0.0) return light;
	vec4 grain = textureLod(skin,uv*0.57+k,3.54);
	float band = r+0.021*(grain.g-0.5)+0.011*sin(19.0*uv.x+7.0*y);
	float piers = smoothstep(0.255,0.304,band);
	float lip = 1.0-smoothstep(0.002,0.024,abs(band-0.273));
	float marble = 0.41+0.29*sin(96.0*band+grain.b*2.7)+0.19*sin(46.0*band);
	float glint = 1.0-smoothstep(0.009,0.023,abs(x-0.425));
	vec3 green = vec3(0.037,0.32,0.18)*marble+vec3(0.11,0.19,0.13)*glint*(1.0-smoothstep(-0.14,0.34,y));
	vec3 hall = mix(light,green+light*0.36,piers);
	hall += vec3(0.84,0.39,0.076)*lip*(0.39+grain.g);
	return mix(light,hall,mask*0.83);
}
#endif

#ifdef GEM_LIVING_TIDE
// Cuprite's coal-red flood, with a bright leading edge and one
// afterwave. The film slides continuously across neighbouring facets.
vec3 copper_flood(vec3 light, vec3 p, float cosine, vec3 reflection) {
	vec3 q = transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w;
	float k = fract(seed);
	vec4 etch = textureLod(skin,q.xy*0.56+q.z*vec2(-0.28,0.34)+k,1.1);
	float level = 0.62*q.y+0.19*q.x+0.11*q.z+0.055*etch.g;
	level += 0.032*sin(7.7*q.x+4.3*q.z+k*TAU)+0.029*(1.0-cosine);
	float t = fract(k+TIME*0.235-level+0.33)-0.5;
	float flood = 1.0-smoothstep(0.015,0.19,abs(t-0.045));
	float crest = 1.0-smoothstep(0.004,0.049,abs(t));
	float echo = 1.0-smoothstep(0.0,0.041,abs(t-0.154));
	float gleam = 0.5+0.5*dot(reflection,vec3(-0.45,0.84,0.30));
	vec3 coal = vec3(0.19,0.006,0.005)*flood;
	vec3 fire = vec3(0.97,0.21,0.029)*(crest+0.33*echo);
	return light*(1.0+flood*0.27)+(coal+fire*(0.39+0.64*etch.g))*(0.26+0.91*gleam);
}
#endif

#ifdef GEM_IRID
uniform vec2 film;

// The wet edge meanders but the coated fraction of each ring stays
// constant. Thickness is locked to the stone, incidence to each facet.
vec3 polished_film(vec3 light, vec3 p, float cosine, vec3 reflection) {
	vec3 q = transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w;
	float r = length(q.xy);
	float a = film.x+0.29*sin(5.2*(r-0.68))+0.12*q.z;
	float arc = dot(q.xy,vec2(cos(a),sin(a)))/max(0.001,r);
	float w = min(0.09,max(0.00003,min(0.105*sin(film.y*PI),0.64*(1.0-abs(cos(film.y*PI))))));
	float edge = arc-cos(film.y*PI);
	float mask = film.y>=1.0 ? 1.0 : smoothstep(-w,w,edge);
	if (mask<=0.0 || film.y<=0.0) return light;
	vec2 uv = q.xy+q.z*vec2(0.48,-0.23);
	float curl = sin(dot(uv,vec2(5.7,2.1))+film.x)+sin(dot(uv,vec2(2.4,-5.1)));
	float path = (3.85+0.29*curl+0.27*q.y+0.12*edge)*sqrt(0.49+0.51*cosine*cosine);
	vec3 wave = 0.5+0.5*cos(TAU*(path*vec3(0.83,1.0,1.17)+vec3(0.0,0.08,0.18)));
	float silk = 0.5+0.5*dot(reflection,vec3(-0.49,0.78,0.36));
	vec3 coat = wave*wave*(0.073+0.23*silk*silk+0.13*(1.0-cosine));
	return light*(1.0+mask*(wave-0.48)*0.62)+mask*coat;
}
#endif

#ifdef GEM_PHANTOM
uniform int ghost_style;

uniform sampler2D relic_map : repeat_enable, filter_linear_mipmap;

#if defined(GEM_AMBER) || defined(GEM_SPAR)
// Clip against a pair of opposite growth faces. Keep the two normals
// separately: the far face sends light back through the nearer one.
void core_slab(vec3 p, vec3 d, vec3 n, float h, inout vec2 span, inout vec3 near_n, inout vec3 far_n) {
	float rate = dot(d,n);
	float inv = (rate<0.0 ? -1.0 : 1.0)/max(abs(rate),0.00001);
	vec2 t = -dot(p,n)*inv+vec2(-h,h)*abs(inv);
	if (t.x>span.x) near_n = -sign(inv)*n;
	if (t.y<span.y) far_n = sign(inv)*n;
	span = vec2(max(span.x,t.x),min(span.y,t.y));
}

#ifdef GEM_AMBER
vec3 amber_core(vec3 light, vec3 p, vec3 d, float reach, float visibility) {
	// Six {110} pairs of the old garnet, slightly inclined under the table.
	vec3 a = vec3(0.94,0.0,0.342);
	vec3 b = vec3(-0.208,0.794,0.572);
	vec3 c = cross(a,b);
	p.z *= 1.65;
	d.z *= 1.65;
	float h = 0.426+0.063*fract(seed);
	vec2 span = vec2(0,reach);
	vec3 face_in = vec3(0), face_out = vec3(0);
	core_slab(p,d,a+b,h,span,face_in,face_out);
	core_slab(p,d,a-b,h,span,face_in,face_out);
	core_slab(p,d,b+c,h,span,face_in,face_out);
	core_slab(p,d,b-c,h,span,face_in,face_out);
	core_slab(p,d,c+a,h,span,face_in,face_out);
	core_slab(p,d,c-a,h,span,face_in,face_out);
	float chord = span.y-span.x;
	if (chord<=0.0) return light;
	vec3 q = p+span.x*d;
	vec3 r = p+span.y*d;
	vec4 cloud = textureLod(relic_map,q.xy*0.68+r.yz*0.37+fract(seed),1.6);
	vec4 fleck = textureLod(relic_map,r.xy*1.52-q.z*0.53,0.9);
	float key = max(0.0,dot(face_in,vec3(-0.46,0.42,0.31)));
	float bounce = max(0.0,dot(face_out,vec3(0.52,0.26,-0.40)));
	float deep = smoothstep(0.0,0.53,chord);
	float fire = deep*(0.32+0.58*cloud.r+0.22*fleck.g)+0.31*bounce;
	vec3 honey = mix(vec3(0.16,0.007,0.002),vec3(1.26,0.39,0.032),min(1.0,fire));
	if (ghost_style==12) honey = mix(honey,vec3(0.96,0.86,0.62),0.72);
	vec3 filter_v = exp2(-span.x*vec3(1.0,3.3,4.7));
	vec3 glow = honey*filter_v*(0.14+0.55*deep+0.42*key+0.21*fleck.r);
	glow += vec3(1.0,0.4,0.07)*key*key*deep*(0.12+0.45*cloud.b);
	return mix(light,glow+light*0.46,visibility*smoothstep(0.0,0.16,chord)*0.79);
}
#else
uniform int spar_deposit;
#include "res://shaders/astra/common/phantom.gdshaderinc"

// Calcite grows a cap of hematite, chlorite or pearl on the older
// rhombohedron. Both walls show through the clear lower end.
vec4 spar_wall(vec3 q, vec3 n, float t, float reach, vec3 d) {
	vec2 uv = q.xy+vec2(0.47,-0.63)*q.z;
	vec3 grain = textureLod(relic_map,uv*0.83+fract(seed),0.7).rgb;
	vec3 tint = spar_deposit==1 ? mix(vec3(0.36,0.028,0.011),vec3(1,0.31,0.046),grain.r) :
		(spar_deposit==4 ? vec3(0.12,0.63,0.21) : vec3(0.75,0.92,1));
	float below = 0.46-q.y;
	float slope = q.y+0.38*abs(q.x)-0.07*grain.g;
	float gap = 0.31-slope;
	vec4 layer = phantom_layer(below,gap,abs(gap),grain,tint,0.48);
	float key = max(0.0,dot(n,vec3(-0.68,0.42,0.6)));
	float glint = smoothstep(0.63,0.99,dot(reflect(d,n),vec3(-0.64,0.68,0.36)));
	layer.rgb *= (0.32+0.72*key+0.68*glint)*exp2(-t*vec3(0.42,0.78,1.1));
	layer.a += (0.12+0.36*grain.b+0.19*key)*smoothstep(-0.46,0.22,q.y);
	layer.a = min(0.92,layer.a)*smoothstep(0.0,0.036,min(t,reach-t));
	return layer;
}

vec3 spar_core(vec3 light, vec3 p, vec3 d, float reach, float visibility) {
	p.z *= 1.86;
	d.z *= 1.86;
	vec2 span = vec2(0,reach);
	vec3 face_in = vec3(0), face_out = vec3(0);
	core_slab(p,d,vec3(0.82,0.42,0.39),0.278,span,face_in,face_out);
	core_slab(p,d,vec3(-0.81,0.32,0.49),0.276,span,face_in,face_out);
	core_slab(p,d,vec3(0.11,-0.72,0.68),0.293,span,face_in,face_out);
	if (span.y<=span.x) return light;
	vec4 a = spar_wall(p+d*span.x,face_in,span.x,reach,normalize(d));
	vec4 b = spar_wall(p+d*span.y,face_out,span.y,reach,normalize(d));
	vec4 layer = phantom_pair(a,b,span.y-span.x);
	return mix(light,layer.rgb+light*0.38,visibility*layer.a);
}
#endif
#else
// Truncated pinacoid and flat terminations of beryl.
vec3 relic_walls(vec3 light, vec3 p, vec3 d, float reach, float visibility) {
	bool twin = ghost_style==7 || ghost_style>=13;
	bool meadow = ghost_style==8;
	bool aqua = ghost_style==10 || ghost_style==11;
	for (int i=0; i<2; i++) {
		float side = i==0 ? -1.0 : 1.0;
		vec3 n = vec3(0.13*side,0.12,1);
		float den = dot(d,n);
		if (abs(den)<0.08) continue;
		float t = (side*0.104-dot(p,n))/den;
		vec3 q = p+d*clamp(t,0.0,reach);
		float mask = visibility*smoothstep(0.0,0.045,min(t,reach-t))*smoothstep(0.08,0.39,abs(den));
		if (mask<=0.0) continue;
		vec4 grain = textureLod(relic_map,q.xy*0.83+fract(seed)+side*0.24,1.3);
		vec4 dust = textureLod(relic_map,q.xy*2.35-side*0.13,0.9);
		float moss = grain.b+0.29*grain.a+0.29*dust.b;
		float x = abs(q.x+side*0.033);
		float y = q.y;
		float width = aqua ? 0.38+0.081*side : 0.431;
		float top = (aqua ? 0.13+0.157*side : 0.25)+0.09*q.z;
		float below = top-y-max(0.0,x-(twin ? 0.23 : 0.33))*(twin ? 1.16 : 0.39);
		float gap = min(below,width-x);
		float ridge = min(abs(below),abs(width-x)+0.022);
		mask *= (1.0-smoothstep(0.52,0.88,below+0.21*(0.6-moss)));
		float coating = smoothstep(0.18,0.76,moss)*(meadow ? 0.87 : 0.21);
		coating += (1.0-smoothstep(0.0,0.14,below-0.062*moss))*0.41;
		vec3 mineral = meadow ? vec3(0.021,0.084,0.006)*(0.16+1.24*grain.r+1.1*(1.0-smoothstep(0.0,0.082,below))) :
			(ghost_style==10 ? vec3(0.081,0.55,0.23) : vec3(0.52,0.87,0.79));
		if (ghost_style==13) coating *= 0.4;
		if (ghost_style==14) mineral = vec3(0.13,0.38,0.041)*(0.47+grain.g);
		float rim = 1.0-smoothstep(0.001,0.047,ridge);
		mask *= smoothstep(-0.02,0.019,gap+0.028*(dust.b-0.4));
		vec3 lit = mineral*(0.17+0.52*grain.r+0.38*dust.r+0.59*rim)+light*(meadow ? 0.13 : 0.37);
		light = mix(light,lit,mask*min(0.93,coating+0.56*rim)*(0.61+0.27*side));
	}
	return light;
}

// Two faces of a buried prism roof. Intersect both sloping sheets,
// fading the mineral deposit down the flanks and picking out the arris.
vec3 buried_cap(vec3 light, vec3 p, vec3 d, float reach, float visibility, float width, float top) {
	bool cube = ghost_style == 4;
	float pitch = cube ? 0.0 : 0.92;
	vec3 ice = ghost_style == 0 ? vec3(0.13,0.83,0.39) :
		(ghost_style == 1 ? vec3(1.0,0.94,0.79) : vec3(0.58,0.83,1.0));
	for (int i=0; i<2; i++) {
		float side = i==0 ? -1.0 : 1.0;
		vec3 slope = cube ? vec3(0.23,0.16,side) : vec3(0.0,0.68,side);
		float den = dot(d,slope);
		if (abs(den)<0.06) continue;
		float t = (0.32*width-dot(p,slope))/den;
		vec3 a = p+d*clamp(t,0.0,reach);
		float x = abs(a.x);
		float y = top-a.y;
		float gap = cube ? max(x-width,abs(y-width)-width) : max(x-width,pitch*x-y);
		float rise = y-pitch*x;
		vec4 grain = textureLod(skin,a.xy*0.81+fract(seed)+side*0.23,1.15);
		float fleck = grain.b+0.38*grain.g+grain.a;
		float cap = 1.0-smoothstep(0.01,0.19,rise-0.08*fleck);
		float fade = cube ? 1.0 : 1.0-smoothstep(0.26,0.62,y);
		float ridge = 1.0-smoothstep(0.003,0.033,abs(gap));
		float seam = 1.0-smoothstep(0.0,0.021,min(abs(gap+0.069),x));
		float mask = (1.0-smoothstep(-0.008,0.01,gap))*fade;
		mask *= smoothstep(0.0,0.039,min(t,reach-t))*smoothstep(0.06,0.28,abs(den));
		float dust = (cube ? 0.085 : 0.045+0.42*cap)+0.58*ridge+0.28*seam;
		float glint = smoothstep(0.24,0.96,abs(den+sign(a.x)*d.x*0.7));
		vec3 frost = ice*(0.23+0.62*fleck+glint*0.41+0.56*ridge)+0.56*light;
		light = mix(light,frost,visibility*mask*min(0.92,dust*(0.58+fleck))*(0.55+0.33*side));
	}
	return light;
}
#endif
#endif

#ifdef GEM_WINDOW
uniform float dome_lift;
#include "res://shaders/astra/gem_species.gdshaderinc"
#endif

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
	vec3 start = transpose(inner_axes)*(p-inner_origin.xyz)*inner_origin.w;
	vec3 dir = transpose(inner_axes)*ray;
#ifdef GEM_ORBIT_ONLY
	// The planet occupies a small part of the window. Misses need
	// neither the exit-face search nor any surface or ring shading.
	if (!has_rutile && !has_plume) {
		vec3 origin = start-vec3(0,0,dome_lift+0.018);
		vec3 off = origin-dir*dot(origin,dir);
		float radius = orbit.w*(planet_id==7 || dot(moon_center,moon_center)>0.0 ? 2.08 : (planet_id==1 ? 1.46 : 1.08));
		if (dot(off,off)>radius*radius) return light;
	}
#endif
	float travel;
	next_face(p,ray,travel);
	float reach = travel*inner_origin.w;
	float facing = smoothstep(0.04,0.45,-dot(incident,n));
	float transmission = facing*(0.44+0.56*crown);
	float front = crown*smoothstep(0.66,0.92,-dot(incident,up));
	vec3 tint = mix(vec3(1.0),dye,0.13);
	mat3 frame = world*inner_axes;
#ifdef GEM_WINDOW
	vec3 bed = start-vec3(0,0,dome_lift);
#endif
#ifdef GEM_PHANTOM
	float tilt = 0.34*(fract(seed)-0.5);
#ifdef GEM_AMBER
	tilt *= 4.0;
#endif
#ifdef GEM_SPAR
	tilt = 0.41+tilt*1.6;
#endif
	mat2 roll = mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)));
	vec3 old = vec3(roll*start.xy,start.z-0.07);
	vec3 look = vec3(roll*dir.xy,dir.z);
	float visible = transmission*(has_rutile ? 0.78 : 1.0);
#ifdef GEM_AMBER
	light = amber_core(light,vec3(old.xy,bed.z+0.035),look,reach,visible);
#elif defined(GEM_SPAR)
	light = spar_core(light,vec3(old.xy,bed.z),look,reach,visible);
#else
	if (ghost_style==3 || ghost_style==0) {
		light = buried_cap(light,old,look,reach,visible,0.34,0.055);
	}
	if (ghost_style>=5) light = relic_walls(light,vec3(old.xy,bed.z-0.07),look,reach,visible);
	else light = buried_cap(light,old,look,reach,visible,0.45,0.46);
#endif
#endif
#ifdef GEM_ANOMALY
	float phase;
	vec3 density = eclipse_density(transpose(inner_axes)*(-incident),dir,vec3(1),phase);
	// The rough changes its entire extinction spectrum under an
	// anomaly. Recover the pavilion's luminance before dyeing it.
	float value = dot(light,vec3(0.38,0.47,0.15));
	vec3 eclipse_light = mix(light,vec3(value),0.31+0.6*eclipse_shift)*exp2((vec3(1.89)-density)*0.98);
	vec3 core = eclipse(eclipse_light,bed-vec3(0,0,0.055),dir,reach,1.01,
		density*0.12,vec3(0.32,0.52,0.93),0.09,phase,core_tone);
	light = mix(light,core,transmission);
#endif
#ifdef GEM_CHLORITE
	light = garden_shelves(light,bed,dir,reach,transmission);
#endif
#ifdef GEM_FIRE_PLUME
	light = oxide_fan(light,start,dir,reach,frame,transmission);
#endif
#ifdef GEM_IRIS_VEIL
	vec4 veil = iris_veil(veil_clouds,veil_striae,2.0,tint,1.88,
		(start+vec3(0,0.58,-0.05))*1.84,dir,reach*1.84,vec3(1,0,0),fract(seed),true,1.3);
	if (beryl_veil) {
		veil.rgb *= vec3(0.32,0.51,0.43);
		light = mix(light,light*0.81+veil.rgb,veil.a*transmission*0.78);
	} else {
		light = mix(light,light*0.49+veil.rgb*(0.74+0.33*front),veil.a*transmission);
	}
#endif
#ifdef GEM_TRAPICHE
	light = trapiche_star(light,bed,dir,reach,transmission);
#endif
#ifdef GEM_SILK
	light = cats_eye(light,bed,dir,transpose(inner_axes)*(-incident),reach,transmission);
#endif
#ifdef GEM_HIDDEN_HORIZON
	light = evening_banks(light,bed,dir,reach,frame,transmission);
#endif
#ifdef GEM_KEEPERS_LOOM
	vec4 thread = loom(bed+vec3(0,loom_base,0),dir,reach,max(0.001,0.52*length(fwidth(bed))),frame,vec3(0.12),TIME);
	light = mix(light,lit_metal(light,thread.rgb,front,0.16),thread.a*transmission);
#endif
#ifdef GEM_MOON_TIDE
	light = moon_tide(light,bed,dir,reach,transmission);
#endif
#ifdef GEM_AQUAMARINE_INLAND_TIDE
	light = inland_sea(light,bed,dir,reach,frame,transmission);
#endif
#ifdef GEM_EMERALD_TIDE
	light = malachite_rings(light,bed,dir,reach,transmission);
#endif
#ifdef GEM_FERN
	light = gold_fern(light,bed,dir,reach,transmission,front);
#endif
#ifdef GEM_ROSE_SUNS
	float k = fract(seed);
	vec3 hub = vec3((k-0.64)*0.14,0.0,0.044);
	vec3 offset = vec3(0.169+0.044*k,0.16+0.13*k,0.074);
	vec4 a = rose_sun(frame,bed,dir,reach,hub-offset,0.21,k);
	vec4 b = rose_sun(frame,bed,dir,reach,hub,0.32+0.041*k,k+0.21);
	vec4 c = rose_sun(frame,bed,dir,reach,hub+offset,0.164,k-0.34);
	vec4 e = rose_sun(frame,bed,dir,reach,hub+vec3(-0.219,0.164,0.082),0.126,k);
	light = mix(light,a.rgb*1.21+light*0.24,a.a*transmission);
	light = mix(light,b.rgb*1.21+light*0.24,b.a*transmission);
	light = mix(light,c.rgb*1.21+light*0.24,c.a*transmission);
	light = mix(light,e.rgb*1.21+light*0.24,e.a*transmission);
#endif
#ifdef GEM_GILT_MICA
	vec4 flakes = gilt_mica(frame,bed,dir,reach,1.53,fract(seed),length(fwidth(bed)));
	light = mix(light,flakes.rgb*1.54+light*0.19,flakes.a*transmission);
#endif
#ifdef GEM_PLANET
	light = orrery(light,bed,dir,reach,dye,transmission);
#endif
#ifdef GEM_INKSPOTS
	vec4 branch = dendrite((start+vec3(0,0.91,-0.075))*1.42,dir,reach*1.42,vec3(1,0,0),
		2.44,max(0.001,0.65*length(fwidth(start))));
	float dark = step(dendrite_tint.w,0.2);
	vec3 ore = mix(lit_metal(light,branch.rgb*1.17,front,0.07),branch.rgb,dark);
	light = mix(light,ore,min(1.0,branch.a*1.27)*transmission);
#endif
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
#ifdef GEM_ENHYDRO
	light = mix(light,wet_seam(light,bed/0.485,dir,reach/0.485,frame),transmission);
#endif
	return light;
}
