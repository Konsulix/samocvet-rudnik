shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

// The rays lean towards the zenith. Keep their noise in the moving fold's
// coordinates so the fine structure travels with the broad waves.
vec3 silk(vec2 p,float offset,float depth,float surge) {
	float t = clock.x*0.154;
	float x = p.x + (0.50-p.x)*0.43*(0.63-p.y) + offset;
	x += lean.x*0.022+depth*lean.y*0.029;
	float turn = x*7.9 + t+clock.w*4.0;
	float curl = 1.63*sin(x*3.1-t*0.73);
	float fold = turn+curl;
	float delta = sin(fold+0.87*sin(fold-0.8));
	float foot = 0.393-0.152*depth + 0.076*sin(turn*0.63+0.8) + 0.088*delta;
	float warp = x + 0.042*delta+0.011*sin(turn*2.3);
	float grain = linear_noise(warp*48.0-t*2.8);
	float beam = linear_noise(warp*203.0-t*5.3);
	float knots = linear_noise(x*7.7-t);
	foot += 0.013*sin(x*32.0-0.6*t+curl)-surge*0.019+(grain+0.45*beam-0.7)*0.019;
	float h = (foot-p.y)/(0.27-0.048*depth+0.16*knots);
	float u = max(0.0,h);
	float ray = smoothstep(-0.063,0.087,h)*exp2(-4.85*u);
	float haze = 0.125*exp2(-13.0*abs(h));
	float density = (0.62+0.45*grain+0.53*beam)*(0.47+0.56*knots);
	float folds = cos(fold+0.4*sin(2.23*fold));
	density *= 0.47+0.65*folds*folds;
	float drift = linear_noise(x*4.3+t*0.81+19.2);
	float power = 0.030 + 0.26*drift*drift + 0.56*crest(p.x);
	vec3 col = ion(1.13*u+0.065*grain+0.055*depth);
	return (ray*col*density+haze*ion(0.13+u))*power;
}

float stars(vec2 p,float freq,float radius) {
	vec2 z = p*vec2(1.0,1.21)*freq+clock.w*55.0;
	float seed = hash21(floor(z));
	vec2 pin = fract(z)-0.25-0.5*fract(seed*vec2(41.8,913.5));
	float falloff = dot(pin,pin)*radius;
	float beam = exp2(-falloff*10.0)+0.06*exp2(-falloff*1.4);
	float twinkle = 0.74+0.24*cos(clock.x*(seed*1.7+0.4)+seed*265.0);
	return beam*smoothstep(0.846,0.999,seed)*twinkle*(1.0-smoothstep(0.035,0.0625,dot(pin,pin)));
}

float meteor(vec2 p) {
	float cycle = (clock.x+14.0)/21.0;
	float k = hash21(vec2(floor(cycle),clock.w));
	float t = fract(cycle)*21.0-4.1*k;
	vec2 head = vec2(0.95-0.21*k,0.094+0.12*k)+t*vec2(-0.68,0.36);
	vec2 dist = p-head;
	float across = dot(dist,vec2(0.468,0.884));
	float along = dot(dist,vec2(0.884,-0.468));
	return envelope(t,0.0,0.16,0.46,0.81)*(1.36*peak(length(dist)*62.0)
		+0.62*exp2(-310000.0*across*across)*peak(4.1*along)*smoothstep(-0.005,0.0,along));
}

void fragment() {
	vec2 p = SCREEN_UV;
	float surge = arc(on_card(p));
	vec2 zenith = p+lean*0.01;
	float spots = 0.65*stars(zenith,47.0,26.0)+0.85*stars(zenith,20.0,66.0);
	vec3 sky = mix(vec3(0.003,0.004,0.020),vec3(0.005,0.016,0.032),p.y);
	sky += vec3(0.75,0.88,1.0)*(spots+meteor(zenith))*(1.0-smoothstep(0.71,0.96,p.y));
	vec3 glow = silk(p,0.32,1.0,surge)*0.23+silk(p,0.0,0.0,surge);
	sky += glow * activity.y*(1.0+surge*1.56);
	sky *= 0.36+0.64*smoothstep(0.035,0.18,p.y);

	// A single low shore, only its silhouette breaks the light in the mist.
	float x = p.x+0.007*lean.x;
	float ridge = 0.979 - 0.041*linear_noise(4.8*x+19.2) - 0.012*linear_noise(16.0*x) - 0.006*linear_noise(68.0*x);
	float mist = exp2(-18.0*abs(p.y-0.967))*(0.48+0.52*crest(x));
	sky += ion(0.22)*mist*0.082*activity.y;
	sky = mix(sky,vec3(0.002,0.004,0.011),smoothstep(ridge-0.002,ridge+0.002,p.y));
	ALBEDO = sky;
}
