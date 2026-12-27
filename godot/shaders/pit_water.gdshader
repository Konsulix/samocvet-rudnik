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

varying vec3 world;
varying vec3 rest;
varying vec3 local_view;
varying vec3 local_normal;
varying flat float bead;

void vertex() {
	rest = VERTEX;
	bead = float(INSTANCE_CUSTOM.x == .5);
	if (bead > .5) {
		rest = rest*.032 + vec3(INSTANCE_CUSTOM.y, .48, .0);
	} else {
		float h = smoothstep(.08, .634, rest.y);
		float roll = sin(27.*rest.y + rest.z*11. + 4.1*seconds);
		float surge = sin(15.*rest.y + 3.2*seconds - 1.4*roll);
		VERTEX += NORMAL * ((.0018 + .0034*h)*surge + .0019*roll
			+ .014*pressure*smoothstep(.04,.23,rest.y)*(1.-h));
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
	float size = .05+.096*seed.z*seed.z;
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
	n = cabinet_dir(n + (wash.gbr*.44 + mud*.17 + (grit-.5)*.046)*(1.-remote*.42)*(1.-bead*.85));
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
	body += lens*vec3(.37,.237,.119)*(.31+load);
	// Broken bands of the tall panes and timber across the moving skin.
	sheen += sky*(.25*glint(r.y-.34*r.x-.41,11.*blur) + .17*max(0.,r.y));
	sheen += gold*.47*glint(.27*r.z+r.y+.26,11.*blur)*(.47+.53*r.x);
	vec3 col = body*shade*(.69+.38*facing) + sheen*(.39+.61*shade);
	col += edge*(light + .23*sky + gold*.20) + light*.09*load;
	col += (gold*.58+sky*.27)*glint(facing-.105,16.)*shade;
	ALBEDO = cabinet_linear(cabinet_rolloff(col));
}
