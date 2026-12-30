shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/legend_lava_cast.gdshaderinc"

uniform sampler2D band : source_color, filter_linear;
uniform sampler2D steel : source_color, filter_linear;
uniform sampler2D window_tex : source_color, filter_linear;
uniform vec4 window_box = vec4(5.0,5.0,340.0,422.0);
// The case never cools to bare metal while the find is hot. Blows and the
// breach still run over it as brighter fronts, a fresh casting starts dimmer.
uniform float glow = 0.0;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float inside(vec2 edge, float radius) {
	vec2 q = radius - edge;
	return radius - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
}

// Distance on the bends as well as the straights. Each end of the band
// launches two travelling fronts that can cross on the top and bottom rails.
vec2 paths(vec2 p) {
	float r = frame.w;
	vec2 q = r - min(p, frame.xy - p);
	float turn = r - 2.5;
	float quarter = turn * PI * 0.5;
	float half_run = frame.x + frame.y - 4.0*r + 2.0*quarter;
	float corner = 0.0;
	if (q.y > 0.0) { corner = q.x > 0.0 ? atan(q.y, q.x) * turn : quarter; }
	float straight = frame.x * 0.5 - r + quarter;
	float along = straight + min(0.0, q.x) - min(0.0, q.y) - corner;
	if (p.y > 0.5 * frame.y) { along = half_run - along; }
	float at = p.x < 0.5 * frame.x ? -along : along;
	float junction = straight + frame.z - r;
	vec2 routes = abs(at + vec2(junction, -junction));
	return min(routes, 2.0*half_run - routes);
}

float travelled(vec2 p, bool ribbon) {
	float warm = 0.0;
	vec2 route = ribbon ? vec2(0.0) : paths(p);
	for (int i=0; i<3; i++) {
		vec4 hit = blows[i];
		float t = phase - hit.y;
		if (hit.z <= 0.0 || t > 3.27) { continue; }
		float power = smoothstep(1.0, 12.0, hit.z);
		vec2 times = vec2(hit.x, frame.x-hit.x) / 284.0 + route / 496.0;
		float dist = ribbon ? abs(p.x-hit.x) / 284.0 : min(times.x, times.y);
		float u = t - dist;
		float crest = hood((u - 0.05) / (0.092 + power*0.096));
		float tail = smoothstep(-0.09,0.07,u) * (1.0-smoothstep(0.09,0.31+0.52*power,u));
		warm += (0.78*crest + 0.42*tail) * (0.23 + 0.82*power)
			* exp2(-dist * (1.68-1.42*power));
	}
	if (surge.x > 0.0) {
		float age = surge.x - arrive(p.x);
		if (!ribbon) {
			vec2 times = vec2(arrive(0.0), arrive(frame.x)) + route / 401.0;
			age = surge.x - min(times.x, times.y);
		}
		float front = hood((age-0.09) / 0.19);
		float after = smoothstep(-0.1,0.13,age) * (1.0-smoothstep(0.17,0.9,age));
		warm += 0.72 * front + 0.46 * after;
	}
	return min(warm, 1.16);
}

vec4 over(vec4 back, vec4 front) {
	float a = front.a + (1.0 - front.a)*back.a;
	return vec4(mix(back.rgb, front.rgb, front.a/max(a,0.00001)), a);
}

// Repeat Reveal's nine-patch mapping. When the bottom runs out of the
// mould we still see the chasing of the actual case on its rolled edge.
vec2 metal_uv(vec2 p) {
	vec2 extent = vec2(textureSize(steel,0)) / 3.0;
	vec2 inset = min(p,frame.xy-p);
	vec2 mid = clamp((p - 26.0)/(frame.xy-52.0), vec2(0.0), vec2(1.0));
	vec2 outside = mix(p,extent-frame.xy+p,step(frame.xy*0.5,p));
	return mix(outside,26.0+mid*(extent-52.0),step(vec2(26.0),inset))/max(extent,vec2(1.0));
}

// The standing heat of the case (from astra_legend_spill's temper): seams of
// fire wander along the band, the grain is fixed in the die, the heat moves.
// rgb: the glowing metal; a: its fire, for the cover and the halo.
vec4 ember(vec2 p, float v) {
	vec2 at = vec2(p.x+0.58*p.y, p.y-0.58*p.x);
	vec3 grain = texture(basalt,at*0.0065).rgb;
	vec3 ash = texture(basalt,p*0.0203+grain.rb*0.057).rgb;
	float cloud = texture(basalt,p*0.00197+vec2(0.031,-0.019)*phase).r;
	float breath = 0.5+0.5*sin(dot(p,vec2(0.034,0.039))+1.7*phase+2.8*grain.r);
	float fire = glow*(0.31+0.126*breath+0.22*(cloud-0.47));
	float edge = hood((v-0.16)/0.15);
	float ridge = hood((v-0.56)/0.12);
	float inner = hood((v-0.82)/0.103);
	float groove = hood((v-0.70)/0.136);
	float profile = 0.87+0.13*edge+0.135*ridge+0.057*inner-0.43*groove;
	vec3 scale = texture(basalt,at*0.013+v*vec2(0.094,-0.112)+0.035*ash.bg).rgb;
	float split = 1.0-smoothstep(0.010,0.053,abs(0.39*grain.r+0.46*scale.r+0.15*cloud-0.49));
	float thread = 1.0-smoothstep(0.016,0.166,abs(v-0.115-0.61*grain.r-0.12*(ash.r-0.5)));
	float vein = max(split*(0.62+0.41*ash.r),thread*(0.43+0.43*cloud));
	float speck = 0.19*(grain.r-0.47)+0.11*(ash.r-0.49)-0.11*(scale.b-0.49);
	float temp = (max(0.236,fire+speck)+0.37*vein*smoothstep(0.11,0.47,fire))*profile;
	vec3 rgb = blackbody(temp);
	rgb += vec3(1.0,0.78,0.57)*(0.19*edge+0.13*ridge+0.14*inner)*(0.26+grain.b+0.43*ash.r);
	return vec4(rgb,fire);
}

vec4 temper(vec2 p, vec4 die, float d, float hot, float soft, float polish) {
	float gap = max(0.0, max(-d,d-5.0));
	float halo = exp2(-gap*0.30) * (0.53*hot*hot + 0.044*soft) * (1.0-smoothstep(8.0,14.0,gap));
	float v = clamp(d*0.2,0.0,1.0);
	vec4 coal = vec4(0.0);
	if (glow > 0.003) {
		coal = ember(p,v);
		halo += (0.049+0.66*coal.a*coal.a)*glow*exp2(-gap*0.39)*(1.0-smoothstep(8.0,12.0,gap))*(1.0-soft);
	}
	vec4 shine = vec4(1.0,0.12+0.19*hot,0.019,min(halo,0.89));
	if (die.a < 0.001 && gap > 1.0) { return shine; }
	vec3 cold = die.rgb * vec3(0.75,0.72,0.70);
	cold = mix(cold,coal.rgb,glow*(0.66+0.29*smoothstep(0.12,0.6,coal.a))*(1.0-0.8*polish));
	if (hot+soft+polish < 0.003) { return vec4(cold,die.a); }
	vec3 grit = texture(basalt,p*0.0087+v*vec2(0.037,-0.071)).rgb;
	float rough = grit.r-0.45;
	float edge = hood((v-0.18)*6.0) + hood((v-0.59)*12.0)*0.43;
	vec3 rgb = cold;
	rgb += hot * (vec3(1.0,0.25,0.026) * (0.57+0.56*grit.b) + vec3(0.46,0.27,0.06)*edge);
	float temp = hot*(0.62+0.27*rough+0.18*edge);
	rgb = mix(rgb, blackbody(temp)+die.rgb*0.41, smoothstep(0.19,1.05,hot));
	// Soft gold only glows at a hot spot. Folds in the rolled edge catch
	// broad bands of the surroundings as it puddles and cools.
	float fold = sin(p.x*0.117+p.y*0.071-1.6*phase);
	float streak = 0.42 + 0.41*fold + 0.23*cos(p.y*0.037-p.x*0.071+phase);
	float bounce = clamp(streak+0.67*rough,0.05,1.0);
	float roll = v + (0.10*fold+0.19*rough)*sin(v*PI);
	vec3 fluid = alloy(roll,bounce,0.07+0.84*hot);
	fluid += vec3(1.0,0.66,0.24)*hood((streak-0.94)*5.1)*hood((v-0.21)*4.3);
	rgb = mix(rgb,fluid,soft);
	rgb += polish * (vec3(0.75,0.84,1.0)*(0.47+edge*0.75) + die.rgb*0.56);
	die.rgb = rgb;
	die.a = max(die.a,soft*(1.0-smoothstep(-0.45,0.5,max(-d,d-5.0))));
	return over(shine,die);
}

vec4 case_metal(vec2 p) {
	float y = p.y-frame.z;
	float wall_x = min(p.x,frame.x-p.x);
	float side = p.x < frame.x*0.5 ? -1.0 : 1.0;
	float bank = bank_time(side);
	float run = max(1.0,frame.y-frame.z);
	float head = run * smoothstep(0.0,1.58,bank);
	float liquid = smoothstep(-16.0,13.0,head-y) * smoothstep(0.0,0.49,bank)
		* (1.0-smoothstep(1.31,2.38,cooling()+y*0.002));
	float bias = 0.78+0.22*surge.z*side;
	float side_heat = liquid * smoothstep(-16.0,6.0,y) * bias * (1.0-smoothstep(17.0,32.0,wall_x));
	float lower = 0.0;
	if (p.y > frame.y-49.0) {
		lower = lower_bow(p.x)*smoothstep(frame.y-49.0,frame.y-9.0,p.y);
	}
	vec2 bent = p;
	float drop = hood((y-head)/23.0);
	float bulge = 0.0;
	if (side_heat > 0.001) {
		float folds = sin(y*0.080+surge.z)+0.61*sin(y*0.135-phase*0.79);
		bulge = side_heat * (3.4+1.27*folds+4.9*drop) * smoothstep(1.0,49.0,y);
		bent.x -= side*bulge;
	}
	bent.y -= lower;
	float d = inside(min(bent,frame.xy-bent),frame.w);
	float sheen = 0.0;
	if (cooling()>0.0) {
		float polish = cooling()-2.06-abs(y)*0.0022-max(wall_x,0.0)*0.0032;
		sheen = hood(polish*5.4);
	}
	vec4 body = vec4(0.0);
	if (d > -14.0 && d < 19.0) {
		float lower_mix = smoothstep(frame.y-26.0,frame.y-7.0,p.y);
		float soft = mix(side_heat, clamp(lower*0.134,0.0,1.0), lower_mix);
		float rolling = side_heat*(0.14+0.99*drop);
		float well = hood((wall_x-53.0-10.0*side*surge.z)*0.032);
		float molten = lower_mix*soft*(0.08+0.92*well)*(1.0-smoothstep(0.64,1.94,cooling()));
		float hit = max(travelled(bent,false),mix(rolling,molten,lower_mix));
		float thickness = soft*(0.24+2.42*mix(drop,well,lower_mix));
		float face = (d+thickness)*5.0/(5.0+thickness*2.0);
		vec4 metal = vec4(0.0);
		if (face>=0.0 && face<=5.2) {
			metal = texture(steel,metal_uv(bent));
			metal.a = 1.0-smoothstep(4.44,5.04,face);
		}
		body = temper(bent,metal,face,hit,soft,sheen);
	}
	// The dark groove behind the new lip covers the old, straight edge.
	if (bulge+lower > 0.0 && d>4.0) {
		float old = inside(min(p,frame.xy-p),frame.w);
		float recess = smoothstep(-0.01,0.34,d-4.0)*(1.0-smoothstep(5.0,8.0,old));
		float relief = 1.0-smoothstep(5.0,17.0,d);
		vec3 bronze = vec3(0.035,0.024,0.022) + vec3(0.27,0.105,0.027)*relief*relief;
		body = over(vec4(bronze,recess),body);
	}
	if (y < -18.0 || y > 45.5) { return body; }
	float bend = bow(p.x);
	float lip = y + 2.5 - bend;
	float round_d = inside(vec2(wall_x,lip),27.0);
	if (y>2.0 && lip<0.0) {
		// The actual studio continues 22 points behind the panel.
		vec3 background = texture(window_tex,clamp((p-window_box.xy)/window_box.zw,vec2(0.0),vec2(1.0))).rgb;
		body = vec4(background,1.0);
	}
	if (round_d < -14.0 || round_d > 17.0 || (wall_x<5.0 && y>19.0)) { return body; }
	vec4 die = vec4(0.0);
	if (lip >= 0.0 && lip < 48.0 && wall_x>=0.0) {
		die = texture(band,vec2(p.x/frame.x,lip/48.0));
		die.a *= smoothstep(0.0,5.0,wall_x)*(1.0-smoothstep(21.0,33.0,y));
	}
	float k = soften(p.x);
	float wave = travelled(p,true);
	vec4 ribbon = temper(p,die,round_d,max(wave,k*0.37),k,hood(4.0*(recast(p.x)-0.25)));
	ribbon.a *= smoothstep(0.0,7.0,wall_x)*(1.0-smoothstep(24.0,40.0,y));
	return over(body,ribbon);
}

// Shimmer only on the stamped edge. The native coin, text, press state and
// hit region stay with the button.
vec4 button_light(vec2 uv, vec4 data) {
	vec2 p = (uv-0.5)*vec2(162.0,60.0);
	vec2 q = vec2(72.0,20.1)-abs(p);
	float d = min(min(q.x,q.y),(q.x+q.y-7.9)*0.707);
	if (abs(d)>7.0) { discard; }
	float x = mix(uv.x,1.0-uv.x,step(0.5,data.b));
	float wave = hood((x-1.47*data.g+0.226+0.097*uv.y)*4.9);
	float spec = hood(d/1.49);
	float tail = exp2(-abs(d)*0.64);
	float rim = 0.34+0.27*cos(x*10.0+0.67+p.y*0.031);
	float lit = data.r * (0.12+0.87*wave+rim*max(0.0,-p.y*0.046));
	return vec4(mix(vec3(1.0,0.31,0.041),vec3(1.0,0.97,0.71),wave*spec),
		lit * (spec+0.43*tail));
}

// The hot air displaces only the studio seen behind it. The surface,
// lettering and spill are drawn separately, so the controls stay sharp.
vec4 hot_air(vec2 uv, vec4 data) {
	vec2 q = 2.0*uv-1.0;
	float r = dot(q,q);
	if (r>=1.0 || point.y<66.0 || point.y>frame.z-6.0 || min(point.x,frame.x-point.x)<8.0) { discard; }
	vec2 wind = vec2(0.027*sin(phase*1.94), phase*0.72);
	vec2 at = point*vec2(0.0083,0.011);
	vec2 drift = texture(basalt,at+wind).rb-vec2(0.45,0.33);
	vec2 flow = texture(basalt,at*0.76+drift*0.156+0.53*wind).rb-vec2(0.45,0.33);
	float s = 1.0-smoothstep(0.0,1.0,r);
	vec2 ray = (flow+0.37*drift) * vec2(4.29,3.8) * (data.r+0.36*data.g);
	vec2 to_studio = (point+ray*s-window_box.xy)/window_box.zw;
	vec4 image = texture(window_tex,clamp(to_studio,vec2(0.0),vec2(1.0)));
	image.a *= 0.77*s*smoothstep(0.0,0.54,data.r);
	return image;
}

void fragment() {
	if (COLOR.b < 0.19) {
		COLOR = case_metal(point);
	} else if (COLOR.b < 0.82) {
		COLOR = button_light(UV,COLOR);
	} else {
		COLOR = hot_air(UV,COLOR);
	}
}
