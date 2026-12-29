shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// Water drawn once, without a screen read. Refract the nearby wood,
// rim and dark spokes in grip coordinates, under two currents of silt.
uniform sampler2D sediment : filter_linear_mipmap, repeat_enable;
uniform vec3 reach;
uniform float pressure;
uniform float seconds;
uniform vec3 axle;
uniform float touched = -1.;
uniform float melt = 0.;
// The end of the wrist: how full, how closed its neck, how far drawn up,
// and where the refilling swell is on its way along the arm.
uniform vec4 lobe = vec4(1.,0.,0.,-1.);
// A place on the arm about to let a drop go, and how high it stands.
uniform vec4 mound;
uniform float thread = 0.;
uniform vec3 upward = vec3(0.,1.,0.);

varying vec3 world;
varying vec3 rest;
varying vec3 local_view;
varying vec3 local_normal;
varying flat float bead;
varying flat float murk;

void flex(inout vec3 p, inout vec3 n, vec2 joint, float angle) {
	float s = sin(angle), c = cos(angle);
	mat2 bend = mat2(vec2(c,s),vec2(-s,c));
	p.yz = joint + bend*(p.yz-joint);
	n.yz = bend*n.yz;
}

void part(inout vec3 p, inout vec3 n) {
	const vec3 neck = vec3(-.270,.487,-.156);
	float y = rest.y-neck.y;
	// The waist narrows onto its own axis till it is a thread.
	float waist = exp(-y*y*1650.)*lobe.y;
	vec3 axis = neck + y*vec3(.49,1.,.22);
	p.xz = mix(p.xz, axis.xz, .955*waist);
	// Without its lobe the arm ends in a small rounded stump.
	float end = smoothstep(-.008,.012,y);
	p = mix(p, mix(neck+vec3(0.,.004,0.)+.13*(p-axis), p, lobe.x), end);
	p += upward*lobe.z*smoothstep(-.085,.022,y);
	// Draw the narrowing tip into the rising bead until the thread snaps.
	vec3 stem = neck + vec3(.041,.146,.018)*clamp(y/.106,0.,1.);
	p = mix(p, stem + .105*(p-axis), thread*end);
	float swell = rest.y-lobe.w;
	p += n*.0165*exp(-swell*swell*520.)*step(0.,lobe.w);
	vec3 d = rest-mound.xyz;
	float f = exp(-dot(d,d)*430.);
	p += upward*mound.w*f*(.45+.55*f);
	n = cabinet_dir(n + d*mound.w*f*310.);
}

// UV.x follows a finger from knuckle to pad. UV.y names the finger.
// Uncurl from the last joints, with the thumb working in opposition.
void release_grip(inout vec3 p, inout vec3 n, vec2 finger) {
	float wave = touched*4.6-.61*p.x-.43*p.y;
	float ripple = sin(wave*7.6)*smoothstep(.0,.32,wave)*(1.-smoothstep(.41,1.67,wave));
	p += .013*ripple*n;
	n = cabinet_dir(n + .24*ripple*vec3(.39,.73,-.34));
	if (finger.y > .5) {
		float u = finger.x;
		float delay = .027*(5.-finger.y);
		float open = smoothstep(.074+delay,.436+delay,touched)*(1.-smoothstep(2.49+delay,2.83+delay,touched));
		if (finger.y > 4.5) {
			flex(p,n,vec2(-.011,-.055),.63*open*smoothstep(.43,.75,u));
			flex(p,n,vec2(.082,-.100),.66*open*smoothstep(.22,.57,u));
			p.x += .048*open*smoothstep(.22,.87,u);
		} else {
			flex(p,n,vec2(-.070,.049),-.94*open*smoothstep(.63,.91,u));
			flex(p,n,vec2(.015,.089),-1.11*open*smoothstep(.27,.53,u));
			flex(p,n,vec2(.111,.032),-.82*open*smoothstep(.075,.32,u));
			p.x += .033*(finger.y-2.5)*open*smoothstep(.2,1.,u);
		}
		// The fingertips pull back into their own knuckles as the
		// first beads come loose, before the palm contracts.
		float shrink = smoothstep(.02,.42,melt)*smoothstep(.13,.74,u);
		vec3 root = vec3(.0745*finger.y-.176,.108,.031);
		if (finger.y > 4.5) root = vec3(.117,.087,-.098);
		p = mix(p, root, shrink);
	}
	// A travelling constriction from the palm to the narrow end. The
	// surface stays closed while it recedes into the last of the drops.
	float along = clamp((rest.y-.09)*1.84,.0,1.);
	float pinch = smoothstep(.15+.49*along,.56+.42*along,melt);
	vec3 pool = mix(vec3(-.059,.194,-.127), vec3(-.265,.374,-.185),smoothstep(.18,.67,melt));
	pool = mix(pool,vec3(-.219,.570,-.138),smoothstep(.64,.99,melt));
	p = mix(p, pool, pinch);
}

void vertex() {
	rest = VERTEX;
	bead = float(INSTANCE_CUSTOM.x == .5);
	murk = INSTANCE_CUSTOM.z*bead;
	if (bead > .5) {
		// Pinch a little at the upper end. The larger beads keep
		// quivering after they have seemingly come to a halt.
		float wobble = sin(6.6*seconds + INSTANCE_CUSTOM.y*19.3);
		float taper = .118 + .102*wobble;
		VERTEX.xz *= 1.-VERTEX.y*taper;
		VERTEX.x += .048*wobble*VERTEX.y*VERTEX.y;
		NORMAL.y += taper * (1.-NORMAL.y*NORMAL.y);
		NORMAL = cabinet_dir(NORMAL);
		rest = rest*.068 + vec3(INSTANCE_CUSTOM.y, .48, .0);
	} else {
		part(VERTEX, NORMAL);
		if (touched >= 0.) release_grip(VERTEX, NORMAL, UV);
		float h = smoothstep(.08, .634, VERTEX.y);
		float roll = sin(27.*rest.y + rest.z*11. + 4.1*seconds);
		float surge = sin(15.*rest.y + 3.2*seconds - 1.4*roll);
		VERTEX += NORMAL * ((.0018 + .0034*h)*surge + .0019*roll
			+ .014*pressure*smoothstep(.04,.23,rest.y)*(1.-h))*(1.-melt);
		// Still wrapped around the pin below. The narrow end lags and
		// rolls back on itself. Tilt the normal with the moving curve.
		VERTEX += h * reach;
		VERTEX.xz += h * (1.-h) * vec2(.073*sin(2.4*seconds-7.*rest.y), .039*surge);
		float u = clamp((rest.y-.08)/.554,0.,1.);
		NORMAL.y -= dot(NORMAL,reach)*10.83*u*(1.-u);
		NORMAL = cabinet_dir(NORMAL);
	}
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	local_view = transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD-world);
	local_normal = NORMAL;
}

// The parts close enough to resolve through a cloudy palm. The rest
// becomes a wash of bottle green from the plaster behind the machine.
vec3 through_water(vec3 p, vec3 ray, float silt) {
	vec2 hub = (p.yz - axle.yz) + ray.yz * clamp((axle.x-p.x)/max(.18,ray.x),.0,.90);
	float r = length(hub);
	float rim = smoothstep(.025,.079,abs(r-.684));
	vec2 a = cabinet_dir(vec3(hub,0.)).xy;
	vec2 b = cabinet_dir(vec3(axle.yz,0.)).xy;
	float spoke = dot(a,b);
	float split = 2.*spoke*spoke - 1.;
	float open = smoothstep(.05,.46,abs(2.*split*split - 1.));
	vec3 wall = vec3(.19,.178,.105) * (.57+.61*silt);
	vec3 iron = vec3(.034,.043,.049) + .21*wall;
	vec3 back = mix(iron,wall,rim*mix(open,1.,smoothstep(.59,.7,r)));
	float d = clamp(-dot(p.yz,ray.yz)/max(.01,dot(ray.yz,ray.yz)),0.,.24);
	float wood = length(p.yz+d*ray.yz) + max(0.,abs(p.x+d*ray.x)-.146);
	return mix(back, vec3(.34,.181,.074)*(.42+.7*silt), (1.-smoothstep(.034,.065,wood))*smoothstep(.0,.04,d));
}

float glint(float miss, float focus) {
	float k = 1./(1.+focus*abs(miss));
	return k*k;
}

// Embedded flecks are carried by the slow current, below the skin.
// One large grain in a few cells traps a tiny crescent of air.
vec3 fines(vec2 p) {
	vec3 a = fract(floor(p).xyx * vec3(.1031,.103,.0973));
	a += dot(a,a.yzx+33.33);
	vec3 seed = fract((a.xxy+a.yzz)*a.zyx);
	vec2 d = fract(p) - (.19+.62*seed.xy);
	float size = .042+.094*seed.z*seed.z;
	float grain = 1.-smoothstep(size*.41,size,length(d));
	float air = smoothstep(.88,.96,seed.z);
	float drop = 1.-smoothstep(.042,.12,length(d+vec2(.036,-.054)));
	return vec3(grain,drop*air,seed.z);
}

void fragment() {
	vec3 v = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 n = mat3(INV_VIEW_MATRIX)*NORMAL;
	float remote = smoothstep(1.8,4.8,length(CAMERA_POSITION_WORLD-world));
	float t = seconds;
	vec3 eye = cabinet_dir(local_view);
	vec3 normal = cabinet_dir(local_normal);
	vec3 bent = refract(-eye, normal, .748);
	vec3 p = rest + bent * .038;
	vec2 plane = vec2(p.x+.49*p.z, p.y-.28*p.z);
	vec2 lift = vec2(.021*sin(t*1.04+p.y*8.), .067*t+.04*pressure);
	vec2 skin = vec2(rest.x+.61*rest.z, rest.y-.37*rest.z);
	vec3 wash = texture(sediment, skin*vec2(1.53,.61) + lift).rgb - .5;
	vec2 eddy = plane*vec2(3.43,1.66) + .177*wash.rg - lift*.46;
	vec3 mud = texture(sediment,eddy).rgb-.5;
	float load = clamp(.43 + 1.07*wash.r + .84*mud.b + .31*wash.g,0.,1.);
	vec3 grit = texture(sediment,plane*vec2(9.,6.) + .18*mud.bg + lift*.37).rgb;
	float grains = smoothstep(.67,.91,grit.r)*smoothstep(.31,.67,grit.g);
	// A little running relief. Keep the low frequencies at room scale.
	n = cabinet_dir(n + (wash.gbr*.44 + mud*.17 + (grit-.5)*.046)*(1.-remote*.42)*(1.-(bead-murk)*.85));
	vec3 r = reflect(-v,n);
	float facing = clamp(dot(n,v),0.,1.);
	float fresnel = 1.-facing;
	float edge = fresnel*fresnel;
	vec3 back = through_water(rest, bent+.15*mud, load);
	vec3 body = mix(back,vec3(.043,.061,.079),.29+.37*load);
	body += vec3(.119,.122,.093)*(load*load+.92*grains);
	body += vec3(.011,.026,.041)*(1.-load);
	if (remote < .8 && bead < .5) {
		vec2 current = plane + vec2(.019*sin(5.*p.y+t*.93), .019*t) + .023*wash.rg;
		vec3 fleck = fines(current*31.);
		body += (vec3(.39,.256,.127)*fleck.y - body*fleck.x*.81) * (1.-remote);
	}
	float shade = .22+.78*COLOR.r;
	vec3 lamp = vec3(-1.97,1.28,-3.26);
	// The lamp at the post, the bench lamp, the window and the coals.
	vec3 post = cabinet_dir(vec3(-3.676,1.99,-1.523) - world);
	vec3 task = cabinet_dir(lamp - world);
	vec3 hearth = cabinet_dir(vec3(3.57,.521,0.) - world);
	float flame = hearth_pulse(TIME);
	vec3 gold = vec3(1.,.693,.393);
	vec3 sky = night == MOON ? vec3(.56,.746,.948) : vec3(.334,.468,.526);
	if (night == STORM) sky *= .58;
	vec3 fire = vec3(.857,.38,.153)*flame;
	vec3 light = gold*(.081 + .36*max(0.,dot(n,post))) + sky*.18;
	float blur = 1.-remote*.62;
	float catch = 1.-dot(r,post);
	vec3 sheen = gold*(1.52*glint(catch,145.*blur) + .41*glint(catch,19.));
	sheen += gold*cabinet_out(lamp)*(1.27*glint(1.-dot(r,task),59.*blur));
	sheen += fire*.46*glint(1.-dot(r,hearth),19.*blur);
	// Light concentrated along the far wall of the water.
	float lens = glint(dot(bent,normal)+.78+.14*wash.b,12.);
	body += lens*vec3(.33,.209,.111)*(.31+load);
	// Broken bands of the tall panes and timber across the moving skin.
	if (bead > .5) {
		// Two water/air interfaces. Through the curved far side a
		// lamp above the drop has a second image below its centre.
		vec3 entry = refract(-v,n,.748);
		vec3 exit_ray = refract(entry,2.*dot(n,entry)*entry-n,1.336);
		float lightwell = glint(1.-dot(exit_ray,post),9.);
		// Just parted it is still the hand's own cloudy water. It clears.
		float clear = 1.-murk;
		body = mix(body,vec3(.058,.096,.097),.38*clear);
		body += clear*gold*(1.17*lightwell + .23*max(0.,exit_ray.y));
		body += clear*sky*.28*max(0.,exit_ray.z);
		sheen *= 1.-.16*clear;
	}
	if (bead < .5 || murk > 0.) {
		sheen += sky*(.25*glint(r.y-.34*r.x-.41,11.*blur) + .17*max(0.,r.y));
		sheen += gold*.47*glint(.27*r.z+r.y+.26,11.*blur)*(.47+.53*r.x);
	}
	vec3 col = body*shade*(.69+.38*facing) + sheen*(.39+.61*shade);
	col += edge*(light + .23*sky + gold*.20) + light*.09*load;
	col += (gold*.58+sky*.27)*glint(facing-.105,16.)*shade;
	ALBEDO = cabinet_linear(cabinet_rolloff(col));
}
