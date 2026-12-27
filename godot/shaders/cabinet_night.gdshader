shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// The glazing itself is the portal. The sky is at infinity, the wooded
// ground at finite distance, so both panes of a corner agree while
// the eye travels. No transparent full-screen pass or second camera.
uniform sampler2D sky_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D horizon : filter_linear_mipmap, repeat_disable;
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform sampler2D runnels : filter_linear_mipmap, repeat_enable;
uniform bool garden = false;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

vec3 storm_sky(vec2 p, vec3 weather, float lat, float time) {
	float wind = .62*sin(.71*time)+.177*sin(2.01*time+.743);
	float drift = time+.192*sin(1.19*time);
	vec2 sweep = p+vec2(.237*wind,.0);
	float near = flakes(sweep*3.41,drift*2.83,.81,wind);
	float mid = flakes(sweep*5.73-.63,drift*4.3,1.05,wind);
	float far = flakes(sweep*10.15+1.04,drift*5.64,.71,wind);
	float snow = near + mid*.72 + far*.417;
	float low = 1.-smoothstep(.06,.68,lat);
	// The lamp at the desk and the two lamps in the garden catch only
	// the snow. No stars, forest or distant glow survive this whiteout.
	vec3 source = garden ? vec3(sign(world.x)*1.626,2.035,3.764) : vec3(2.814,1.161,-2.047);
	vec3 to_lamp = source-world;
	float amber = .84/(1.+.87*dot(to_lamp,to_lamp));
	vec3 hue = mix(vec3(.663,.811,.978),vec3(1.,.823,.542),amber);
	float gust = smoothstep(.203,.893,weather.r+.19*weather.g);
	vec3 air = vec3(.012,.024,.039)+vec3(.043,.061,.084)*gust*(.69+.38*low);
	air += vec3(.079,.056,.031)*amber*gust;
	return air+hue*snow*(.74+.21*low+.23*gust);
}

vec3 clear_sky(vec3 ray, vec2 st, vec3 wind) {
	vec3 stars = texture(sky_map,st).rgb;
	stars *= mix(vec3(.912,.921,.997),vec3(1.18,1.122,1.07),smoothstep(.3,.84,stars.r));
	stars *= .96+.135*wind.r;
	if (garden) {
		// The exact direction used to cast the moon shadows in illuminate.py.
		vec3 moon = cabinet_dir(MOON_RAY);
		vec3 m = ray-moon;
		float rr = dot(m,m);
		float maria = texture(vapour,m.xy*4.7).b;
		stars += vec3(.368,.541,.754)*(.356/(1.+87.*rr)+.516/(1.+1146.*rr));
		float edge = 1.-smoothstep(.00068,.000758,rr);
		stars = mix(stars,vec3(.947,.969,1.)*(.786+.318*maria),edge);
	}
	return stars;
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
	vec3 outside;
	if (night == STORM) {
		vec3 gusts = texture(vapour,p*.22+TIME*vec2(.164,.084)).rgb;
		outside = storm_sky(p,gusts,lat,TIME);
	} else {
		vec3 sky;
		if (night == RAIN) {
			float speed = overhead ? (.66-.29*step(4.065,world.z)) : 1.;
			water = runoff(pane*vec2(.521,.604),TIME*speed);
			vec3 mist = texture(vapour,st*vec2(.77,1.67)+vec2(.0046,.0023)*TIME).rgb;
			float cloud = smoothstep(.124,.857,.62*mist.r+.36*gust.g+.11*(gust.r-.51));
			float bank = 1.-smoothstep(.0,.68,lat+.12*(gust.r-.55));
			sky = mix(vec3(.018,.050,.088),vec3(.105,.251,.342),cloud);
			sky += vec3(.037,.133,.154)*bank;
		} else {
			sky = clear_sky(ray,st,gust);
		}
		vec2 angle = vec2(atan(p.x,depth),atan(p.y,length(vec2(p.x,depth))));
		angle += vec2(1.,-1.)*water.xy*.023;
		vec2 at = garden ? vec2(.5,.562) + angle*vec2(.926,-2.36)
		                 : vec2(.461,.511) + angle*vec2(1.62,-2.39);
		vec4 land = texture(horizon,vec2(garden ? at.x : border(at.x),at.y));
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
