shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

uniform sampler2D reverse : source_color, filter_linear_mipmap,repeat_disable;
varying vec2 sheet;
varying vec3 fired;
varying vec3 features;
varying float travel;

// Rotate each piece about the axis of its own impulse, then project its
// six-point clay walls and both decorated faces from a common eye point.
vec3 rotate_shard(vec3 p,vec3 axis,float c,float s) {
	return c*p+s*cross(axis,p)+(1.0-c)*axis*dot(axis,p);
}

void vertex() {
	vec2 p = VERTEX*frame.xy/vec2(350.0,586.0);
	sheet = p;
	vec2 hinge = UV*frame.xy;
	vec2 path = hinge-fracture.xy;
	float distance_to_center = length(path);
	vec2 direction = path/max(1.0,distance_to_center);
	float seed = hash21(floor(UV*138.0)+clock.w);
	float trigger = 0.045+distance_to_center/1180.0+seed*0.095;
	float flight = clamp((fracture.z-trigger)/1.04,0.0,1.0);
	float settle = clamp((fracture.z-1.17-seed*0.39-0.18*UV.y)/0.71,0.0,1.0);
	float u = smoothstep(0.0,1.0,flight)*(1.0-smoothstep(0.0,1.0,settle));
	float swing = (fracture.z-trigger-0.8)*u;
	float settle_shake = sin(17.2*settle)*peak((settle-0.84)*6.25);
	float depth = clamp((1.0-COLOR.a)/0.9,0.0,1.0);
	float top = smoothstep(0.01,0.21,UV.y);
	float panel = smoothstep(0.613,0.793,UV.y);
	float width = (0.53+0.47*top)*(0.71+0.49*seed);
	float sweep = (0.42+0.67*panel+0.44*top)*u;
	vec2 tangent = vec2(direction.y,-direction.x);
	vec3 axis = normalize(vec3(tangent+0.4*vec2(seed-0.5,sin(seed*8.9)),(seed-0.37)*0.63));
	float flip = (0.35+0.74*seed+1.83*step(0.58,seed))*sweep+0.096*settle_shake+swing*0.91;
	float c=cos(flip),s=sin(flip);
	vec2 delta = path*0.051+direction*(9.0+21.0*seed)+tangent*(19.0*(seed-0.5)+25.0*swing);
	delta.y += (15.0+37.0*panel)*u+15.0*swing-18.0*(1.0-u)-7.0;
	vec3 local = vec3(p-hinge,(0.5-depth)*5.6);
	vec3 moved = rotate_shard(local,axis,c,s);
	float parallax = (moved.z-local.z+u*46.0*(seed-0.33))/830.0;
	VERTEX = hinge+moved.xy/(1.0-parallax)+delta*u*width;
	float radial = (COLOR.b-0.5)*6.283185;
	vec3 side = vec3(cos(radial),sin(radial),0.0);
	vec3 normal = rotate_shard(COLOR.r > 0.48 ? side : vec3(0.0,0.0,1.0),axis,c,s);
	fired = normal;
	features = vec3(COLOR.r,COLOR.g*164.0,seed);
	travel = u;
}

// Sumi ink, a vermilion sun and distant ridgelines in washes of indigo.
vec3 scenery(vec2 p) {
	float t = clock.x;
	float k = clock.w;
	float fibre = hash21(floor(p*vec2(574.0,710.0)));
	float mist = ridge(p.x*2.7+p.y*16.0+0.059*t);
	vec3 sky = mix(vec3(0.011,0.024,0.029),vec3(0.39,0.237,0.104),smoothstep(0.09,0.61,p.y));
	sky *= 0.77+0.32*mist+0.15*fibre;
	vec2 center = vec2(0.697+0.14*(k-0.5),0.323+0.15*(1.0-smoothstep(0.0,2.1,t)));
	vec2 orb = (p-center)*vec2(1.0,1.24);
	float radius = length(orb);
	float pearl = 1.0-smoothstep(0.137,0.141,radius+0.003*fibre);
	vec3 pigment = mix(vec3(1.0,0.136,0.026),vec3(0.38,0.012,0.003),smoothstep(0.16,0.476,p.y));
	sky = mix(sky,pigment*(0.78+0.36*fibre),pearl);
	sky += vec3(0.56,0.24,0.02)*peak((radius-0.151)/0.005);
	float cloud = ridge(p.y*95.0+0.1*t)+0.22*ridge(p.x*7.0-0.16*t);
	sky = mix(sky,vec3(0.52,0.37,0.16),0.63*smoothstep(0.861,1.0,cloud)*envelope(p.y,0.25,0.36,0.57,0.8));
	for (int i=0; i<3; i++) {
		float layer = float(i);
		float u = p.x*5.2+k*2.9+layer*11.83+0.014*layer*sin(t*0.43);
		float y = 0.656+0.109*layer-0.31*ridge(u)+0.061*(ridge(7.0*u)-0.5)-0.014*wash(57.0*u);
		float density = smoothstep(y-0.003,y+0.006,p.y);
		vec3 rock = mix(vec3(0.064,0.075,0.068),vec3(0.002,0.01,0.015),0.49*layer);
		rock += vec3(0.072,0.045,0.031)*smoothstep(0.01,0.18,p.y-y)*mist;
		sky = mix(sky,rock*(0.68+0.4*fibre),density);
	}
	float water = smoothstep(0.802,0.809,p.y);
	float tide = wash(p.y*561.0+0.8*sin(9.0*p.x+t)+0.4*wash(p.x*11.0+0.32*t));
	float glint = hash21(floor(vec2(18.0*p.x+0.23*t,589.0*p.y+0.54*sin(12.0*p.x+0.6*t))));
	float wake = max(0.0,0.22+0.32*tide-abs(p.x-center.x)*1.85);
	sky = mix(sky,vec3(0.002,0.014,0.016)+vec3(0.57,0.164,0.017)*wake*tide*tide*glint,water);
	vec2 trail = vec2(28.0*p.x+0.63*sin(t+p.y*12.7),39.0*p.y+1.89*t);
	sky += vec3(0.83,0.49,0.097)*flakes(trail)*smoothstep(0.09,0.24,p.y);
	float polished = wax(p*window.zw+window.xy);
	sky += vec3(0.86,0.39,0.043)*polished*flakes(0.73*trail);
	return pow(max(sky,vec3(0.0)),vec3(0.476));
}

vec3 silk(vec2 p) {
	float k = length(fract(p*vec2(0.057,0.059))-0.5);
	float ridge_ = peak((k-0.43)*33.0)+0.4*peak((k-0.34)*32.0);
	vec3 base = vec3(0.027,0.069,0.073)+vec3(0.16,0.099,0.035)*ridge_;
	return base+vec3(0.43,0.31,0.096)*flakes(0.26*p);
}

void fragment() {
	vec2 uv = sheet/frame.xy;
	vec2 point = (sheet-window.xy)/window.zw;
	float panel = smoothstep(frame.z+2.7,frame.z+4.4,sheet.y);
	float metal = brass(sheet);
	float rim_light = 1.0-smoothstep(2.23,2.95,abs(metal-2.5));
	float age = fracture.z;
	float t = clock.x;
	float seam = features.y;
	vec3 colour;
	if (fired.z < 0.0) {
		colour = texture(reverse,uv).rgb*vec3(0.85,0.86,0.89);
	} else if (panel>0.5) {
		// The pieces which turned over during the first break are inlaid
		// stone side up. Retain the same surface on each later lift.
		float turned = max(step(1.5,fracture.w),smoothstep(1.38,1.77,age)*step(0.5,fracture.w));
		vec3 inlay = texture(reverse,uv).rgb*vec3(0.85,0.86,0.89);
		colour = mix(silk(sheet),inlay,step(0.58,features.z)*turned);
	} else {
		colour = scenery(point);
	}
	float grain = hash21(floor(sheet*1.76));
	if (rim_light > 0.0) {
		float gold = 0.25+0.149*sin(sheet.x*0.051+sheet.y*0.023+t*0.81)+0.134*grain;
		gold += 0.37*peak((metal-0.93)*1.3)+0.44*peak((metal-4.1)*1.3);
		colour = mix(colour,leaf(gold)*vec3(0.83,1.09,1.11),rim_light);
	}
	float fire = age-length(sheet-fracture.xy)/1304.0;
	float progress = (age-1.8)*1.11-length(sheet-fracture.xy)/573.0;
	float open = max(step(1.5,fracture.w),smoothstep(0.0,0.115,fire))*step(0.5,fracture.w);
	float keep = step(1.5,fracture.w)*(1.0-smoothstep(0.0,0.125,fire));
	float mend = max(keep,smoothstep(-0.02,0.063,progress));
	float beaten = texture(aurotex,sheet/151.0).r;
	float wide = (0.79+0.12*grain+0.32*beaten)*mix(1.0,0.94,panel);
	float edge = 1.0-smoothstep(wide+0.17,wide+0.67,seam);
	float fill = 1.0-smoothstep(wide-0.12,wide+0.18,seam);
	float light = 0.31+0.45*peak((seam-0.47)*1.36)+0.12*grain;
	light += 0.138*sin(sheet.x*0.051+sheet.y*0.029+t*1.65)+0.061*features.z;
	float glow = peak(progress*11.0);
	vec3 line = mix(vec3(0.43,0.16,0.027),vec3(1.0,0.88,0.41),smoothstep(0.18,1.0,light+0.23*beaten+glow));
	if (panel>0.5) line *= 0.76;
	colour = mix(colour,vec3(0.12,0.055,0.024),open*edge*(1.0-0.29*mend));
	colour = mix(colour,line,open*fill*mend);
	colour += vec3(0.91,0.48,0.073)*glow*peak(seam*0.085);
	float directional = dot(normalize(fired),vec3(-0.56,-0.39,0.73));
	colour *= mix(1.0,0.57+0.47*abs(directional),travel);
	float shine = abs(directional)-0.96+0.086*sin(sheet.x*0.035+sheet.y*0.023);
	colour += vec3(0.28,0.18,0.06)*peak(shine*12.7)*travel;
	float visible = 1.0;
	if (features.x>0.48) {
		colour = mix(vec3(0.11,0.03,0.011),vec3(0.91,0.67,0.35),0.5+0.42*directional);
		visible = smoothstep(0.01,0.14,fired.z);
	}
	COLOR = vec4(colour,visible);
}
