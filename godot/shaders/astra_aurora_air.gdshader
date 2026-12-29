shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

// Vertical rays follow the creases and converge towards the upper sky.
// Short wavelengths track their own layers through each fold.
vec3 silk(vec2 p,float offset,float depth,float surge) {
	float t = clock.x*0.299;
	float x = p.x + (0.50-p.x)*0.56*(0.63-p.y) + offset;
	x += lean.x*0.022+depth*lean.y*0.029;
	float turn = x*7.9 + t+clock.w*4.0;
	float curl = 1.79*sin(x*3.1-t*0.73);
	float fold = turn+curl;
	float delta = sin(fold+0.96*sin(fold-0.8));
	float foot = 0.484-0.17*depth + 0.085*sin(turn*0.63+0.8) + 0.108*delta;
	float warp = x + 0.064*delta+0.016*sin(turn*2.3);
	float grain = linear_noise(warp*48.0-t*2.8);
	float beam = linear_noise(warp*231.0-t*5.3);
	float knots = linear_noise(x*7.7-t);
	foot += 0.014*sin(x*32.0-0.6*t+curl)-surge*0.066+(grain+0.45*beam-0.5)*0.014;
	float h = (foot-p.y)/(0.28-0.081*depth+0.17*knots);
	float u = max(0.0,h);
	float ray = smoothstep(-0.027,0.056,h) * exp2(-4.11*u);
	float lip = 0.27*exp2(-49.0*abs(h));
	float halo = 0.21*exp2(-10.0*abs(h));
	float power = (0.34+0.72*knots)*(0.33+0.74*grain+0.81*beam);
	power *= 0.44+0.82*pow(abs(cos(fold+0.4*sin(2.23*fold))),3.2);
	vec3 col = ion(0.029+0.28*depth+1.75*u+0.13*grain);
	vec3 base = mix(vec3(0.04,1.0,0.47),vec3(0.32,1.0,0.17),knots);
	return (ray*col + lip*base+halo*ion(0.45+depth*0.26))*power;
}

float meteor(vec2 p) {
	float t = mod(clock.x+5.33,8.4);
	vec2 head = vec2(0.89,0.14)+t*vec2(-0.91,0.52);
	vec2 dist = p-head;
	float across = dot(dist,vec2(0.496,0.868));
	float along = dot(dist,vec2(0.868,-0.496));
	return envelope(t,0.0,0.18,0.46,0.81)*(2.1*peak(length(dist)*70.0)
		+0.86*peak(262.0*across)*peak(4.6*along)*step(0.0,along));
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 at = window.xy+p*window.zw;
	float surge = arc(at);
	vec2 field = p;
	float water = smoothstep(0.809,0.812,p.y);
	float ripples = linear_noise(490.0*p.y-clock.x*1.9+1.6*sin(p.x*8.9+21.0*p.y));
	float flecks = hash21(floor(vec2(31.0*p.x+ripples*2.9+clock.x*0.52,641.0*p.y)));
	field.y = mix(p.y,0.81-3.59*(p.y-0.812)+(0.02+0.52*(p.y-0.812))*(ripples+flecks-1.0),water);
	float h = field.y;
	vec3 sky = mix(vec3(0.001,0.002,0.014),vec3(0.011,0.064,0.093),h*h);
	sky += vec3(0.23,0.156,0.174)*exp2(-23.0*abs(h-0.77));
	vec2 zenith = field+lean*0.01;
	float spots = 0.67*stars(zenith,24.0,51.0)+1.04*stars(zenith,38.0,19.0);
	sky += vec3(0.78,0.94,1.0)*(spots+meteor(zenith));
	vec3 glow = silk(field,0.32,1.0,surge)*0.49+silk(field,0.0,0.0,surge)*1.05;
	float clear = smoothstep(0.0,0.48,length((p-vec2(0.5,0.44))*vec2(1.0,0.61)));
	sky += glow * (0.3+0.71*clear)*breath()*(1.0+surge*1.45);
	float summit_x = p.x+0.007*lean.x;
	float detail = linear_noise(summit_x*53.0)+0.45*linear_noise(summit_x*163.0);
	float ridge = 0.789-(0.076+0.07*abs(p.x-0.5))*linear_noise(summit_x*7.0)-0.02*detail;
	float snow = (1.0-smoothstep(0.0,0.024+detail*0.012,h-ridge))*smoothstep(0.4,1.18,detail);
	vec3 stone = vec3(0.003,0.009,0.024)+vec3(0.041,0.098,0.11)*snow;
	stone *= 0.33+0.67*smoothstep(0.702,0.805,h);
	float shore = 0.805-0.051*linear_noise(4.8*summit_x+19.2)-0.009*detail;
	stone *= 1.0-0.81*smoothstep(shore,shore+0.002,h);
	sky = mix(sky,stone,smoothstep(ridge,ridge+0.002,h)*(1.0-water));
	sky = mix(sky,sky*(0.09+0.3*ripples+0.24*flecks)*exp2(-3.0*(p.y-0.815)),water);
	sky *= 0.24+0.76*smoothstep(0.048,0.21,p.y);
	ALBEDO = sky;
	ALPHA = smoothstep(0.0,0.68,clock.x);
}
