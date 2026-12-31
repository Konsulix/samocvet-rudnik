shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/pyre_front.gdshaderinc"
uniform int bird;
uniform vec4 finger[32];
uniform int touches;
varying vec2 sheet;
varying vec2 local;
varying vec4 id;
varying vec4 fire;
varying float region;

float trail(vec2 p) {
	float k = 0.;
	for (int i=0; i<touches; i++) {
		float age = max(.0,rhythm.x-finger[i].z);
		float f = 1.-smoothstep(.28,4.8,age);
		k = max(k,f*(1.-smoothstep(8.,39.,distance(p,finger[i].xy))));
	}
	return k;
}

void vertex() {
	float zone = floor((UV.y+.5)/3.);
	vec2 v = UV-vec2(0.,zone*3.);
	vec2 root = VERTEX-v;
	root.x *= frame.x/350.;
	if (zone<.5) root.y += frame.z;
	else if (zone<1.5) root.y *= frame.y/600.;
	else root.y += frame.z;
	float phase = COLOR.r;
	float angle = (COLOR.g-.5)*6.283185;
	float length_pt = COLOR.b*52.;
	float half_span = 13.*COLOR.a;
	vec2 axis = vec2(cos(angle),sin(angle));
	float d = edge_of_fire(root+.58*length_pt*axis);
	float shrink = 1.-smoothstep(3.,48.,d+9.*(phase-.5));
	float wave = .5+.5*sin(rhythm.x*1.46-length(root-front.xy)*.032+phase*3.66);
	float touch = trail(root+.55*length_pt*axis);
	float free = max(0.,v.y);
	angle += .039*(wave-.5)+(.15*touch+.34*shrink)*(phase-.5);
	axis = vec2(cos(angle),sin(angle));
	vec2 cross_axis = vec2(-axis.y,axis.x);
	vec2 p = root+axis*(v.y*length_pt*(1.-.39*shrink));
	p += cross_axis*(v.x*half_span*(1.-.54*shrink));
	p.y -= free*length_pt*(.076*touch+.045*shrink);
	VERTEX = p;
	sheet = p;
	local = v;
	id = COLOR;
	fire = vec4(shrink,wave,touch,d);
	region = zone;
}

void fragment() {
	float t = local.y;
	if (t<.0 || t>1.16 || fire.w< -36.) discard;
	vec2 p = sheet;
	float d = edge_of_fire(p);
	if (d<.3) discard;
	float seed = id.r;
	float wave = fire.y;
	float touch = fire.z;
	float shrink = fire.x;
	float sway = sin(t*3.4+seed*3.2);
	float bend = (.24+.37*(seed-.5))*sway*t;
	float x = local.x+bend;
	float u = abs(x);
	float at = clamp(t,.001,.999);
	float shape = pow(max(.0,sin(3.141593*pow(at,1.23))),.50-.16*seed);
	float width = max(.04,shape*(1.+.093*x+.065*sin(seed*24.+5.9*t)));
	float arc = t-u*(.32-.16*t)*(.93-.11*u);
	float v = arc+.13*sign(x)+.35*seed;
	float splits = abs(fract(4.1*v+.14*sin(16.*v))-.5);
	float gap = (1.-smoothstep(.006,.069,splits))*smoothstep(.39+.19*sin(17.*v),1.,u);
	float nick = .025*sin(183.*v+1.78*sin(46.*v))+.036*sin(77.*v);
	float hollow = u-width+nick+.39*gap;
	float dist = max((t-1.)*3.,hollow);
	float edge_width = clamp(.58*fwidth(dist),.032,.3);
	float mask = 1.-smoothstep(-edge_width,edge_width,dist);
	float shadow = (1.-smoothstep(-.05,.47,dist))*smoothstep(.06,.36,t);
	if (shadow<.008 && mask<.01) discard;
	float k = min(1.,u/max(.18,width));
	float shaft = (1.-smoothstep(.006,.039+min(.19,fwidth(x)*.63),u))*(1.-smoothstep(.74,.984,t));
	float ridge = peak((x+.10)*5.8);
	float notch = sin(74.*arc+seed*34.)*sin(39.*arc+sign(x));
	float freq = 83.+56.*id.b;
	float bars = sin(freq*arc+notch*.81+seed*25.)*(1.-smoothstep(2.2,5.1,freq*fwidth(arc)));
	float shine = peak((x+.36+.14*sway)*2.56)*(1.-.48*k)*(.51+.49*seed);
	vec3 plum = mix(vec3(.043,.031,.083),vec3(.026,.193,.192),.6*shine+.25*wave);
	float accent = smoothstep(.72,.93,t+.15*u*u);
	if (bird==0) {
		plum = mix(vec3(.035,.035,.063),vec3(.06,.22,.33),.16+.69*shine);
		plum += vec3(.21,.22,.2)*accent*smoothstep(.78,.97,seed);
	} else if (bird==1) {
		plum = mix(vec3(.146,.031,.18),vec3(.025,.298,.29),smoothstep(.08,.98,.46*shine+.51*seed+.24*x));
		float dot_r = length(vec2(x*1.36,(t+.11*u-.858)*6.2));
		plum += vec3(.67,.45,.25)*(1.-smoothstep(.13,.41,dot_r));
	} else if (bird==2) {
		plum = mix(vec3(.19,.049,.026),vec3(.48,.196,.059),.23+.46*seed+.28*shine);
		plum *= 1.-.72*peak((t+.18*u*u-.80)*16.);
	} else if (bird==3) {
		plum = mix(vec3(.02,.076,.162),vec3(.02,.24,.18),.24+.51*shine+.23*seed);
		if (seed>.91) {
			float eye = length(vec2(1.25*x,4.3*(t-.73)));
			plum += vec3(.28,.11,.015)*peak((eye-.64)*6.);
			plum = mix(plum,vec3(.009,.122,.29),1.-smoothstep(.28,.48,eye));
		}
	} else {
		float fleck = cos(17.*arc+seed*3.7+.23*notch);
		plum = mix(vec3(.11,.055,.038),vec3(.41,.269,.139),smoothstep(-.2,.82,fleck+.21*u));
	}
	float shade = (.26+.74*smoothstep(.09,.79,t))*(1.-.41*k*k);
	float light = .89+.30*sway+.22*bars+.19*notch+.17*x;
	vec3 c = plum*shade*light;
	c += (vec3(.22,.202,.195)*shine+vec3(.14,.082,.017)*ridge)*shade;
	c *= 1.-.5*gap;
	float edge = smoothstep(-.3,.005,dist);
	float fireline = .63*edge+.76*shaft+.42*gap;
	float energy = .18+.69*wave*wave*wave;
	float rim = peak((dist+.14)*13.)*(.46+.47*bars);
	float spark = peak((t-.18-.81*fract(.24*rhythm.x+.73*seed))*14.);
	c += vec3(.71,.32,.067)*spark*(.74*rim+.58*shaft)*(.19+.76*wave);
	float gleam = .24+.54*wave+.19*seed;
	c += hearth(.17+gleam*.65)*fireline*energy;
	c += vec3(.25,.054,.009)*(.25+.75*wave)*(.27+.79*k*k);
	c += vec3(.29,.074,.013)*peak(dist*4.)*(.22+.78*wave)*(.58+.42*notch);
	c *= region<.5 ? .90 : 1.15;
	if (touch>.002 || shrink>.003) {
		float lick = turbulence(vec2(v*12.+seed,rhythm.x*3.7+u*2.4));
		float hot = max(touch,smoothstep(.01,.53,shrink));
		float blaze = .05+.49*edge+.28*k+.37*lick+.37*shaft;
		c = mix(c,hearth(blaze)*(.79+.31*lick),hot);
		c += vec3(.74,.21,.03)*hot*fireline;
		c *= 1.-.92*smoothstep(.42,.91,shrink);
		c += vec3(.93,.22,.004)*shaft*shrink;
	}
	float soot = .65*shadow;
	float alpha = mask+(1.-mask)*soot;
	c = mix(vec3(.009,.003,.008),c,mask/max(.01,alpha));
	if (region>.5) {
		// Leave room for a narrow worn bevel, intermittently crossed by tips.
		vec2 q = abs(p-frame.xy*.5)-frame.xy*.5+frame.w;
		float metal = frame.w-length(max(q,0.))-min(.0,max(q.x,q.y));
		if (region>1.5) metal = frame.z-p.y+.52;
		float drape = smoothstep(1.45,3.,metal+.64*seed+1.7*accent);
		alpha *= drape;
	}
	if (d<84.) c = ember_tone(c+fringe(d)*smoothstep(6.,13.,d));
	COLOR = vec4(c,alpha*smoothstep(4.,13.,d));
}
