// Colour swatches and both atlases are data in display space. Mobile
// spatial shaders write linear values. One shared hearth rhythm drives
// the coal bed, the light on the masonry and its broken floor reflection.
// In the same order as Cabinet3D.Weather.NAMES, fixed for the whole visit.
const int RAIN = 0;
const int MOON = 1;
const int STORM = 2;
const vec3 MOON_RAY = vec3(-.061,.506,1.);
uniform int night = 0;
// The fire stirred by a finger, 0..1.7 (CabinetLife).
uniform float stir = 0.0;
// The two table lamps, put out by a finger: where, and how dark (0 lit,
// 1 out). Their light is baked in, so it is taken away around them.
uniform vec4 dark0 = vec4(0.);
uniform vec4 dark1 = vec4(0.);
uniform float dark0_r = 1.;
uniform float dark1_r = 1.;

vec3 cabinet_out(vec3 at) {
	vec3 k = vec3(1.);
	if (dark0.w > 0.) {
		float q = dot(at-dark0.xyz,at-dark0.xyz)/(dark0_r*dark0_r);
		k *= mix(vec3(1.),vec3(.17,.23,.33),dark0.w/(1.+q*q));
		k *= 1.-.62*dark0.w*(1.-smoothstep(.012,.05,q));   // the bulb and its shade
	}
	if (dark1.w > 0.) {
		float q = dot(at-dark1.xyz,at-dark1.xyz)/(dark1_r*dark1_r);
		k *= mix(vec3(1.),vec3(.17,.23,.33),dark1.w/(1.+q*q));
		k *= 1.-.62*dark1.w*(1.-smoothstep(.012,.05,q));   // the bulb and its shade
	}
	return k;
}

// Integral of the wind. Its derivative never reverses the cloud bank.
// The trees follow the same gusts a little later.
float wind_travel(float t) {
	return t + .93*sin(.61*t) + .13*sin(1.37*t);
}

// A broad front with trailing gaps. x is longitude relative to the moon.
// The shafts on the floor sample the same front at the moon's centre.
float cloud_front(float x, float t) {
	float u = x + .031*wind_travel(t);
	return smoothstep(-.55, .91, sin(8.7*u) + .46*sin(17.2*u+.6) + .28*sin(3.1*u));
}

float sheet_light(float t) {
	float cycle = floor(t/31.);
	float age = mod(t,31.) - (6.+17.*fract(.32+cycle*.618034));
	return smoothstep(-.22,.0,age)*(1.-smoothstep(.0,.88,age));
}

// Keep warm lamps and the hearth independent of the light at the windows.
vec3 window_light(vec3 light, float t) {
	float blue = smoothstep(.0,.34,light.b-light.r);
	float level = night == STORM ? .50*sheet_light(t) :
		(night == MOON ? -.19*cloud_front(0.,t) : .15*(.5-cloud_front(0.,t*1.6)));
	return light*(1.+level*blue);
}

vec3 cabinet_glass_light() {
	if (night == MOON) return vec3(.611,.768,1.)*(1.-.33*cloud_front(0.,TIME));
	if (night == STORM) return vec3(.071,.097,.14)*(1.+sheet_light(TIME));
	return vec3(.313,.816,.93);
}

float cabinet_spill(float mask) {
	return clamp((1.-mask)*(255./224.),0.,1.);
}

// The narrow silver pools and the long, low sweep from the high fire
// use the SAME visibility on the boards, rug, plinths and little props.
vec3 cabinet_bounce(float spill, float texture_value, float fire) {
	float tooth = clamp(.43+texture_value*1.04,.38,1.35);
	if (night == MOON) return vec3(.174,.281,.437)*spill*tooth*(1.-.56*cloud_front(0.,TIME));
	if (night == STORM) return vec3(.424,.146,.034)*spill*tooth*fire;
	return vec3(0.);
}

vec3 cabinet_linear(vec3 c) {
	vec3 v = clamp(c, vec3(0.0), vec3(1.0));
	return v * (v * (v * 0.305306 + 0.682171) + 0.012523);
}

float hearth_pulse(float t) {
	float p = 0.059 * sin(7.7*t + 1.6*sin(t*4.8)) + 0.036 * sin(18.5*t) + 0.028 * sin(t*31.7);
	if (night == STORM) p = 1.18*p+.057*sin(t*3.23+.6*sin(5.16*t));
	return 1.+p+stir*(.50+.075*sin(t*9.3+1.4*sin(t*4.1))+.045*sin(t*21.7));
}

// Lanterns share a mesh with their posts. All that hangs under a hook,
// within its radius, turns round it: sway is the axis and the angle.
uniform int hooks = 0;
uniform vec4 hang[5];
uniform vec4 sway[5];

vec3 cabinet_sway(vec3 p) {
	for (int i = 0; i < hooks; i++) {
		vec3 d = p-hang[i].xyz;
		if (sway[i].w == 0. || d.y > .0 || d.y < -10.*hang[i].w || dot(d.xz,d.xz) > hang[i].w*hang[i].w) continue;
		float c = cos(sway[i].w);
		vec3 k = sway[i].xyz;
		return hang[i].xyz+d*c+cross(k,d)*sin(sway[i].w)+k*dot(k,d)*(1.-c);
	}
	return p;
}

float wick_pulse(float t, float phase) {
	return 1.0 + 0.018 * sin(t*4.2 + phase) + 0.012 * sin(t*11.7 + 1.3*sin(phase + t*7.9));
}

vec3 cabinet_dir(vec3 v) {
	return v * inversesqrt(max(0.000001, dot(v,v)));
}

// A soft shoulder for candlelight. Keep colour in the timber near a wick.
vec3 cabinet_rolloff(vec3 c) {
	vec3 excess = max(c - 0.677, vec3(0.0));
	return min(c, vec3(0.677)) + excess / (1.0 + 3.09 * excess);
}
