shader_type canvas_item;
render_mode unshaded;
// The mending's gold in its glass vial: a heavy liquid seen through a round
// tube. Leaf and dust hang in it and turn in slow eddies, the eddies wrap
// round the tube, and the light lies along its upper side as one soft streak.
uniform vec2 extent = vec2(320.0,34.0);        // the vial's picture, in card points
uniform vec4 tube = vec4(0.098,0.13,0.902,0.87); // the hollow of the glass in it
uniform float amount = 1.0;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*0.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(h21(i),h21(i+vec2(1.0,0.0)),f.x),mix(h21(i+vec2(0.0,1.0)),h21(i+vec2(1.0,1.0)),f.x),f.y);
}

float fbm(vec2 p) {
	return 0.54*vn(p)+0.29*vn(p*2.03+7.1)+0.17*vn(p*4.1+3.7);
}

void fragment() {
	vec2 a = tube.xy*extent, b = tube.zw*extent;
	vec2 p = UV*extent;
	float r = (b.y-a.y)*0.5;
	float u = (p.y-0.5*(a.y+b.y))/r;
	float round_k = sqrt(max(0.0,1.0-u*u));
	// the front of the gold: a full bulge, swaying a hair
	float full = step(0.999,amount);
	float front = mix(a.x,b.x,amount)+(1.0-full)*(round_k*r*0.62-r*0.3+sin(TIME*1.7+u*1.8)*0.45);
	float px = max(length(vec2(dFdx(p.x),dFdy(p.x))),0.2);
	float inside = smoothstep(-px,px,front-p.x)*step(a.x,p.x)*(1.0-smoothstep(1.0-px/r,1.0,abs(u)));

	vec2 q = vec2(p.x/r*0.62,asin(clamp(u,-0.995,0.995))*0.62);
	float t = TIME*0.085;
	vec2 bend = vec2(fbm(q*0.9+vec2(t,-t*0.6)),fbm(q*0.9+vec2(5.2-t*0.7,1.3+t)));
	vec2 turn = vec2(fbm(q+bend*1.9+vec2(1.7-t*0.8,9.2)),fbm(q+bend*1.9+vec2(8.3,2.8+t*0.9)));
	float flow = fbm(q*vec2(0.8,1.25)+turn*2.1);
	// a fold of leaf shows as a thin bright line where two currents meet
	float fold = 1.0-smoothstep(0.0,0.085,abs(flow-0.5));
	vec3 deep = vec3(0.60,0.315,0.05);
	vec3 gold = vec3(0.88,0.575,0.13);
	vec3 pale = vec3(1.0,0.83,0.43);
	vec3 c = mix(deep,gold,smoothstep(0.30,0.60,flow));
	c = mix(c,pale,smoothstep(0.55,0.78,flow)*0.62+fold*0.30);

	// a round body: light from above, the glass's dark edge, a warm bounce below
	float lit = 0.36+0.80*max(0.0,dot(vec2(u,round_k),vec2(-0.55,0.835)));
	c *= mix(0.30,1.0,smoothstep(0.0,0.8,round_k))*lit;
	c += vec3(0.30,0.13,0.02)*exp(-(u-0.72)*(u-0.72)*22.0)*0.55;

	// gold dust carried by the current, each grain catching the light in turn
	for (int i = 0; i<2; i++) {
		float k = float(i);
		vec2 g = p*(0.30+0.17*k)+bend*7.0+vec2(TIME*(0.22+0.13*k),k*31.0);
		vec2 cell = floor(g);
		float rnd = h21(cell+k*17.0);
		vec2 at = fract(g)-0.5-0.55*(vec2(h21(cell+3.1),h21(cell+8.7))-0.5);
		float wink = pow(0.5+0.5*sin(TIME*(0.9+1.6*rnd)+rnd*40.0),9.0);
		c += vec3(1.0,0.86,0.52)*step(0.52,rnd)*wink*(1.0-smoothstep(0.03,0.21,length(at)))*round_k*1.15;
	}

	// the window's light along the glass, uneven like the pour under it
	float streak = exp(-(u+0.50)*(u+0.50)*62.0);
	float along = 0.34+0.66*smoothstep(0.3,0.72,vn(vec2(p.x/r*0.42-TIME*0.10,2.0)));
	float ends = smoothstep(a.x,a.x+r*1.6,p.x)*(1.0-smoothstep(min(front,b.x)-r*1.9,min(front,b.x)-r*0.2,p.x));
	c += vec3(1.0,0.91,0.68)*streak*along*ends*0.50;
	// the bulge's own rim of light
	c += vec3(1.0,0.72,0.28)*(1.0-full)*exp(-(front-p.x)*(front-p.x)/(r*r*0.05))*round_k*0.42;
	COLOR = vec4(c,inside);
}
