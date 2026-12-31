shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;
#include "res://shaders/astra/night_light.gdshaderinc"

// A second optical pass on the existing facets. Points and light positions
// are in the studio's world. All ray intersections below are camera-relative,
// in units of one specimen, so zooming changes neither depth nor star size.
uniform sampler2D lagoon : repeat_enable, filter_linear_mipmap;
uniform sampler2D galactic : repeat_enable, filter_linear_mipmap;
uniform vec3 mineral = vec3(.51,.095,1.);
uniform vec3 horizon = vec3(.112,.48,1.);
uniform vec4 centre = vec4(.0,.0,.0,2.4);
uniform vec4 orbit = vec4(.0);
uniform vec2 sweep = vec2(.0);
uniform vec4 lamp = vec4(.0);
uniform vec4 birth = vec4(.0);
uniform float phase = .0;
uniform float gain = 1.;
uniform int kind = 0;
varying vec3 site;
varying vec3 seed_pos;
varying vec3 to_light;
varying float pane;

vec3 unit(vec3 v) {
	return v * inversesqrt(max(dot(v,v),.0000001));
}

void vertex() {
	float scale = 1./max(centre.w,.001);
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	site = mat3(VIEW_MATRIX)*(world-centre.xyz)*scale;
	seed_pos = mat3(VIEW_MATRIX)*(birth.xyz-world)*scale;
	to_light = mat3(VIEW_MATRIX)*(lamp.xyz-world)*scale;
	// Native cutters leave their bevel/cleavage codes in the vertex
	// buffer. A chipped edge must keep the original mineral's highlights.
	pane = 1.;
	if (kind==1) pane = 1.-smoothstep(.15,.37,COLOR.a);
	if (kind==2 || kind==6 || kind==7) pane = 1.-smoothstep(.69,.87,COLOR.b);
	if (kind==3) pane = 1.-smoothstep(.25,.78,COLOR.b);
	if (kind==4) pane = 1.-.86*smoothstep(.15,.91,COLOR.b);
	if (kind==5) pane = 1.-.88*mod(round(UV.x),2.);
	if (kind==8) pane = 1.-smoothstep(.69,.90,COLOR.b);
	// A microscopic bias prevents z fighting without growing the silhouette.
	POSITION = PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
	POSITION.z += .0000012*POSITION.w;
}

// Periodic coordinates: the yaw wraps by one full turn. All attributes,
// including the clock, belong to the source, never to the screen pixel.
vec4 star_seed(vec2 id) {
	vec4 h = fract(id.xyxy*vec4(.1031,.103,.0973,.1099)+vec4(.17,.48,.31,.06));
	h += dot(h,h.wzxy+19.19);
	return fract((h.xxyz+h.yzzw)*h.zywx);
}

// Analytic stars rather than bright pixels in a panorama. One cell per
// source, with finite wings kept inside the cell. Convolve with a round
// pixel footprint and a short exposure along the motion of the ray.
vec3 stars(vec2 uv, float count, vec2 travel, float power) {
	vec2 x = uv*count;
	vec2 dx = dFdx(x);
	vec2 dy = dFdy(x);
	vec4 s = star_seed(mod(floor(x),count));
	float mag = s.z*s.z;
	float flare = smoothstep(.62,1.,mag);
	vec2 offset = (s.xy-.5)*(.72-.29*flare);
	vec2 v = fract(x)-.5-offset;
	float dist2 = dot(v,v);
	float limit = .5-max(abs(offset.x),abs(offset.y));
	if (dist2>=limit*limit) return vec3(0.);
	float pulse = twinkle(phase,fract(s.x+2.7*s.w),s.y);
	float radius = (.021+.016*mag)*(.96+.084*pulse);
	float r2 = radius*radius;
	float pixel = .5*(dot(dx,dx)+dot(dy,dy));
	float w2 = r2+.49*pixel;
	vec2 motion = .31*count*travel;
	float spread = w2+dot(motion,motion);
	float speed = dot(v,motion);
	float d2 = max(.0,dist2-speed*speed/spread)/w2;
	float core = exp2(-1.86*d2);
	float light = core+.115*exp2(-.173*d2);
	if (flare>.001) {
		vec2 blade = (v+vec2(-v.y,v.x)*(.07+.22*s.w))*inversesqrt(w2);
		light += flare*(.032*exp2(-.048*d2)+.322*diffraction(blade));
	}
	float k = r2*inversesqrt(max(w2*spread,.00000001));
	k *= 1.-smoothstep(.48,1.,dist2/(limit*limit));
	k *= power*pulse*(.071+.49*mag+1.46*mag*mag*mag*mag);
	vec3 tint = spectrum(s.w);
	// Keep the colour of the corona when adjacent facets split a bright star.
	float peak = light*k;
	peak /= 1.+.23*max(.0,peak-.72);
	return mix(tint*tint,vec3(1.),.52*core)*peak;
}

// Three focal surfaces along the refracted ray. At rest the nearest
// points drift past the much slower, more distant luminous clouds.
vec3 field(vec3 p, vec3 n, vec3 v, float incidence) {
	vec3 d = refract(-v,n,.655);
	vec2 bend = d.xy/max(.33,-d.z);
	vec2 q = p.xy + .26*bend*p.z;
	vec2 bearing = orbit.xy + orbit.zw;
	vec2 a = (q+.071*bend)/1.34 + bearing;
	vec2 b = (q+.192*bend)/.97 + bearing + vec2(.364,.632);
	vec2 c = (q+.308*bend)/.68 + bearing + vec2(.217,.42);
	vec2 tide = vec2(sin(.37*phase+orbit.z*TAU),cos(.29*phase+orbit.w*TAU));
	vec2 current = vec2(.0091,-.0056)*phase;
	vec3 eddy = textureLod(lagoon,b+current*.42,4.2).rgb;
	vec3 gas = texture(lagoon,b-current+.057*(eddy.rb-.5)).rgb;
	vec3 front = texture(lagoon,a.yx+vec2(.48,.12)+current*.71+.029*tide).rgb;
	// A deeper, thin luminous seam. It passes through the volume even
	// in a small cut. The foreground smoke can cover it independently.
	float slope = .33*sin(orbit.w*TAU+.17*phase);
	vec2 deep = q+.231*bend;
	vec2 dust_uv = vec2(b.x-.36*b.y+.41+.37*current.x,
			.5+deep.y*.61+deep.x*slope+.058*tide.x+.085*(eddy.r-eddy.b));
	vec3 dust = texture(galactic,dust_uv,.47).rgb;
	float depth = .33+.67*incidence;
	float soot = (1.-.79*gas.b)*(1.-.85*front.b);
	float glow = .83+.41*sin(phase*.66+5.7*eddy.b+3.1*gas.g);
	float cloud = gas.r*gas.r;
	float vein = dust.r*.57+dust.b*.74;
	vec3 scatter = horizon*(.193*cloud+.038*front.g*front.g)*glow;
	scatter += mineral*(.142*gas.g*gas.g+.083*front.r*front.r)*(1.61-.61*glow);
	scatter += (horizon*.239+mineral*.106)*vein*(.27+.79*front.r)*glow;
	scatter += mix(mineral,vec3(1.,.51,.21),.43)*.27*dust.g*glow;
	vec3 fog = vec3(.0007,.0014,.006)+.005*mineral;
	fog += scatter*(.071+1.73*soot);
	fog += mineral*.063*front.r*front.r*glow;
	// Cold stars are partly buried behind the dark foreground dust.
	// Drift is independent on each surface and continuous at the yaw seam.
	vec3 far = stars(c+current*.17,24.,sweep,.65);
	vec3 mid = stars(b.yx-current*.39,19.,sweep.yx,.94);
	vec3 close = stars(a+.014*tide+current*.49,12.,sweep,1.74);
	fog += far*(.143+1.38*soot)*(.49+.76*gas.r+.57*vein);
	fog += mid*(.24+1.03*(1.-front.b))*(.67+.55*eddy.g);
	fog += close*(.54+.69*front.r);
	return fog*depth;
}

// Reflect the night on the other side of the normal. Each polished
// surface catches just one strip of the galaxy; leave the studio's own
// highlights on either side of it, including the metal's brushed finish.
vec4 mirror(vec3 p, vec3 n, vec3 v, float incidence) {
	vec3 r = reflect(-v,n);
	vec2 xy = vec2(p.x,-p.y);
	vec2 cloud = xy*.572 + r.xy*vec2(.192,-.189);
	vec2 flow = vec2(.0056,-.0031)*phase;
	vec2 coord = cloud + vec2(.5,.53);
	coord.y += .31*cloud.x + r.z*.021;
	vec3 mist = texture(lagoon,cloud+orbit.zw+flow).rgb;
	coord.y += (mist.b-.5)*.067+.043*sin(.43*phase+orbit.w*TAU);
	vec3 way = texture(galactic,coord-vec2(.56*flow.x,.0)).rgb;
	float metal = kind==10 ? .31 : (kind==9 ? .55 : .95);
	float glint = smoothstep(-1.,.51,r.z-.21*r.y);
	float wet = (1.-.56*incidence)*.44 + glint*.73;
	float shine = .83+.38*sin(phase*.68+5.82*mist.g);
	float ribbon = exp2(-28.*(coord.y-.49)*(coord.y-.49));
	vec3 sky = vec3(.001,.004,.014) + vec3(.058,.136,.394)*(way.r+.76*way.b);
	sky += vec3(.49,.261,.143)*way.g;
	sky += (vec3(.026,.166,.39)*mist.r*mist.r+.08*mineral*mist.g)*shine;
	sky *= 1.-.84*mist.b;
	sky += vec3(.21,.56,.87)*.12*smoothstep(.23,.89,-r.y);
	// Gold reflects far less blue. Keep the malachite's concentric
	// green bands dark under the sheen. Compact glints stay separate.
	if (kind==9) {
		sky *= vec3(.96,.72,.44);
		sky += vec3(.42,.203,.073)*mist.r*mist.r*ribbon*shine;
	}
	if (kind==10) sky *= vec3(.34,.79,.78);
	vec2 map = cloud + orbit.zw + .023*vec2(orbit.y,sin(orbit.x*TAU));
	// On the hammered gold only a sliver of each source fits on a facet.
	// Use a broader, warmer image so the points survive the rough finish.
	float magnify = kind==9 ? 1.37 : 1.;
	vec3 pin = stars(map-flow*.53,kind==9 ? 16. : 22.,sweep*2.,2.05*magnify);
	pin += stars(map.yx+.66*flow,kind==9 ? 26. : 36.,sweep.yx*2.,.85*magnify);
	if (kind==9) pin *= vec3(1.63,1.35,1.18);
	sky += pin*(.63+glint)*(.61+.64*shine);
	float alpha = clamp(wet*metal*(.21+ribbon*(.86+.25*way.r))
			+(.31+.39*glint)*length(pin),.0,.864);
	return vec4(sky,alpha*pane);
}

void fragment() {
	vec3 v = unit(VIEW);
	vec3 n = unit(NORMAL);
	float facing = clamp(dot(n,v),.0,1.);
	float fresnel = 1.-facing;
	vec4 glass;
	if (kind==0) {
		// Host rock reflects a little cold light. No sky inside it.
		float rim = fresnel*fresnel;
		glass = vec4(vec3(.011,.041,.107)*(.12+rim),.29+.21*rim);
	} else if (pane<=.001 && lamp.w<=.0001) {
		glass = vec4(.0);
	} else if (kind>=8) {
		glass = mirror(site,n,v,facing);
	} else {
		float open = smoothstep(.031,.60,facing);
		float alpha = (.66+.16*open)*smoothstep(.027,.32,facing)*pane;
		glass = vec4(field(site,n,v,facing),alpha);
	}
	glass.a *= gain;
	vec3 light = vec3(.0);
	if (lamp.w>.0001) {
		vec3 l = unit(to_light);
		float flux = max(dot(n,l),.0);
		float halfway = clamp(dot(n,unit(l+v)),.0,1.);
		float k = lamp.w / (1.01+dot(to_light,to_light)*1.84);
		if (kind>0 && kind<8) {
			// A specular image of the hot head crosses the facet, then
			// falls away quickly. The much broader light within the cut
			// is filtered by its colour and by the density of the gas.
			vec3 hot = vec3(1.,.465,.162);
			vec3 internal = hot*mix(vec3(1.),mineral+.36*horizon,.46);
			vec3 mist = sqrt(clamp(glass.rgb,vec3(.0),vec3(.62)));
			float edge = .27*(1.-pane)+.174*fresnel;
			light = (internal+.49*mist)*(.013+(.124+edge)*flux*flux);
			float broad = pow(halfway,37.);
			float image = pow(halfway,196.);
			light += (.39*internal*edge+hot*.091)*broad + vec3(1.,.764,.432)*image*.83;
		} else {
			float spec = pow(halfway,kind==0 ? 22. : 59.);
			light = vec3(1.,.51,.19)*(.013+.312*flux*flux)
				+ vec3(1.,.843,.49)*(.86*spec+.163*fresnel*flux);
		}
		light *= k;
	}
	if (birth.w>.0001 && kind!=0) {
		// The pin is a real point in the specimen. Its image splits on
		// neighbouring facets, then converges as the light reaches the face.
		vec3 ray = unit(mix(-v,refract(-v,n,.66),.34*(1.-birth.w)));
		vec3 off = seed_pos-ray*dot(ray,seed_pos);
		float dd = dot(off,off);
		float k = birth.w;
		float spread = 1.+k*1.1;
		vec2 diffraction = abs(off.xy)*vec2(356.,301.)/spread;
		float rays = exp2(-3.1*min(diffraction.x,diffraction.y)-.23*max(diffraction.x,diffraction.y));
		light += k*(vec3(.76,.59,1.)*(.274*k*exp(-dd*147.)+.95*exp(-dd*1710.))
			+ vec3(4.41,3.54,2.63)*(exp(-dd*30400.)+.38*rays));
	}
	float a = min(.97,glass.a+max(light.r,light.b)*.32);
	ALBEDO = (glass.rgb*glass.a+light)/max(a,.0001);
	// Setup spans several frames. Let the original facet show through
	// until the first live camera, anchor and orbit are all known.
	ALPHA = a*smoothstep(.0,.233,phase);
}
