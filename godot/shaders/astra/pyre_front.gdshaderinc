// One signed distance in card points for the window, metal and vanes.
// The three scales of the broken front are the ones in Astra's cinder.
uniform vec4 front = vec4(175.,220.,-200.,0.); // origin, radius, seed
uniform vec4 frame = vec4(350.,600.,405.,24.);
uniform vec4 rhythm = vec4(0.,-20.,.5,0.);
uniform vec4 heat;

float hash21(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float turbulence(vec2 p) {
	vec2 cell = floor(p);
	vec2 q = smoothstep(vec2(0.),vec2(1.),fract(p));
	float x = mix(hash21(cell),hash21(cell+vec2(1.,0.)),q.x);
	float y = mix(hash21(cell+vec2(0.,1.)),hash21(cell+vec2(1.)),q.x);
	return mix(x,y,q.y);
}

float peak(float d) {
	return exp(-d*d);
}

float edge_of_fire(vec2 p) {
	if (front.z< -100.) return 999.;
	float d = length(front.xy-p)-front.z;
	if (d>105. || d< -48.) return d;
	float smoke = turbulence(.033*p+front.w*9.);
	float rough = turbulence(.087*p+1.57*smoke);
	float ash = turbulence(.32*p+2.86*rough);
	return d+37.*(smoke-.5)+22.*(rough-.5)+9.*(ash-.5);
}

vec3 hearth(float x) {
	float h = clamp(x,0.,1.);
	vec3 c = mix(vec3(.26,.018,.009),vec3(.99,.31,.033),smoothstep(.0,.43,h));
	c = mix(c,vec3(1.,.72,.17),smoothstep(.36,.79,h));
	return mix(c,vec3(1.,.969,.78),smoothstep(.74,1.,h));
}

vec3 fringe(float d) {
	return vec3(1.49,1.13,.39)*peak(d*.26)
		+vec3(1.29,.244,.012)*peak((d-.32)*.081)
		+vec3(.65,.049,.003)*peak(d*.024);
}

vec4 scorch(vec2 p, float d, vec4 base) {
	if (d>79.) return base;
	if (d< -5.) return vec4(0.);
	vec2 wind = p*vec2(.121,.065)+vec2(0.,rhythm.x*3.49);
	float crackle = turbulence(wind+turbulence(.6*wind)*1.48);
	float grit = turbulence(p*.46+crackle);
	float scale = smoothstep(-1.,28.,d+6.*(grit-.5));
	vec3 burned = base.rgb*(.18+.82*scale);
	float coal = smoothstep(.57,.98,crackle+.25*(grit-.33));
	burned += fringe(d)*(.49+.85*crackle+.18*grit);
	burned += vec3(.87,.147,.008)*coal*peak((d-6.)*.051);
	burned += vec3(.10,.059,.025)*grit*peak(d*.08);
	return vec4(burned,base.a*smoothstep(-4.3,1.3,d));
}
