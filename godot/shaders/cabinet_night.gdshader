shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// The glazing itself is the portal. The sky is at infinity, the wooded
// ground at finite distance, so both panes of a corner agree while
// the eye travels. No transparent full-screen pass or second camera.
// NASA SVS CGI Moon Kit #4720, LRO WAC albedo and LOLA elevation.
// Both cylindrical maps are centred on the near side at longitude zero.
uniform sampler2D moon_albedo : filter_linear_mipmap, repeat_disable;
uniform sampler2D moon_height : filter_linear_mipmap, repeat_disable;
uniform sampler2D sky_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D horizon : filter_linear_mipmap, repeat_disable;
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform sampler2D runnels : filter_linear_mipmap, repeat_enable;
uniform bool garden = false;
uniform float owl_visit = 0.;
uniform float owl_age = -10.;
// Horizontal and front components of the sun in the moon's local frame.
uniform vec2 lunar_sun = vec2(0.,1.);
// Driven by a saved occasion, never the global sky clock.
uniform int celebration = 0; // 1 lanterns, 2 new mine, 3 boss
uniform sampler2D fireworks : filter_linear, repeat_disable;
uniform float elapsed = 0.;
varying vec3 world;


// Flight across the garden, in the same angular frame as the tops of the pines.
// Run the clock and the wing joints once per vertex, not per pixel of glass.
varying flat vec4 owl_path;
varying flat vec3 owl_wing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	owl_path = vec4(0.);
	owl_wing = vec3(0.);
	float visit = owl_visit;
	float seed = fract(visit*.618034);
	float age = owl_age;
	if (garden && night != STORM && abs(age) <= 3.6) {
		float side = mod(visit,2.) < 1. ? 1. : -1.;
		float u = age*(night == MOON ? .32 : .38);
		// A shallow bank, then a short burst of wingbeats between glides.
		float phase = age*17.4 + 1.2;
		float beats = 1.-smoothstep(.42,.88,abs(age+.13));
		float bank = .35*sin(2.6*age+seed*6.);
		float rise = .502-.19*seed-.075*u*u+.035*u;
		if (night == RAIN) rise -= .13;
		rise -= .0028*beats*sin(phase);
		owl_path = vec4(side*u,rise,side,.025-.005*seed);
		owl_wing = vec3(.12+.86*beats*sin(phase), .86*beats*sin(phase-.76),bank);
	}
}

// Project the two broad wings at a bank. The wrist follows the shoulder,
// and the last primaries spread at the rounded tip on the downstroke.
float owl_fan(vec2 q, float side) {
	float lean = owl_wing.z + side*owl_wing.x;
	vec2 elbow = vec2(.52*side-.14, side*sin(lean)*1.12+.17);
	vec2 outer = vec2(.60*side-.37,side*sin(owl_wing.z+side*owl_wing.y)*1.22-.22);
	float chord = mix(.13,.41,abs(sin(lean)));
	float inner = clamp(dot(q,elbow)/dot(elbow,elbow),0.,1.);
	float coverts = length(q-elbow*inner)-chord*(.89+.14*inner);
	vec2 wrist = q-elbow;
	float u = clamp(dot(wrist,outer)/dot(outer,outer),0.,1.);
	float radius = chord*(1.-.43*u)+.029*cos(31.*u)*u;
	return min(coverts,length(wrist-outer*u)-radius);
}

float owl_shape(vec2 q) {
	float body = length((q+vec2(.04,0.))*vec2(.43,1.))-.32;
	float head = length(q-vec2(.58,.095))-.305;
	float bill = length((q-vec2(.82,.035))*vec2(.6,1.))-.083;
	float tail = max(abs(q.x+.85)-.30,abs(q.y-.06)-.134+.18*(q.x+.85))-.045;
	float bird = min(min(body,head),min(bill,tail));
	return min(bird,min(owl_fan(q,1.),owl_fan(q,-1.)));
}

float crystal_hash(vec2 p) {
	vec3 d = fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	d += dot(d,d.yzx+19.19);
	return fract((d.x+d.y)*d.z);
}

// A bead gathers water, swells, and runs. Its tail narrows and breaks
// back into droplets. Local +Y is downhill, including along BOTH roofs.
vec3 runoff(vec2 uv, float t) {
	vec4 drops = texture(runnels,uv);
	float lane = crystal_hash(vec2(floor(uv.x*26.),.359));
	float travel = t*(.105+.295*lane)+1.2*lane;
	travel += .043*sin(3.9*travel+.3)+.053*sin(12.2*travel);
	float behind = fract(travel-uv.y+.025)-.025;
	float bulb = 1.-smoothstep(.0,.014,abs(behind));
	float tail = smoothstep(-.008,.0,behind)*(1.-smoothstep(.02,.45,behind));
	float width = max(.0,drops.b-.21+.191*bulb);
	float stream = width*(.083+1.07*tail+.54*bulb);
	vec2 slope = (drops.rg-vec2(.5))*.673;
	slope += vec2((drops.a-.5)*stream*2.7,width*bulb*(.5-smoothstep(-.005,.005,behind)));
	return vec3(slope,stream);
}

// Rain beyond the glass passes in front of the forest. The coordinates
// stay in the mountain frame, independently of the water on the panes.
float rain(vec2 p, float t) {
	p.x -= .131*p.y;
	p *= vec2(5.3,1.03);
	p.y += t*2.16;
	vec2 cell = floor(p);
	float a = crystal_hash(cell);
	float b = crystal_hash(cell+5.73);
	vec2 d = fract(p) - (.19+.62*vec2(a,b));
	float q = dot(d*d,vec2(1460.,38.));
	return (1.-smoothstep(.01,1.,q))*smoothstep(.36,.97,a)*(.39+.61*b);
}

float border(float x) {
	return .5+.5*atan(2.*x-1.);
}

// A slanting fall in three layers. Project beyond the window so a gust
// crosses the posts of the bay and the two slopes without starting over.
float flakes(vec2 p, float t, float speed, float curl) {
	p += vec2(speed*t,t)*1.62;
	p.x += .173*sin(.91*p.y+.733*t) + .36*curl;
	vec2 cell = floor(p);
	float a = crystal_hash(cell);
	float b = crystal_hash(cell+5.73);
	vec2 d = fract(p) - (.18+.64*vec2(a,b));
	vec2 wind = vec2(speed+.176*sin(2.2*t+cell.y),1.);
	float along = dot(d,wind);
	float across = dot(d,vec2(wind.y,-wind.x));
	float rad = .026+.057*b;
	float radius = dot(vec2(.22*along,across),vec2(along,across))/(rad*rad*dot(wind,wind));
	float shape = 1.-smoothstep(.0,1.81,radius);
	return shape*smoothstep(.22,.96,a)*(.45+.55*b);
}

// The two large foreground spruces bend as a whole; the upper boughs
// lag behind. Pin the snow line, the path and the distant mountains.
vec2 pine_uv(vec2 uv, float t) {
	float height = 1.-smoothstep(.02,.81,uv.y);
	float flank = smoothstep(.012,.19,abs(uv.x-.5));
	float tree = uv.x*26. + 1.4*sin(uv.x*43.);
	float lag = t-.38-.47*height-.6*uv.x;
	float gust = .57*cos(.61*lag)+.18*cos(1.37*lag);
	float bend = .27+.74*gust+.27*sin(1.52*lag+tree);
	float branch = sin(2.82*lag+tree+uv.y*57.)*(.54+.46*gust);
	float reach = night == MOON ? .0034 : (night == RAIN ? .010 : .021);
	vec2 deflection = vec2(bend+.16*branch, .23*branch);
	return uv + reach*height*(.26+.74*flank)*deflection;
}

// Two banks in angular coordinates, continuous across mullions and roof.
vec2 cloud_layers(vec2 a, float t) {
	vec2 high = a*vec2(.90,2.4) + vec2(.014,.0018)*wind_travel(.73*t);
	vec2 low = a*vec2(1.42,3.8) + vec2(.044,-.004)*wind_travel(t);
	vec3 silk = texture(vapour, high).rgb;
	vec3 wool = texture(vapour, low+.085*silk.gb).rgb;
	float wisps = smoothstep(.37,.79,.72*silk.g+.28*silk.b);
	float bank = smoothstep(.29,.76,.71*wool.r+.29*wool.b);
	return vec2(wisps,bank);
}

float meteor(vec2 a, float t) {
	const float period = 120.;
	float pass = floor(t/period);
	float seed = crystal_hash(vec2(pass,3.17));
	float age = mod(t,period)-23.-52.*fract(seed+.45);
	if (age < 0. || age > 1.08) return 0.;
	vec2 dir = vec2(seed < .5 ? -.84 : .84,-.543);
	vec2 head = vec2(.0,.47+.14*crystal_hash(vec2(pass,7.)))+dir*(age-.38)*.81;
	vec2 d = a-head;
	float tail = -dot(d,dir);
	float cross_track = abs(dot(d,vec2(-dir.y,dir.x)));
	float trail = (1.-smoothstep(.0002,.0023,cross_track))*(1.-smoothstep(.0,.28,tail))*step(.0,tail);
	float bead = 1./(1.+130000.*dot(d,d));
	return (trail*.83+bead)*smoothstep(.0,.17,age)*(1.-smoothstep(.54,1.08,age));
}

vec3 storm_sky(vec2 p, vec3 weather, float lat, float time, vec2 clouds, float trees) {
	float wind = .62*sin(.71*time)+.177*sin(2.01*time+.743);
	float drift = mix(time,wind_travel(time),.48);
	vec2 sweep = p+vec2(.237*wind,.0);
	float near = flakes(sweep*3.41,drift*2.83,.81,wind);
	float mid = flakes(sweep*5.73-.63,drift*4.3,1.05,wind);
	float far = flakes(sweep*10.15+1.04,drift*5.64,.71,wind);
	float snow = near + mid*.72 + far*.417;
	float low = 1.-smoothstep(.06,.68,lat);
	// The lamp at the desk and the two lamps in the garden catch only
	// the snow. The nearest trees show through gaps in the blowing snow.
	vec3 source = garden ? vec3(sign(world.x)*1.626,2.035,3.764) : vec3(2.814,1.161,-2.047);
	vec3 to_lamp = source-world;
	float amber = .84/(1.+.87*dot(to_lamp,to_lamp));
	vec3 hue = mix(vec3(.663,.811,.978),vec3(1.,.823,.542),amber);
	float gust = smoothstep(.203,.893,weather.r+.19*weather.g);
	vec3 air = vec3(.012,.024,.039)+vec3(.043,.061,.084)*gust*(.69+.38*low);
	float bank = dot(clouds,vec2(.34,.66));
	air += vec3(.057,.092,.146)*bank;
	air += vec3(.168,.241,.326)*sheet_light(time)*(.32+.68*bank);
	air *= 1.-trees*(.68-.34*gust);
	air += vec3(.079,.056,.031)*amber*gust;
	return air+hue*snow*(.74+.21*low+.23*gust);
}

// A few larger stars survive minification of the atlas on phone screens.
// Centre, brightness and timing are fixed to the sky even during a swipe.
vec3 twinkle(vec2 st) {
	vec2 grid = st*vec2(34.,25.5);
	vec2 cell = floor(grid);
	float seed = crystal_hash(cell);
	vec2 offset = vec2(crystal_hash(cell+7.13),crystal_hash(cell-5.67));
	vec2 d = fract(grid)-(.18+.64*offset);
	float r2 = dot(d,d);
	float phase = offset.x*42.;
	float pulse = sin(TIME*(.52+.44*seed)+phase)*sin(TIME*.37+offset.y*59.);
	float core = exp(-970.*r2);
	float halo = exp(-114.*r2);
	float power = (.49+.12*pulse)*smoothstep(.36,.9,seed);
	return mix(vec3(.64,.81,1.),vec3(1.,.91,.73),offset.y)
		*power*(core+.21*halo);
}

vec3 clear_sky(vec3 ray, vec2 st, vec2 a, vec2 clouds) {
	vec3 stars = texture(sky_map,st).rgb;
	stars *= mix(vec3(.912,.921,.997),vec3(1.18,1.122,1.07),smoothstep(.3,.84,stars.r));
	// Scintillation is tied to bright texels of the star atlas, never the camera.
	float phase = dot(st,vec2(457.,291.));
	float pulse = sin(phase+TIME*.83)*sin(phase*.43-TIME*.49);
	stars *= 1.+.07*pulse*smoothstep(.17,.43,stars.r);
	stars += twinkle(st);
	if (garden) stars += vec3(.69,.85,1.)*meteor(a,TIME);
	float distance2 = 1.;
	float moonlight = 1.;
	if (garden) {
		// The exact direction used to cast the moon shadows in illuminate.py.
		vec3 moon = cabinet_dir(MOON_RAY);
		vec3 m = ray-moon;
		float rr = dot(m,m);
		distance2 = rr;
		moonlight = .015+.985*(.5+.5*lunar_sun.y);
		stars += moonlight*vec3(.368,.541,.754)*(.356/(1.+87.*rr)+.46/(1.+1146.*rr));
		const float radius = .031;
		float dist = sqrt(rr)/radius;
		float aa = max(.004, .6*fwidth(dist));
		if (dist < 1.+aa) {
			vec3 east = normalize(cross(moon,vec3(0.,1.,0.)));
			vec3 north = cross(east,moon);
			float x = dot(m,east)/radius;
			float y = dot(m,north)/radius;
			float z = sqrt(max(.00001,1.-dist*dist));
			float lon = atan(x,z);
			float lat = asin(clamp(y,-1.,1.));
			vec2 uv = vec2(.5+lon/TAU,.5-lat/PI);
			float lod = clamp(log2(163.*aa/.6),.0,3.);
			float maria = textureLod(moon_albedo,uv,lod).g;
			// East-west slope faces the moving sun. Limit relief near the poles.
			vec2 step_u = vec2(2./1024.,0.);
			float slope = textureLod(moon_height,uv+step_u,lod+.4).r - textureLod(moon_height,uv-step_u,lod+.4).r;
			float sun = dot(vec2(x,z),lunar_sun);
			float grazing = dot(vec2(cos(lon),-sin(lon)),lunar_sun);
			float light = sun - clamp(1.65*slope,-.135,.135)*grazing;
			float lit = smoothstep(-.052,.09,light);
			float rock = clamp(.13+1.26*maria,.26,1.12);
			vec3 earthshine = vec3(.057,.092,.153)*(.67+rock*.40);
			vec3 day = vec3(1.,.98,.92)*rock*sqrt(clamp(1.7*light+.16,.0,1.45));
			stars = mix(stars,mix(earthshine,day,lit),1.-smoothstep(1.-aa,1.+aa,dist));
		}
	}
	float front = cloud_front(a.x-.061+.24*(a.y-.468),TIME);
	float veil = .22*clouds.x + (.10+.32*front)*clouds.y + .16*front;
	vec3 silver = vec3(.115,.188,.31)+moonlight*vec3(.29,.34,.41)/(1.+21.*distance2);
	return mix(stars,silver,veil);
}


// The valley celebrations are beyond the glass, in front of the blue hills.
// Coordinates are angular, so a pan or a tilt cannot drag them with the eye.
vec3 lanterns(vec2 a, float t, float seed) {
	vec3 light = vec3(0.);
	for (int i=0; i<14; i++) {
		float k = float(i);
		float h = crystal_hash(vec2(k+1.,seed+.51));
		float r = crystal_hash(vec2(seed+3.,k+2.));
		float age = t-.74*k-.47*r;
		float y = -.064+age*(.018+.009*h);
		if (age < 0. || y > .218 || abs(a.y-y) > .052) continue;
		float x = (r-.47)*.286-.0034*age+.007*sin(age*1.14+k);
		float size = (.0037+.0054*h)*(1.-.94*y);
		vec2 d = (a-vec2(x,y))/size;
		d.x += d.y*.14*sin(age*2.+k);
		float heat = .84+.09*sin(t*5.+k)+.07*sin(t*8.+r*31.);
		float fade = smoothstep(0.,1.4,age)*(1.-smoothstep(.135,.212,y));
		float shell = 1.-smoothstep(.57,.84,max(abs(d.x)*(1.-.19*d.y),abs(d.y)*.71)+.14*length(d));
		float wick = 1./(1.+6.*dot(d+vec2(0.,.32),d+vec2(0.,.32)));
		float halo = 1./(1.+.42*dot(d,d));
		light += fade*heat*(shell*vec3(.68,.092,.008)+wick*vec3(.85,.76,.29)+halo*vec3(.44,.114,.017));
	}
	return light;
}

vec3 festival(vec2 a, float t) {
	if (celebration == 1) return lanterns(a,t+.72,.37);
	vec2 uv = vec2(.5)+a*vec2(1./.640,-1./.480);
	return texture(fireworks,uv).rgb;
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * (-VIEW);
	vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
	vec2 front = garden ? vec2(0.,1.) : vec2(.70710678,-.70710678);
	vec2 right = vec2(-front.y,front.x);
	vec2 f = vec2(dot(ray.xz,right), dot(ray.xz,front));
	float lon = atan(f.x, max(.0001,f.y));
	float lat = asin(clamp(ray.y,-1.0,1.0));
	vec2 st = vec2(.5+lon/1.82,.8-lat/1.365);
	if (!garden) st += vec2(-.036,-.197);
	bool overhead = abs(normal.y) > .53;
	vec2 pane = overhead ? vec2(-world.x,world.z*1.04-.25*world.y)
		: vec2(dot(world.xz,vec2(normal.z,-normal.x)),-world.y);
	vec3 water = vec3(0.);
	vec3 gust = texture(vapour,st*vec2(2.21,3.8)+vec2(.011,-.0031)*TIME).rgb;
	vec2 eye = vec2(dot(CAMERA_POSITION_WORLD.xz,right),dot(CAMERA_POSITION_WORLD.xz,front));
	float depth = garden ? 15.0 : 62.0;
	if (night == STORM) depth = garden ? 6.37 : 4.18;
	float dist = (depth-eye.y)/max(.001,f.y);
	vec2 p = vec2(eye.x+f.x*dist, CAMERA_POSITION_WORLD.y-1.6+ray.y*dist);
	vec2 a = vec2(lon,lat);
	float pace = night == MOON ? 1. : (night == RAIN ? 1.6 : 2.45);
	vec2 clouds = cloud_layers(a,TIME*pace);
	vec3 outside;
	if (night == STORM) {
		vec3 gusts = texture(vapour,p*.22+TIME*vec2(.164,.084)).rgb;
		float trees = 0.;
		if (garden) {
			vec2 uv = vec2(.5,.562)+a*vec2(.926,-2.36);
			vec4 fir = texture(horizon,pine_uv(uv,TIME*pace));
			trees = fir.a*smoothstep(.0,.014,uv.y)*(1.-.86*fir.b);
		}
		outside = storm_sky(p,gusts,lat,TIME,clouds,trees);
	} else {
		vec3 sky;
		if (night == RAIN) {
			float speed = overhead ? (.66-.29*step(4.065,world.z)) : 1.;
			water = runoff(pane*vec2(.521,.604),TIME*speed);
			float cloud = dot(clouds,vec2(.42,.58));
			cloud = .78*cloud+.22*cloud_front(lon,TIME*pace);
			float bank = 1.-smoothstep(.0,.68,lat+.12*(gust.r-.55));
			sky = mix(vec3(.018,.050,.088),vec3(.156,.324,.426),cloud);
			sky += vec3(.037,.133,.154)*bank;
		} else {
			sky = clear_sky(ray,st,a,clouds);
		}
		vec2 angle = vec2(atan(p.x,depth),atan(p.y,length(vec2(p.x,depth))));
		angle += vec2(1.,-1.)*water.xy*.023;
		if (owl_path.w > 0.) {
			vec2 q = (angle-owl_path.xy)/owl_path.w;
			q.x *= owl_path.z*cos(owl_path.y);
			float aa = clamp(length(fwidth(q))*.52,.018,.19);
			if (dot(q,q) < 11.) {
				float mask = 1.-smoothstep(-aa,aa,owl_shape(q));
				sky = mix(sky,vec3(.016,.022,.042),mask*(night == RAIN ? .76 : .94));
			}
		}
		vec2 at = garden ? vec2(.5,.562) + angle*vec2(.926,-2.36)
		                 : vec2(.461,.511) + angle*vec2(1.62,-2.39);
		vec4 land = texture(horizon,garden ? pine_uv(at,TIME*pace) : vec2(border(at.x),at.y));
		land.a *= smoothstep(.0,.008,at.y);
		float lights = smoothstep(.081,.271,land.r-land.b*.384);
		if (night == RAIN) {
			float fog = 1.-smoothstep(.05,.23,-lat+.096*gust.g);
			land.rgb = vec3(.009,.028,.039)+land.g*vec3(.251,.527,.708);
			land.rgb = mix(land.rgb,sky,(garden ? .101 : .128)*fog);
		} else {
			land.rgb *= garden ? vec3(.926,.991,1.165) : vec3(1.11,1.02,1.17);
			land.rgb += vec3(.106,.147,.219)*smoothstep(.07,.38,land.b-land.r);
		}
		if (!garden) land.rgb += vec3(.779,.451,.207)*lights*(.82+.18*gust.r);
		outside = mix(sky,land.rgb,land.a);
		if (celebration != 0 && !garden && night == MOON) {
			vec3 lights_outside = festival(angle,elapsed);
			outside = outside*(1.-.72*min(1.,max(lights_outside.r,lights_outside.b)))+lights_outside;
		}
		if (night == RAIN) {
			float fall = rain(p*(garden ? .514 : .139),TIME);
			outside += vec3(.241,.37,.45)*fall;
		}
	}
	// The curved surface of a drop breaks a lamp's reflection. On the
	// clear panes the much fainter glint moves as a single piece.
	vec3 reflected = reflect(ray,normal);
	vec3 lamp = cabinet_dir(vec3(0.,3.451,0.)-world);
	float ghost = 1./(1.+179.*max(.0,1.-dot(reflected,lamp)));
	float graze = 1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
	float bead = dot(water.xy,vec2(.57,.857));
	float glint = max(.0,bead)*.63+water.z*.244;
	float shade = max(.0,-bead)*1.19;
	vec3 flash = vec3(.48,.748,.817);
	outside *= 1.-min(.68,shade);
	outside += flash*(glint+.184*dot(water.xy,water.xy));
	outside += vec3(.054,.092,.146)*graze*graze*(.42+gust.r);
	outside += vec3(1.,.592,.24)*ghost*(.096+glint*2.);
	float sill = world.y - (garden ? .674 : .615);
	if (!garden) {
		vec2 arch = vec2(dot(world.xz,right),max(.0,world.y-1.55));
		sill = min(sill,1.24-length(arch));
	}
	float rim = 1.-smoothstep(.006,.124,max(0.,sill+.079*(gust.g-.41)));
	if (night == STORM) {
		vec3 frost = texture(vapour,pane*vec2(1.9,1.24)).rgb;
		rim = 1.-smoothstep(.012,.246,max(0.,sill+.22*(frost.g-.403)));
		outside += vec3(.218,.269,.339)*rim*frost.r;
	} else {
		outside += vec3(.099,.128,.139)*rim*gust.r;
	}
	ALBEDO = cabinet_linear(outside);
}
