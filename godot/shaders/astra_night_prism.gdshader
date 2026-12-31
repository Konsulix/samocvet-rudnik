shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

// A second optical pass on the existing facets. Points and light positions
// are in the studio's world. All ray intersections below are camera-relative,
// in units of one specimen, so zooming changes neither depth nor star size.
uniform sampler2D lagoon : repeat_enable, filter_linear_mipmap;
uniform sampler2D lanterns : repeat_enable, filter_linear_mipmap;
uniform sampler2D galactic : repeat_enable, filter_linear_mipmap;
uniform vec3 mineral = vec3(.51,.095,1.);
uniform vec3 horizon = vec3(.112,.48,1.);
uniform vec4 centre = vec4(.0,.0,.0,2.4);
uniform vec4 orbit = vec4(.0);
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

// Travel along the bent ray to three focal surfaces behind the facet.
// Smaller depths keep the brightest, nearest lights closer to the face.
// Each panorama turns once in specimen space. Its projected circumference
// sets the parallax, with a much smaller drift at the back of the crystal.
vec3 field(vec3 p, vec3 n, vec3 v, float incidence) {
	vec3 d = refract(-v,n,.655);
	vec2 bend = d.xy/max(.33,-d.z);
	vec2 q = p.xy + .26*bend*p.z;
	vec2 bearing = orbit.xy + orbit.zw;
	vec2 a = (q+.083*bend)/1.62 + bearing;
	vec2 b = (q+.196*bend)/1.04 + bearing + vec2(.364,.632);
	vec2 c = (q+.309*bend)/.64 + bearing + vec2(.217,.42);
	vec3 gas = texture(lagoon,b).rgb;
	vec3 front = texture(lagoon,a.yx+vec2(.48,.12)).rgb;
	vec3 distant = texture(lanterns,c).rgb;
	vec3 middle = texture(lanterns,b.yx).rgb;
	vec3 near_light = texture(lanterns,a).rgb;
	float depth = .33+.67*incidence;
	float soot = (1.-.74*gas.b)*(1.-.66*front.b);
	vec3 scatter = horizon*(.274*gas.r*gas.r+.043*front.g*front.g);
	scatter += mineral*(.177*gas.g*gas.g+.096*front.r*front.r);
	// Stars seen through the filament have a lower contrast than those
	// in front. Wrap the extra dust sample without repeating its core.
	vec2 dust_uv = vec2(b.x-.36*b.y,b.y*.54+q.x*.284)+vec2(.31,.43);
	vec3 dust = texture(galactic,dust_uv).rgb;
	scatter += (horizon*.22+mineral*.061)*(dust.r*.63+dust.b*.59)*(.20+front.r);
	scatter += vec3(.218,.125,.061)*dust.g;
	vec3 fog = vec3(.0007,.0014,.006)+.009*mineral;
	fog += (scatter + .31*soot*distant*distant)*(.11+1.74*soot);
	fog += middle*middle*(1.35-1.01*front.b);
	fog += near_light*near_light*(.57+3.99*smoothstep(.04,.26,length(near_light)));
	return fog*depth;
}

// A sky reflected from a polished face is on the other side of the
// normal. A whole face looks towards one patch of the sky at a time.
vec4 mirror(vec3 p, vec3 n, vec3 v, float incidence) {
	vec3 r = reflect(-v,n);
	vec2 xy = vec2(p.x,-p.y);
	vec2 cloud = xy*.487 + r.xy*vec2(.283,-.278);
	vec2 coord = cloud + vec2(.5,.53);
	coord.y += .31*cloud.x + r.z*.021;
	vec3 way = texture(galactic,coord).rgb;
	vec3 pin = texture(lanterns,cloud*.89 + .029*vec2(orbit.y,sin(orbit.x*TAU))).rgb;
	float metal = kind==10 ? .236 : (kind==9 ? .396 : .92);
	float glint = smoothstep(-1.,.51,r.z-.21*r.y);
	float wet = (1.-.56*incidence)*.44 + glint*.73;
	vec3 sky = vec3(.001,.006,.017) + vec3(.104,.209,.51)*(way.r+.71*way.b);
	sky += vec3(.58,.348,.189)*way.g;
	sky += vec3(.21,.56,.87)*.12*smoothstep(.23,.89,-r.y);
	// Gold reflects far less blue. Keep the malachite's concentric
	// green bands dark under the sheen. Compact glints stay separate.
	if (kind==9) sky *= vec3(.96,.67,.324);
	if (kind==10) sky *= vec3(.32,.68,.641);
	sky += pin*pin*(kind==8 ? 8.7 : 11.6);
	float silver = smoothstep(.16,.29,abs(coord.y-.49));
	float alpha = clamp(wet*metal*(.86-.65*silver+.47*way.r)
			+(.37+.44*glint)*length(pin),.0,.886);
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
