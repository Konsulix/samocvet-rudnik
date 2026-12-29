shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/polar.gdshaderinc"

float linear_noise(float x) {
	float k = floor(x);
	return mix(hash21(vec2(k,5.4)),hash21(vec2(k+1.0,5.4)),smoothstep(0.0,1.0,fract(x)));
}

vec3 silk(vec2 p,float offset,float depth,float surge) {
	float t = clock.x*0.49;
	float x = p.x + (0.50-p.x)*0.45*(0.6-p.y) + offset;
	float turn = x*7.8 + t+clock.w*4.0;
	float curl = 1.7*sin(x*3.1-t*0.73);
	float fold = turn+curl;
	float delta = sin(fold+0.96*sin(fold-0.8));
	float foot = 0.56-0.17*depth + 0.085*sin(turn*0.63+0.8) + 0.093*delta;
	foot += 0.014*sin(x*32.0-0.6*t+curl)-surge*0.08;
	float warp = x + 0.072*delta+0.016*sin(turn*2.3);
	float grain = 0.44+0.80*linear_noise(warp*48.0-t*2.8)+0.50*linear_noise(warp*213.0-t*8.0);
	float power = (0.53+0.56*linear_noise(x*7.7-t))*grain;
	float h = (foot-p.y)/(0.46-0.15*depth);
	float u = max(0.0,h);
	float ray = smoothstep(-0.035,0.021,h) * exp2(-4.2*u);
	float lip = 0.44*exp2(-55.0*abs(h));
	float halo = 0.14*exp2(-10.0*abs(h));
	vec3 col = ion(0.09+0.23*depth+1.48*u);
	return (ray*col + lip*vec3(0.22,0.98,0.76)+halo*vec3(0.08,0.87,0.74))*power;
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 at = window.xy+p*window.zw;
	float surge = arc(at);
	vec2 field = p;
	float water = smoothstep(0.815,0.82,p.y);
	float ripples = linear_noise(490.0*p.y-clock.x*2.0+1.6*sin(p.x*8.9+21.0*p.y));
	float flecks = hash21(floor(vec2(31.0*p.x+ripples*2.9+clock.x*0.52,641.0*p.y)));
	field.y = mix(p.y,0.81-2.95*(p.y-0.815)+(0.02+0.52*(p.y-0.815))*(ripples+flecks-1.0),water);
	float h = field.y;
	vec3 sky = mix(vec3(0.001,0.002,0.011),vec3(0.018,0.105,0.16),h*h);
	sky += vec3(0.2,0.095,0.15)*exp2(-19.0*abs(h-0.79));
	float twinkle = 0.62+0.35*cos(clock.x*2.3+p.x*85.0);
	vec2 z = field*vec2(60.0,75.0);
	float star = hash21(floor(z));
	vec2 pin = fract(z)-0.25-0.5*fract(star*vec2(41.8,913.5));
	sky += vec3(0.7,0.9,1.0)*smoothstep(0.93,0.999,star)*peak(length(pin)*4.25)*twinkle*1.35;
	vec3 glow = silk(field,0.32,1.0,surge)*0.42+silk(field,0.0,0.0,surge)*0.95;
	float clear = smoothstep(0.0,0.42,length((p-vec2(0.5,0.44))*vec2(1.0,0.61)));
	sky += glow * (0.33+0.47*clear)*breath()*(1.0+surge*1.8);
	float ridge = 0.792-0.062*linear_noise(p.x*11.0)-0.018*linear_noise(p.x*46.0)-0.009*linear_noise(p.x*146.0);
	sky = mix(sky,vec3(0.004,0.014,0.026),smoothstep(ridge,ridge+0.002,h)*(1.0-water));
	sky = mix(sky,sky*(0.09+0.27*ripples+0.22*flecks)*exp2(-4.0*(p.y-0.815)),water);
	sky *= 0.31+0.69*smoothstep(0.04,0.20,p.y);
	ALBEDO = sky;
	ALPHA = smoothstep(0.0,0.68,clock.x);
}
