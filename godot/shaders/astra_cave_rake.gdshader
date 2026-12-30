shader_type canvas_item;
render_mode unshaded;

// Sample only the local copy. p is in layout points measured down from
// the brass. There is no second label, card texture or replacement price.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 axes;
uniform vec4 hit; // age from contact, hand, width, depth of panel
uniform vec3 light;
varying vec2 point;

void vertex() { point = VERTEX; }

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.0919,.1137));
	v += dot(v,v.zyx+31.71);
	return fract((v.x+v.z)*v.y);
}

float sat(float v) { return clamp(v,0.,1.); }

vec2 shift(vec2 p) {
	return axes.xy*p.x+axes.zw*p.y;
}

float letter(vec3 c) {
	return smoothstep(.473,.695,c.g+.17*c.b);
}

// As the two torches gutter, the more distant shadow stretches away
// from the one that is still alight. Never shade the face of the type.
float letters(vec2 uv, vec2 p, vec3 base) {
	if (p.y<50. || p.x<6. || p.x>hit.z-6. || p.y>hit.w-67.) return 0.;
	float weight = smoothstep(0.,hit.z,p.x);
	float tilt = (1.-weight)*light.x-weight*light.y;
	vec2 d = vec2(1.48*tilt+.45*sin(light.z*7.1),1.53+.67*(1.-light.x));
	float a = letter(texture(screen,uv-shift(d)).rgb);
	float b = letter(texture(screen,uv-shift(d*1.77)).rgb);
	float c = letter(texture(screen,uv-shift(d*2.43+vec2(.58,.13))).rgb);
	return sat(.44*a+.26*b+.183*c)*(1.-letter(base));
}

vec4 rake(vec2 p, vec2 uv) {
	if (hit.z<1.) return vec4(0.);
	float age = hit.x;
	bool right = hit.y>0.;
	float x = right ? p.x : hit.z-p.x;
	float y = p.y;
	bool panel = y>6. && x>4.5 && x<hit.z-4.5;
	vec3 rest = texture(screen,uv).rgb;
	vec4 under = vec4(0.,0.,0.,letters(uv,p,rest));
	// In the window only the narrow vertical return of the metal frame
	// can take the blow. There is no stroke through the floating skull.
	if (age>=6.84 || x>hit.z+3. || x<3. || (!panel && y< -6.1 && x<hit.z-7.5)) return under;
	float middle = hit.z*.854-.40*y-y*y*(y>0.?.00375:-.00158);
	float space = 23.5+.026*y;
	float f = (x-middle)/space;
	if (abs(f)>2.57 || y>185.) return under;
	float id = clamp(floor(f+.5),-2.,2.);
	float end = min(hit.w-43.,164.)+id*9.-9.6*id*id;
	float dt = age-(y+id*id*4.9-id*1.48)/737.;
	float progress = smoothstep(-.012,.021,dt);
	if (progress<=.001) return under;
	float closing = 6.58-max(-6.,y)*.00663-id*.061;
	float mended = 1.-smoothstep(closing-.5,closing,age);
	if (mended<=.001) return under;
	float corner = max(0.,26.-(hit.z-x));
	float band = 2.42+.022*corner*corner;
	float from_rail = y-band;
	float from_side = hit.z-2.57-x;
	float rail = 1.-smoothstep(2.42,7.23,abs(from_rail));
	float side = 1.-smoothstep(1.98,5.25,abs(from_side));
	float metal = max(rail,side*(1.-smoothstep(-2.,13.,y)));
	if (metal<.001 && !panel && y< -6.) return under;
	float rough = hash(floor(vec2(x,y)*1.21));
	float fleck = hash(floor(vec2(x,y)*.53));
	float nick = sin(.142*y+1.84*id)+.45*sin(.78*y-id*1.64);
	float length_k = 1.-smoothstep(end-48.,end+2.,y+.92*nick+fleck*5.2);
	float open = length_k*progress*mended;
	if (open<.001) return under;
	// Stone gives along the grain. The outside nails have a shorter
	// purchase. Fine tears break away from the floor of a longer cut.
	float dist = (f-id)*space+.59*nick+1.12*(fleck-.5)+.58*(rough-.5)+.53*sin(.27*y+1.8*id);
	float broad = (1.-abs(id)*.102)*(.89+.19*cos(id*4.9+.084*y));
	float radius = (2.91+1.37*metal)*broad*(.269+.731*open);
	float d = abs(dist);
	float grit = .52*fleck+.48*rough;
	float chip = 1.63*grit+.34*nick;
	float line = 1.-smoothstep(radius-.65,radius+.58+chip,d);
	float skirt = 1.-smoothstep(radius+.43,radius+2.01+2.52*grit,d);
	float chip_edge = 1.-smoothstep(radius+1.15,radius+3.3+2.61*grit,d);
	float burr = max(0.,skirt-line);
	float slot = floor(f);
	float strip = 1.-step(2.0,abs(slot+.5));
	float shift_k = (1.-smoothstep(.765,1.66,dt))*smoothstep(-.018,.12,dt)*strip;
	float slide = mix(-3.85,7.36,step(.49,fract(slot*.5)))*shift_k;
	slide *= open*smoothstep(4.,24.,y)*(1.-smoothstep(hit.w-78.,hit.w-58.,y));
	// Displace alternate strips of the captured type tangentially. Curl
	// the brass towards the pull, exposing torn bright and black faces.
	float crease = exp(-d*.185)*open;
	float tear = (1.-smoothstep(2.16,12.3,abs(from_rail)));
	float kink = crease*tear*(7.76+1.64*nick+2.17*grit);
	float fold = side*crease*(4.67+grit*2.1);
	vec2 offset = vec2(hit.y*(-.74*slide-.27*kink-fold),slide+kink+fold*.61);
	vec2 src = uv-shift(offset);
	vec3 old = texture(screen,src).rgb;
	vec3 c = old*(1.-letters(src,p,old));
	float bright = letter(old);
	float keep = sat(1.-bright*smoothstep(.72,1.59,dt)*.89);
	float amber = .56+.20*light.x+.28*light.y;
	float pale = smoothstep(-.72,.59,dist);
	vec3 rim = mix(vec3(.156,.098,.064),vec3(.929,.676,.403),pale)*(.55+.56*rough);
	vec3 stone = vec3(.064,.034,.023)*(.52+.92*grit);
	stone += vec3(.281,.159,.079)*smoothstep(.21,1.13,d/max(radius,.12))*(1.-pale)*(.63+.48*grit);
	vec3 glint = mix(vec3(.545,.265,.083),vec3(1.27,1.032,.651),pale);
	rim = mix(rim,glint*(.81+.4*grit),metal);
	stone = mix(stone,vec3(.033,.016,.009)+vec3(.62,.313,.091)*(1.-pale)*smoothstep(.82,3.8,d),metal);
	float scuff = chip_edge*(.19+.44*rough);
	float opening = smoothstep(0.,.39,open)*keep;
	c *= 1.-opening*scuff;
	c = mix(c,rim*amber,burr*opening);
	c = mix(c,stone*amber,line*opening);
	// A dragged edge of brass stays bright beside the hole. A closing
	// seam catches the torch only for the last instant as it rejoins.
	// A hairline occasionally runs obliquely to the following tooth.
	float joint = abs(mod(y+53.1*id,42.)-8.-dist*.51-.45*nick-1.11*fleck);
	float crack = (1.-smoothstep(.15,.83,joint))*smoothstep(-2.,4.,dist);
	crack *= 1.-smoothstep(6.7,11.38,dist+1.81*grit);
	c *= 1.-crack*.89*opening*(1.-metal);
	c += vec3(.43,.328,.25)*max(0.,chip_edge-skirt)*rough*opening;
	float rolled = smoothstep(1.61,4.2,kink)*(.27+.67*rough);
	c += glint*rolled*smoothstep(.7,1.42,from_rail)*(1.-smoothstep(2.17,5.4,from_rail))*(1.-line);
	// A bent lip of metal, lit on the upturned edge. Keep its silhouette
	// slightly proud of the divider. Break individual tabs at the roots.
	if (from_rail>-8. && from_rail<6. && d<11.) {
		float tooth = dist*(abs(id)>.5 && id<1.5 ? -1. : 1.);
		float curl = tooth+from_rail*.63;
		float cuff = smoothstep(1.61,4.14,curl)*(1.-smoothstep(6.7,9.,curl));
		float v = from_rail+max(0.,8.36-tooth)*(.98+.23*id)*open;
		float tab = cuff*smoothstep(-1.17,.23,v+.68*fleck)*(1.-smoothstep(1.19,3.6,v));
		float edge = 1.-smoothstep(0.,1.61,abs(v+.21));
		vec3 facing = vec3(.175,.087,.034)+vec3(1.03,.826,.571)*edge;
		facing += vec3(.61,.349,.124)*smoothstep(4.79,7.44,curl)*(.71+.63*grit);
		c = mix(c,facing*amber,tab*open);
	}
	float hot = (1.-smoothstep(.013,.286,dt))*(.62+metal*.87);
	float join = smoothstep(.41,.92,1.-mended)*(1.-mended*.21);
	c += vec3(.95,.493,.148)*(hot+.52*join)*burr*opening;
	return vec4(c,1.);
}

void fragment() {
	COLOR = rake(point,SCREEN_UV);
}
