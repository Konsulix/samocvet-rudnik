shader_type canvas_item;
render_mode unshaded, blend_mix;

#include "res://shaders/astra/legend_lava_cast.gdshaderinc"

uniform sampler2D band : source_color, filter_linear;
uniform sampler2D steel : source_color, filter_linear;
uniform sampler2D window_tex : source_color, filter_linear;
uniform vec4 window_box = vec4(5.0,5.0,340.0,422.0);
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
		warm += (0.64*crest + 0.48*tail) * (0.18 + 0.85*power)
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

vec4 temper(vec2 p, vec4 die, float d, float hot, float soft, float polish) {
	float gap = max(0.0, max(-d,d-5.0));
	float halo = exp2(-gap*0.30) * (0.61*hot*hot + 0.31*soft) * (1.0-smoothstep(8.0,14.0,gap));
	vec4 shine = vec4(1.0,0.16+0.16*hot,0.019,min(halo,0.89));
	if (die.a < 0.001 && gap > 1.0) { return shine; }
	float v = clamp(d*0.2,0.0,1.0);
	vec3 cold = die.rgb * vec3(0.75,0.72,0.70);
	if (hot+soft+polish < 0.003) { return vec4(cold,die.a); }
	vec3 grit = texture(basalt,p*0.0087+v*vec2(0.037,-0.071)).rgb;
	float rough = grit.r-0.48;
	float edge = hood((v-0.18)*6.0) + hood((v-0.59)*12.0)*0.43;
	vec3 rgb = cold;
	rgb += hot * (vec3(1.0,0.25,0.026) * (0.57+0.56*grit.b) + vec3(0.46,0.27,0.06)*edge);
	float temp = hot*(0.62+0.27*rough+0.18*edge);
	rgb = mix(rgb, blackbody(temp)+die.rgb*0.41, smoothstep(0.19,1.05,hot));
	float bounce = 0.53 + 0.32*grit.r + 0.15*sin(p.x*0.105+p.y*0.16+1.6*phase);
	vec3 fluid = alloy(v+rough*0.08,bounce,0.54+0.32*hot);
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
	float head = run * smoothstep(0.0,1.63,bank);
	float liquid = smoothstep(-12.0,29.0,head-y) * smoothstep(0.0,0.66,bank)
		* (1.0-smoothstep(1.31,2.38,cooling()+y*0.002));
	float bias = 0.78+0.22*surge.z*side;
	float side_heat = liquid * smoothstep(-16.0,6.0,y) * bias;
	float lower = lower_bow(p.x);
	vec2 bent = p;
	float drop = hood((y-head)/29.0);
	float bulge = 0.0;
	if (side_heat > 0.001 && wall_x < 30.0) {
		float folds = sin(y*0.080+surge.z)+0.61*sin(y*0.135-phase*0.79);
		bulge = side_heat * (3.4+1.27*folds+4.4*drop) * smoothstep(1.0,49.0,y);
		bent.x -= side*bulge;
	}
	bent.y -= lower*smoothstep(frame.y-63.0,frame.y-9.0,p.y);
	float d = inside(min(bent,frame.xy-bent),frame.w);
	float sheen = 0.0;
	if (cooling()>0.0) {
		float polish = cooling()-1.53-abs(y)*0.0031-max(wall_x,0.0)*0.0032;
		sheen = hood(polish*5.0);
	}
	vec4 body = vec4(0.0);
	if (d > -14.0 && d < 19.0) {
		float soft = mix(side_heat, clamp(lower*0.17,0.0,1.0), smoothstep(frame.y-23.0,frame.y-8.0,p.y));
		float hit = max(travelled(bent,false),side_heat*(0.54+0.58*drop));
		float thickness = soft*(0.86 + 1.8*drop);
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
		body = over(vec4(0.043,0.027,0.023,recess),body);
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
	vec4 ribbon = temper(p,die,round_d,max(wave,k*0.67),k,hood(4.0*(recast(p.x)-0.25)));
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
	float x = mix(uv.x,1.0-uv.x,data.b);
	float wave = hood((x-data.g)*5.0);
	float spec = hood(d/1.49);
	float tail = exp2(-abs(d)*0.64);
	float lit = data.r * (0.54+0.48*wave+0.20*max(0.0,-p.y*0.043));
	return vec4(mix(vec3(1.0,0.23,0.03),vec3(1.0,0.91,0.56),wave*spec),
		lit * (spec+0.43*tail));
}

void fragment() {
	if (UV.x < 1.5) {
		COLOR = case_metal(point);
	} else {
		COLOR = button_light(vec2(UV.x-2.0,UV.y),COLOR);
	}
}
