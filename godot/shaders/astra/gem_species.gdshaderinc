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
uniform float silk_tone;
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
		float x = q.x+shift*(1.0+0.14*j)+(0.06+0.26*silk_tone)*q.y+0.055*q.y*q.y;
		float gleam = exp2(-x*x*(256.0-127.0*j))+0.32*exp2(-x*x*26.0);
		float mask = (1.0-smoothstep(0.46,0.81,length(q)))*sheet_mask(t,reach);
		band += mask*(0.34+0.84*h)*gleam*(1.0-0.51*j);
	}
	return light+visibility*band*vec3(0.94,0.81,0.44);
}
#endif

#ifdef GEM_KEEPERS_LOOM
uniform float loom_base;
#define flash loom_flash
#include "res://shaders/astra/common/loom.gdshaderinc"
#undef flash
#endif

#ifdef GEM_HIDDEN_HORIZON
uniform bool blue_hour;

// The banks stay level as the holder rolls. The sun moves behind
// them. In azurite there is just a slit of copper over deep blue.
vec3 evening_banks(vec3 light, vec3 p, vec3 d, float reach, mat3 frame, float visible) {
	vec2 sky = vec2(frame[0].y,frame[1].y);
	sky *= inversesqrt(max(0.0001,dot(sky,sky)));
	vec2 east = vec2(sky.y,-sky.x);
	float k = fract(seed);
	float clock = TIME*(blue_hour ? 0.52 : 0.39)+TAU*k;
	float source = 0.31*sin(clock+1.6*k);
	float level = 0.2+0.07*sin(clock*0.78);
	for (int i=0; i<4; i++) {
		float j = float(i);
		float t = sheet_ray(p,d,vec3(0.063-0.032*j,-0.11+0.047*j,1),-0.022+0.064*j);
		if (t<=0.0 || t>=reach) continue;
		vec2 q = (p+d*t).xy;
		vec2 uv = vec2(dot(east,q),dot(sky,q));
		float mask = visible*sheet_mask(t,reach)*(1.0-smoothstep(0.46,0.79,length(uv*vec2(1,1.34))));
		if (mask<=0.0) continue;
		vec4 fog = textureLod(jardin,uv*vec2(1.13,1.82)+k-vec2(clock*0.081,0),1.81);
		float x = uv.x*(1.71-0.11*j)+k*5.3-j*2.7;
		vec4 ridge = textureLod(jardin,vec2(x*0.61,0.205*j),1.75);
		float peak = 0.19-j*0.124+0.082*sin(x*3.51+1.24*sin(x*2.36));
		peak += 0.15*(ridge.b-0.5)+0.051*(ridge.g-0.5)+0.017*cos(x*21.4);
		float gap = uv.y-peak;
		float lit = exp2(-4.9*abs(uv.x-source));
		if (i==0) {
			float dist = length(uv-vec2(source,level));
			vec3 sun = vec3(1.95,0.61,0.104)*exp2(-7.3*dist);
			if (!blue_hour) sun += vec3(2.4,1.93,0.87)*(1.0-smoothstep(0.041,0.059,dist));
			light += mask*sun*(0.6+0.5*fog.b)*(blue_hour ? 0.39 : 1.0);
			continue;
		}
		float rock = 1.0-smoothstep(-0.012,0.017,gap);
		float edge = exp2(-106.0*abs(gap));
		float mist = exp2(-18.0*abs(gap))*(0.24+0.48*fog.b);
		vec3 hue = blue_hour ? vec3(0.023,0.092,0.38) : vec3(0.052,0.28,0.32);
		vec3 bank = hue*(1.6-0.51*j)*(0.32+fog.b)+light*(blue_hour ? 0.12 : 0.26);
		bank += hue*mist+vec3(1.33,0.49,0.12)*((blue_hour ? 0.48 : 0.22)+1.29*lit)*edge;
		float opacity = clamp(0.69*rock+0.87*mist+edge,0.0,1.0);
		light = mix(light,bank,opacity*mask);
		if (blue_hour && i==1) break;
	}
	return light;
}
#endif

#ifdef GEM_FIELDS
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
vec2 particles(vec3 q, float k) {
	vec2 uv = vec2(q.x-0.64*q.z,q.y+0.38*q.z);
	return textureLod(fields,uv*0.41+vec2(k,0.64*k),1.2).ba;
}
#endif

#ifdef GEM_MOON_TIDE
// In amethyst the blue opalescent laminae are fixed in the glass.
// Integrate the near and far shoulders separately to let the crest
// brighten on edge without whitening the whole table.
vec3 moon_tide(vec3 light, vec3 p, vec3 d, float reach, float visibility) {
	float k = fract(seed);
	for (int i=0; i<3; i++) {
		float j = float(i)-1.0;
		float t = sheet_ray(p,d,vec3(0.13*j,0.08,1.0),0.048+0.113*j);
		if (t<=0.0 || t>=reach) continue;
		vec3 q = (p+d*t)*1.58;
		vec2 mist = particles(q*0.68,k);
		float wave = q.y+0.27*q.x-0.106*j+0.29*(mist.x-0.5);
		vec2 fine = particles(vec3(q.x,wave*8.6,q.z),k-0.51);
		float band = abs(wave+0.14*(fine.x-0.5));
		float crest = 1.0-smoothstep(0.008,0.143,band);
		float foam = (1.0-smoothstep(0.013,0.086,abs(band-0.176)))*fine.x;
		float weight = (0.25+crest+foam)*(0.29+0.68*mist.x+0.67*fine.y);
		weight *= (1.0-smoothstep(0.17,0.35,band))*(1.0-smoothstep(0.71,1.18,abs(q.x)));
		vec3 col = mix(vec3(0.027,0.081,0.29),vec3(0.14,0.39,0.65),crest);
		col += vec3(0.49,0.68,0.89)*(foam+fine.y*crest);
		light = mix(light,col*0.69+light*0.62,visibility*sheet_mask(t,reach)*min(0.56,weight*0.78));
	}
	return light;
}
#endif

#ifdef GEM_AQUAMARINE_INLAND_TIDE
// Three moving breakers share the gravity line. Place the nearest
// below the other two, so each shows through its own band of water.
vec3 inland_sea(vec3 light, vec3 p, vec3 d, float reach, mat3 frame, float visible) {
	vec2 up = vec2(frame[0].y,frame[1].y);
	up *= inversesqrt(max(0.0001,dot(up,up)));
	vec2 across = vec2(up.y,-up.x);
	float k = fract(seed);
	for (int i=0; i<3; i++) {
		float f = float(i)-1.0;
		float t = sheet_ray(p,d,vec3(0.08*f,0.02,1),0.059+0.094*f);
		if (t<=0.0 || t>=reach) continue;
		vec2 q = (p+d*t).xy;
		vec2 st = vec2(dot(q,across),dot(q,up))*1.81;
		float a = st.x*3.2+k*TAU+0.91*f+TIME*0.81;
		float swell = 0.174*sin(a)+0.083*sin(2.31*a+TIME*0.21)-0.25*f;
		vec3 grain = textureLod(veil_clouds,st*vec2(0.71,1.33)+vec2(TIME*0.033+f,k),1.42).rgb;
		float y = st.y-swell+(grain.r-0.5)*0.14;
		float lip = 1.0-smoothstep(0.003,0.053,abs(y));
		float trough = 1.0-smoothstep(0.021,0.097,abs(y+0.067));
		float heel = smoothstep(-0.49,-0.067,y);
		float foam = smoothstep(0.58,0.78,grain.g+0.19*grain.b)*(1.0-smoothstep(0.013,0.22,abs(y)));
		float lean = 0.5+0.5*cos(a);
		vec3 water = mix(vec3(0.009,0.093,0.212),vec3(0.037,0.69,0.61),lean*heel);
		water *= 1.0-0.67*trough;
		water += vec3(0.49,0.67,0.74)*(lip*(0.48+0.71*lean)+1.25*foam);
		float mask = max(0.84*heel*(1.0-smoothstep(-0.013,0.037,y)),max(lip,foam));
		mask *= sheet_mask(t,reach)*(1.0-smoothstep(0.72,1.29,length(st)));
		light = mix(light,water+light*0.39,visible*mask*0.85);
	}
	return light;
}
#endif

#ifdef GEM_EMERALD_TIDE
// Four warped fronts of the well in emerald_garden, spaced for a
// shallow pavilion. A copper pulse runs outwards along the rims.
vec3 malachite_rings(vec3 light, vec3 p, vec3 d, float reach, float visible) {
	float salt=fract(seed);
	float clock=TIME*0.68+salt*TAU;
	float flow=clock+sin(clock*0.51)*0.49;
	float height=1.08;
	for (int i=0;i<4;i++) {
		float k=float(i);
		vec3 n=vec3(-0.082+0.036*k,0.061-0.026*k,1.0);
		float t=sheet_ray(p,d,n,-0.07+0.088*k);
		if (t<=0.0 || t>=reach) continue;
		vec3 q=(p+d*t)*1.46;
		vec2 st=vec2(q.x,q.y/height-0.027);
		st-=vec2(0.13*cos(k*0.71+clock*0.56),0.065*sin(clock*0.41-k*0.91));
		st.x+=0.12*st.y+0.074*sin(st.y*6.1+flow*0.67+salt*3.0);
		st.y+=0.058*sin(st.x*8.15-flow*0.38);
		vec4 grit=textureLod(jardin,st*0.52+0.43*k+salt,1.33);
		vec2 arc=st/max(0.001,length(st));
		float bend=0.084*arc.x*arc.y+0.047*sin(4.3*arc.x+5.4*arc.y+0.6*flow);
		float r=length(st)+bend+0.063*(grit.b-0.48);
		float home=0.174+0.173*k+0.066*sin(flow-k*1.196-arc.x*0.64);
		float dist=r-home;
		float alpha=1.0-smoothstep(0.057,0.139,abs(dist)+0.029*grit.g);
		if (alpha<=0.0) continue;
		float fine=0.5+0.5*sin(r*149.0+grit.r+2.7*sin(r*46.0)+k);
		float silica=0.5+0.5*cos(31.0*dist-0.61*k+0.56*fine);
		float rim=1.0-smoothstep(0.002,0.026,abs(dist-0.031+grit.b*0.01));
		float fire=pow(max(0.0,0.5+0.5*cos(r*8.71-2.0*flow+arc.x*1.6)),7.0);
		vec3 malachite=mix(vec3(0.003,0.021,0.017),vec3(0.081,0.91,0.43),silica*silica*(0.46+0.43*fine));
		malachite*=0.28+0.62*grit.b+0.59*grit.a;
		malachite+=rim*mix(vec3(0.22,0.49,0.36),vec3(1.87,0.56,0.09),fire)*(0.48+0.82*grit.b);
		malachite+=fire*vec3(0.49,0.164,0.027)*(0.098+0.9*grit.a);
		light=mix(light,malachite*0.78+light*0.29,alpha*sheet_mask(t,reach)*visible*0.89);
	}
	return light;
}
#endif

#ifdef GEM_FERN
vec3 gold_fern(vec3 light, vec3 p, vec3 d, float reach, float visible, float front) {
	float k = silk_tone;
	float bend = (k-0.5)*0.68;
	mat2 turn = mat2(vec2(cos(bend),sin(bend)),vec2(-sin(bend),cos(bend)));
	for (int i=0; i<2; i++) {
		float j = float(i);
		vec3 n = vec3(0.17-0.39*j,0.09+0.081*j,1.0);
		float t = sheet_ray(p,d,n,0.038+0.063*j);
		if (t<=0.0 || t>=reach) continue;
		vec2 q = turn*(p+d*t).xy;
		vec2 uv = vec2(0.50,0.56)+vec2(k<0.37 ? -0.74 : 0.74,-0.81)*q;
		vec2 leaf = textureLod(silk_map,uv,0.76).rg;
		float fill = smoothstep(0.041,0.46,mix(leaf.g,leaf.r,j))*sheet_mask(t,reach);
		float shine = 0.5+0.5*sin(q.x*13.0+q.y*15.0+6.14*d.x);
		float foil = smoothstep(0.18,0.84,shine);
		vec3 metal = mix(vec3(0.78,0.25,0.013),vec3(1.71,1.09,0.32),foil);
		light = mix(light,lit_metal(light,metal,front,0.19),visible*fill*(0.83+0.17*j));
	}
	return light;
}
#endif

#ifdef GEM_ROSE_SUNS
// Rose-coloured spherulites. Crystal fibres grow out from nuclei on
// opposite sides of a healed crack. Sample by direction from the nucleus
// to keep the fine rays anchored to the growth as the specimen turns.
vec4 rose_sun(mat3 frame,vec3 p,vec3 d,float reach,vec3 center,float radius,float salt) {
	vec3 a = center-p;
	float t = clamp(dot(a,d),0.0,reach);
	vec3 x = (t*d-a)/radius;
	float r = length(x);
	if (r>=1.0) return vec4(0);
	vec3 u = x-d*max(0.04,0.46*(1.0-r));
	u *= inversesqrt(max(dot(u,u),0.000001));
	vec2 wisps = particles(3.21*u+0.19*x,salt);
	vec2 stain = particles(center+0.86*x,salt);
	vec2 teeth = particles(u*0.40,salt);
	vec2 fibre = particles(u*1.52+0.12*x,salt);
	float edge = 0.32+0.25*teeth.x+0.22*fibre.x+0.21*wisps.x+0.22*stain.x;
	float cover = 1.0-smoothstep(edge-0.18,edge,r);
	float rind = sqrt(max(0.0,edge*edge-r*r));
	float front = max(0.0,t-radius*rind);
	float back = min(reach,t+radius*rind);
	cover *= smoothstep(0.0,0.046,back-front);
	vec3 radial = frame*(x-rind*d);
	float sheen = clamp(0.62+dot(radial,vec3(-0.49,0.63,0.4)),0.13,1.21);
	float ribs = smoothstep(0.27,0.88,0.39*fibre.x+0.22*teeth.x+0.41*wisps.x+0.44*fibre.y);
	float core = smoothstep(0.02,0.42,r);
	vec3 rose = mix(vec3(0.074,0.006,0.026),vec3(0.67,0.099,0.139),core);
	rose += vec3(0.53,0.29,0.21)*ribs*core;
	rose *= (0.29+0.77*ribs+0.27*stain.x)*sheen*exp2(-vec3(0.69,1.04,0.52)*front);
	return vec4(rose,cover);
}

#endif

#ifdef GEM_GILT_MICA
// Mica books floating at several depths. Each little hexagonal flake
// has its own tilt, split edge and reflection of the softbox.
vec4 gilt_mica(mat3 frame,vec3 p,vec3 d,float reach,float height,float salt,float pixel) {
	vec4 result = vec4(0);
	for (int j=0; j<4; j++) {
		float layer = float(j)-1.5;
		vec3 n = normalize(vec3(0.12*layer,0.21*(salt-0.5),1.0));
		float den = dot(d,n);
		if (abs(den)<0.06) continue;
		float t = (0.052+layer*0.069*sign(den)-dot(p,n))/den;
		if (t<=0.0 || t>=reach) continue;
		vec3 q = p+t*d;
		vec2 uv = q.xy*(5.69+0.77*layer)+vec2(8.7*layer,salt);
		vec2 cell = floor(uv);
		vec3 rnd = fract(vec3(cell.xyx)*vec3(0.1031,0.11369,0.13787)+salt);
		rnd += dot(rnd,rnd.yzx+19.19);
		rnd = fract((rnd.xxy+rnd.yzz)*rnd.zyx);
		vec2 v = fract(uv)-0.5-0.35*(rnd.xy-0.5);
		vec2 axis = normalize(vec2(0.31,rnd.y-0.5));
		vec2 xy = vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
		xy.y *= 1.15+1.6*rnd.x;
		float edge = max(abs(xy.x),dot(abs(xy),vec2(0.5,0.866025)));
		float level = 0.51+q.y/height+0.077*q.x+0.056*q.z;
		vec2 stain = particles(q*0.43,salt);
		float radius = 0.048+0.237*rnd.z*rnd.z;
		float aa = clamp(pixel*4.6,0.003,0.15);
		float mask = 1.0-smoothstep(radius-aa,radius+aa,edge);
		mask *= smoothstep(0.0,0.08,min(t,reach-t))*smoothstep(0.19,0.41,level)*(1.0-smoothstep(0.66,0.85,level));
		vec3 tilt = normalize(n+vec3(rnd.xy-0.5,0.0)*1.8);
		vec3 ray = frame*reflect(d,tilt);
		float gleam = smoothstep(0.49,0.95,dot(ray,vec3(-0.52,0.66,0.53)));
		float lip = smoothstep(0.74,1.0,edge/radius)*smoothstep(-0.1,0.12,xy.y);
		mask *= smoothstep(0.11,0.47,stain.x+0.3*stain.y)*(1.0-smoothstep(0.44,0.72,length(q.xy)));
		vec3 metal = vec3(0.81,0.33,0.026)*(0.57+0.95*rnd.y+lip);
		metal += vec3(1.37,1.09,0.56)*(gleam*0.67+lip*0.25);
		result += (1.0-result.a)*vec4(metal*exp2(-vec3(0.51,0.87,0.46)*t),1.0)*mask;
	}
	return result;
}
#endif

#ifdef GEM_PLANET
#define body orb_light
#define flash orb_flash
#define pigment orb_pigment
#include "res://shaders/astra/common/planet.gdshaderinc"
#undef pigment
#undef flash
#undef body

// Compress depth to keep the near limb behind even a shallow crown.
// Transform both the ray and its length before tracing rings and moons.
vec3 orrery(vec3 light, vec3 p, vec3 d, float reach, vec3 dye, float visible) {
	if (planet_id==0 || orbit.w<=0.0) return light;
	vec3 scale = vec3(1,1,1.93);
	vec3 sky = light;
	vec3 ray = d*scale;
	planet_trace(sky,(p-vec3(0,0,0.018))*scale,ray,ray,reach*length(ray),(1.0-dye)*0.43);
	return mix(light,sky,visible*0.94);
}
#endif
