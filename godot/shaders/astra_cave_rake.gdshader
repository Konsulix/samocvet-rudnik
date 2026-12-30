shader_type canvas_item;
render_mode unshaded;

// Sample only the local copy. p is in layout points measured down from
// the brass. There is no second label, card texture or replacement price.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 axes;
#include "res://shaders/astra/cave_cut.gdshaderinc"
varying vec2 point;

void vertex() { point = VERTEX; }

vec2 shift(vec2 p) {
	return axes.xy*p.x+axes.zw*p.y;
}

float letter(vec3 c) {
	return smoothstep(.473,.695,c.g+.17*c.b);
}

// As the two torches gutter, the more distant shadow stretches away
// from the one that is still alight. Never shade the face of the type.
float letters(vec2 uv, vec2 p, vec3 base) {
	if (p.y<17. || p.x<6. || p.x>hit.z-6. || p.y>hit.w-67.) return 0.;
	float weight = smoothstep(0.,hit.z,p.x);
	float tilt = (1.-weight)*light.x-weight*light.y;
	vec2 d = vec2(1.48*tilt+.45*sin(light.z*7.1),1.53+.67*(1.-light.x));
	float a = letter(texture(screen,uv-shift(d)).rgb);
	float b = letter(texture(screen,uv-shift(d*1.77)).rgb);
	float c = letter(texture(screen,uv-shift(d*2.43+vec2(.58,.13))).rgb);
	return sat(.44*a+.26*b+.183*c)*(1.-letter(base));
}

// The return is just five points wide. The wrist puts a shallow dent
// into the whole section and three nails score its face, never sever it.
vec4 side_marks(float edge, float y, vec2 uv) {
	if (edge<0. || edge>7. || y< -148. || y> -10.) return vec4(0.);
	float age = hit.x-y/737.;
	float press = smoothstep(-.009,.068,age)*(1.-smoothstep(6.09,6.69,hit.x));
	if (press<.001) return vec4(0.);
	float bow = 1.-smoothstep(3.,62.,abs(y+79.));
	if (bow<=.001) return vec4(0.);
	float dent = 1.42*bow*press;
	float across = edge-dent;
	vec3 c = texture(screen,uv+shift(vec2(hit.y*dent,0.))).rgb;
	float frame = smoothstep(.08,.51,across)*(1.-smoothstep(4.44,4.96,across));
	float f = nail_at(hit.z-edge,y);
	float id = round(f);
	float grain = hash(floor(vec2(edge,y)*1.61));
	float d = (f-id)*(23.5+.026*y)+.18*(grain-.5);
	float score = 1.-smoothstep(.19,.62,abs(d));
	float burr = 1.-smoothstep(.06,.61,abs(d-.74));
	float stroke = (1.-smoothstep(.3,1.67,abs(d)))*.38;
	float lit = .34*bow*sin((y+67.)*.075);
	vec3 groove = c*(1.+lit);
	if (abs(id)<1.5) {
		float sharp = .84+.26*grain;
		groove *= 1.-stroke;
		groove = mix(groove,vec3(.162,.069,.023),score*sharp);
		groove += vec3(.96,.726,.36)*burr*sharp;
	}
	float cover = smoothstep(.0,.28,bow*press)*(1.-smoothstep(5.09,5.74,across));
	return vec4(mix(c,groove,press*frame),cover);
}

vec4 rake(vec2 p, vec2 uv) {
	if (hit.z<1.) return vec4(0.);
	float x = hit.y>0. ? p.x : hit.z-p.x;
	float edge = hit.z-x;
	float y = p.y;
	vec3 rest = texture(screen,uv).rgb;
	vec4 under = vec4(0.,0.,0.,letters(uv,p,rest));
	if (hit.x>=6.84 || y>185.) return under;
	if (y< -9.) return side_marks(edge,y,uv);
	if (x<4.5 || edge<4.5 || y<5.) return under;
	float f = nail_at(x,y);
	if (abs(f)>2.57) return under;
	float id = clamp(floor(f+.5),-2.,2.);
	float end = min(hit.w-43.,164.)+id*9.-9.6*id*id;
	if (y>end+5.) return under;
	float rough = hash(floor(vec2(x,y)*1.21));
	float fleck = hash(floor(vec2(x,y)*.53));
	float nick = chatter(y,id);
	vec4 k = cut(f,id,y,1.12*(fleck-.5)+.58*(rough-.5),nick);
	float dist = k.x;
	float dt = k.y;
	float length_k = 1.-smoothstep(end-48.,end+2.,y+.92*nick+fleck*5.2);
	float open = length_k*k.z;
	if (open<.001) return under;
	float inside = inset(edge,y);
	if (inside<5.) return under;
	float visible = 1.;
	if (inside<9.) {
		vec2 pull = buckle(dist,id,inside,k.z);
		// In the slit the *original* stone boundary is visible, even
		// where the brass on either side has been pulled further down.
		float exposed = smoothstep(4.96,5.34,inset(edge+pull.x,y-pull.y));
		visible = max(exposed,1.-smoothstep(-.30,.30,margin(k,id,rough,fleck)));
		if (visible<.001) return under;
	}
	// The same narrow incision widens into chipped stone below the lip.
	float rock = smoothstep(5.,14.,inside);
	float broad = (1.-abs(id)*.102)*(.89+.19*cos(id*4.9+.084*y));
	float radius = mix(1.38-.12*abs(id),2.91*broad,rock)*(.269+.731*open);
	float d = abs(dist);
	float grit = .52*fleck+.48*rough;
	float chip = rock*(1.63*grit+.34*nick);
	float line = 1.-smoothstep(radius-.65,radius+.58+chip,d);
	float skirt = 1.-smoothstep(radius+.43,radius+2.01+2.52*grit,d);
	float chip_edge = 1.-smoothstep(radius+1.15,radius+3.3+2.61*grit,d);
	float burr = max(0.,skirt-line);
	float slot = floor(f);
	float strip = 1.-step(2.0,abs(slot+.5));
	float shift_k = (1.-smoothstep(.765,1.66,dt))*smoothstep(-.018,.12,dt)*strip;
	float slide = mix(-3.85,7.36,step(.49,fract(slot*.5)))*shift_k;
	slide *= open*smoothstep(7.,24.,inside)*(1.-smoothstep(hit.w-78.,hit.w-58.,y));
	// Only the stone and lettering slide. Never fetch the window for
	// the space between the slits or pull the rolled edge into a groove.
	vec2 src = uv-shift(vec2(-.74*hit.y*slide,slide));
	vec3 old = texture(screen,src).rgb;
	vec3 c = old*(1.-letters(src,p,old));
	float bright = letter(old)*smoothstep(27.,48.,y);
	float keep = sat(1.-bright*smoothstep(.72,1.59,dt)*.89);
	float amber = .56+.20*light.x+.28*light.y;
	float pale = smoothstep(-.72,.59,dist);
	vec3 rim = mix(vec3(.156,.098,.064),vec3(.929,.676,.403),pale)*(.55+.56*rough);
	vec3 stone = vec3(.064,.034,.023)*(.52+.92*grit);
	stone += vec3(.281,.159,.079)*smoothstep(.21,1.13,d/max(radius,.12))*(1.-pale)*(.63+.48*grit);
	float scuff = chip_edge*(.19+.44*rough);
	float opening = smoothstep(0.,.39,open)*keep;
	c *= 1.-opening*scuff;
	c = mix(c,rim*amber,burr*opening);
	c = mix(c,stone*amber,line*opening);
	float joint = abs(mod(y+53.1*id,42.)-8.-dist*.51-.45*nick-1.11*fleck);
	float crack = (1.-smoothstep(.15,.83,joint))*smoothstep(-2.,4.,dist);
	crack *= 1.-smoothstep(6.7,11.38,dist+1.81*grit);
	c *= 1.-crack*.89*opening*rock;
	c += vec3(.43,.328,.25)*max(0.,chip_edge-skirt)*rough*opening;
	float hot = (1.-smoothstep(.013,.286,dt))*.62;
	float join = smoothstep(.41,.92,k.w)*(.79+.21*k.w);
	c += vec3(.95,.493,.148)*(hot+.52*join)*burr*opening;
	return vec4(c,visible);
}

void fragment() {
	COLOR = rake(point,SCREEN_UV);
}
