shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"
#include "res://shaders/cabinet_drive.gdshaderinc"

// One draw for a whole object, including its hardware. The light is
// baked at its place, only the reflections and fire pulse need the eye.
uniform sampler2D oak : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide : filter_linear_mipmap, repeat_enable;
uniform sampler2D slate : filter_linear_mipmap, repeat_enable;
uniform sampler2D prints : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D light_atlas : filter_linear, repeat_disable;

// The cups on the mantel: old silver with a warm patina, 0 - as painted.
uniform float silver = 0.0;
uniform float char_ = 0.0;

varying vec3 world;
varying flat int finish;
varying float across;

void vertex() {
	if (driven) drive(VERTEX_ID, VERTEX, NORMAL, TANGENT, BINORMAL, UV);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float packed = floor(COLOR.a * 255.+.5);
	finish = int(floor(packed/16.));
	across = mod(packed,16.)/15.;
}

float highlight(vec3 r, vec3 d, float focus) {
	float k = max(0.,1.-dot(r,cabinet_dir(d)));
	float lobe = 1./(1.+focus*k);
	return lobe*lobe/(1.+.39*dot(d,d));
}

float line(float d, float hardness) {
	float y = 1./(1.+hardness*abs(d));
	return y*y;
}

void fragment() {
	vec4 atlas = texture(light_atlas, UV2);
	vec3 data = atlas.rgb;
	vec3 light = data / max(vec3(.055), 1.-data);
	light = window_light(light, TIME);
	vec3 base = COLOR.rgb;
	vec3 map;
	float depth = .22;
	float contrast = .77;
	float polish = .042;
	float focus = 38.;
	float edge = smoothstep(.389,.502,abs(across-.5));
	if (finish == 0) {
		map = texture(oak,UV).rgb;
		contrast = 1.15;
		depth = .317;
		polish = .129;
		base += vec3(.129,.111,.084)*edge*smoothstep(.22,.77,map.r);
		base += vec3(.071,.098,.083)*max(0.,map.r-.51);
	} else if (finish == 1 || finish == 2 || finish == 8 || finish == 11) {
		map = texture(slate,UV).rgb;
		contrast = finish == 8 ? 1.6 : .81;
		depth = finish == 8 ? .63 : (finish == 11 ? .005 : .093);
		polish = finish == 2 ? .246 : (finish == 8 ? .073 : .618);
		focus = 61.;
	} else if (finish == 6) {
		vec3 ink = texture(prints,UV).rgb;
		bool wool = UV.x < .486;
		base *= wool ? vec3(.611,.557,.473)*ink.r : ink;
		map = texture(hide,UV*(wool ? vec2(19.,9.5) : vec2(10.,5.))).agb;
		if (wool) map.gb = ink.gb;
		contrast = wool ? .96 : .63;
		depth = wool ? .689 : .17;
		polish = .018;
	} else {
		vec4 relief = texture(hide,UV*(driven ? 1. : 1.37));
		map = relief.rgb;
		if (finish == 3) {
			polish = .31;
			focus = 19.;
			contrast = 1.15;
			depth = .38;
		} else if (finish == 4 || finish == 13) {
			map.r = relief.a;
			depth = .154;
			polish = .053;
			contrast = 1.49;
		} else if (finish == 12) {
			polish = .54;
			contrast = .31;
			depth = .045;
		}
	}
	if (silver > 0. && (finish == 1 || finish == 2)) {
		float tone = dot(base,vec3(.35,.45,.20));
		base = mix(base,vec3(.70,.60,.47)*(.36+1.55*tone),silver);
		light += vec3(.34,.29,.225)*silver;
	}
	vec3 view = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec2 slopes = (map.gb-vec2(.5))*depth;
	vec3 n = cabinet_dir(normal+mat3(INV_VIEW_MATRIX)*(TANGENT*slopes.x+BINORMAL*slopes.y));
	float rim = 1.-clamp(dot(view,n),0.,1.);
	vec3 r = reflect(-view,n);
	vec3 lamp = vec3(0.,3.451,0.)-world;
	vec3 fire = vec3(3.57,.521,0.)-world;
	vec3 reading = vec3(2.806,1.175,-2.053)-world;
	vec3 task = vec3(-1.97,1.28,-3.26)-world;
	vec3 candle = vec3(-1.14,.71,4.3)-world;
	float df = dot(fire,fire);
	float flame = hearth_pulse(TIME);
	float flicker = 1.+(flame-1.)/(1.+df*.68);
	float dip = dot(n-normal,cabinet_dir(lamp+fire*(2./(.6+df))));
	float pattern = max(.21,1.+(map.r-.5)*contrast);
	float key = clamp(.24+.78*light.r,.18,1.28);
	vec3 col = base * pattern * light * max(.33,1.+dip*1.81);
	vec3 spec = vec3(1.,.761,.567)*highlight(r,lamp,focus)*.72;
	spec += vec3(1.,.527,.205)*highlight(r,fire,focus)*flame*(night == STORM ? 4.27 : 2.35);
	spec += vec3(1.,.673,.328)*(
		highlight(r,reading,focus)+highlight(r,task,focus)+
		highlight(r,vec3(-1.6,2.,3.77)-world,focus)+
		highlight(r,vec3(-3.65,2.,1.51)-world,focus)+
		highlight(r,vec3(1.6,2.,3.77)-world,focus))*.86;
	spec += cabinet_glass_light()*highlight(r,vec3(0.,2.2,5.9)-world,14.);
	spec += vec3(1.,.559,.236)*highlight(r,candle,focus)*1.13;
	if (finish == 1 || finish == 2) {
		// Iron stays dark between little bands of skylight. Only the
		// stones' settings and chains keep their burnished surfaces.
		float polish_band = finish == 1 ? mix(.32,.765,smoothstep(.38,.648,base.r)) : .212;
		vec3 hue = mix(vec3(.711,.719,.74),vec3(1.,.762,.432),
			clamp((base.r-base.b)*2.48,0.,1.));
		float stripe = line(r.y+.257*r.x-.37,13.);
		float room = line(r.y-.13*r.z+.14,17.);
		float split = line(r.y-.316*r.z-.07,15.);
		col *= (.39+.28*max(0.,r.y));
		col += base*(.087+map.r*.161)*key;
		col += hue * key * polish_band * (1.57*stripe+.47*smoothstep(.84,.99,r.y)+.52*split+.03);
		col += key*(.022+polish_band*.12)*hue*(max(0.,n.y)+edge*.39);
		col += vec3(.647,.796,.931)*(room*.185+rim*rim*.17) * key;
	} else if (finish == 4 || finish == 13 || finish == 3) {
		// Warm nap at a tangent, a cooler edge on the leather.
		col += (base+vec3(.11,.08,.08))*key*rim*rim*(finish == 3 ? .54 : .69);
		if (finish == 4 && world.z < -3.423 && abs(world.x) < 1.23) {
			// The horizontal nap of the cushions catches the lamp.
			col += vec3(.161,.112,.084)*max(n.y,0.)*(.46+.72*map.r);
		}
		if (finish == 3) {
			// Creases are duller than the smoother, worn bulges of hide.
			float wear = smoothstep(.19,.692,map.r);
			col += vec3(.14,.11,.08)*key*edge*.52*pattern;
			float pane = line(r.y+.278*r.x-.49,6.);
			float gilding = line(r.y-.13*r.z+.14,11.);
			col += vec3(.18,.16,.13)*(pane+.63*gilding)*wear*key;
			col += key*vec3(.39,.27,.15)*wear*(
				highlight(r,task,8.)+highlight(r,reading,8.));
		}
	} else if (finish == 6) {
		if (UV.x < .486) {
			// The nap catches a little more light on the raised yarn.
			col += base*light*rim*rim*(.12+.14*map.r);
		} else if (UV.x < .85) {
			// Dye faded into the wool. The embroidered levels of the
			// mine remain readable in the patch between the two sconces.
			vec3 fibre = mix(vec3(dot(base,vec3(.29,.55,.16))),base,.574);
			col = fibre*(light+.111*key)*pattern*max(.35,1.+dip*1.81);
			col += vec3(.021,.017,.013)*key;
		}
	} else if (finish == 7) {
		float stem = abs(UV.x-.5);
		float vein = abs(fract((UV.y+stem*.48)*7.)-.5);
		col = base * (.142+light*.74) * (.79+.32*map.r);
		col += vec3(.206,.131,.047)*max(0.,dot(n,cabinet_dir(candle))) / (1.+3.*dot(candle,candle));
		col += base*vec3(.69,.78,.62)*(.04+.52*smoothstep(.33,.51,stem)+
			.51*(1.-smoothstep(.0,.038,stem))+.21*(1.-smoothstep(.0,.084,vein)));
	} else if (finish == 9) {
		// Exposed wicks and the bulbs under the reflectors.
		col = base*vec3(2.34,1.73,1.23);
		col += vec3(.4,.286,.091)*(1.-rim);
	} else if (finish == 11) {
		float beam = line(.233+r.x*.16+r.y,16.);
		float slab = smoothstep(-.25,.84,-r.y);
		col = base*(vec3(.57)+.47*light)*(1.+slab*1.36);
		col += base*beam*1.8 + vec3(.089,.115,.172)*(rim+slab*.31);
		col += vec3(.86,.95,1.)*line(r.x+r.y*.773-.46,19.);
		if (UV.x > 7.5) {
			// The lamp inside the geode glows from the foot of the
			// cluster. Catch a thin white bevel along each growth face.
			float facet = abs(UV.x-8.5);
			float bevel = smoothstep(.44,.507,facet);
			float inclusion = texture(slate,UV*vec2(.11,.29)).r;
			float body = .54+.39*max(0.,-r.y)+.41*line(r.z+.13*r.x-.24,9.);
			float foot = 1.-smoothstep(.12,.48,world.y);
			col = base * body * (.53+.31*inclusion);
			col += vec3(.29,.235,.164)*bevel * (.21+.93*base.g);
			col += (base+.49*base.g)*foot*foot*.51;
			col += vec3(.78,.68,.53)*line(r.y+r.z*.62-.15,23.);
		}
	} else if (finish == 8) {
		vec3 flake = texture(slate,UV*3.1+.224).rgb;
		float mica = smoothstep(.5,.71,.64*map.r+.36*flake.r);
		col *= (.77+.53*flake.r);
		col += vec3(.38,.31,.20)*light*(.26+abs(n.y)+edge*.33)*mica;
		col += vec3(.245,.224,.183)*light*smoothstep(.71,.81,flake.r);
	} else if (finish == 12) {
		if (base.r > base.g*1.35 && base.g > max(.169,base.b*1.55)) {
			// The hot lower edge of the amber glass over the book.
			float mantle = 1.-clamp(normal.y,0.,1.);
			col += vec3(.319,.161,.037) * (.27+.73*mantle);
			col += vec3(.48,.346,.108)*(1.-smoothstep(1.181,1.228,world.y));
		}
		col += vec3(.097,.168,.143)*rim*rim;
		col += vec3(.494,.621,.759)*line(r.y+.28*r.x-.51,16.);
	}
	col += spec*polish*key*clamp(.65+.77*map.r,.43,1.33);
	if (driven) {
		// The lamp on the post grazes the outer lip and the wooden grip.
		vec3 west = vec3(-3.676,1.99,-1.523)-world;
		float wash = max(0.,dot(n,cabinet_dir(west)))/(1.+dot(west,west));
		col += base * vec3(.69,.46,.31)*wash;
		col += vec3(.66,.394,.174) * highlight(r,west,27.) * (finish == 0 ? .29 : .68);
	}
	if (silver > 0. && (finish == 1 || finish == 2)) {
		// Rubbed bright on the bulges, a long warm glint from the fire below.
		float up = smoothstep(.25,.95,r.y*.5+.5);
		col = mix(col*.62,col*1.12,up);
		col += silver*vec3(1.,.83,.60)*(.52*line(r.y+.42,9.)+.40*line(r.x*.7+r.z*.7-.35,14.))*(.45+.6*map.r);
	}
	if (night != RAIN) {
		float velvet = finish == 6 && UV.x < .486 ? .469 : .698;
		col += cabinet_bounce(cabinet_spill(atlas.a),map.r,flame)*velvet;
	}
	col *= flicker*wick_pulse(TIME,world.x+world.z);
	if (char_ > 0.) {
		// A billet on the fire: black from the edges, embers in the cracks.
		float soot = smoothstep(0.,.55,char_);
		float crack = smoothstep(.50,.72,map.r+.06*sin(TIME*3.1+world.z*31.));
		col = mix(col,col*.13,soot);
		col += vec3(1.,.27,.03)*(crack*.9+.10)*soot*flame*(1.-.35*char_);
	}
	col *= cabinet_out(world);
	vec2 uv = SCREEN_UV-.5;
	col *= 1.04-.46*dot(uv,uv);
	col = cabinet_rolloff(col);
	col += vec3(.016,.020,.026)*max(0.,1.-col.r);
	ALBEDO = cabinet_linear(col);
}
