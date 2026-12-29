shader_type canvas_item;
render_mode unshaded, blend_mix;

// One small region per thaw. The copy is made only when there is liquid,
// after opening the clear patch on the mineral and before its water.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 beads[8];  // centre, radius, fall velocity / terminal velocity
uniform vec4 route;     // channel centre, high and low ends, lateral phase
uniform vec3 film;      // time since condensation, moisture, time since impact
uniform float ledge;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

vec4 meniscus(vec2 p) {
	float dist = 100.0;
	vec3 uvw = vec3(0.0);
	for (int i = 0; i < 8; ++i) {
		vec4 b = beads[i];
		float r = b.z;
		vec2 z = p - b.xy;
		if (r < 0.13 || abs(z.x) > r*2.35 + 2.0) { continue; }
		float fall = b.w;
		float hit = smoothstep(ledge-r, ledge+1.0, b.y);
		float squash = 1.0 - 0.78*hit;
		float wake = max(0.0,-z.y/r);
		float width = (0.95 - 0.23*fall + 1.30*hit);
		vec2 q = vec2(z.x/width, z.y/((1.12+0.65*fall)*squash));
		q.x *= 1.0 + (0.16+1.12*fall) * smoothstep(0.0,1.9,wake);
		q.x += r * (0.06*sin(z.y*0.47+b.x) + 0.045*sin(z.y*0.85));
		float bead = length(q)-r;
		if (fall > 0.08 && wake > 0.28) {
			float line = min(5.1,5.8*fall);
			float w = 0.057 + 0.43*exp2(-1.36*wake);
			float dx = z.x + 0.52*sin(z.y*0.16);
			float trail = length(vec2(dx, r*max(wake-line,0.0))) - w*r;
			bead = min(bead,trail);
		}
		float k = min(2.6,0.69*r);
		float h = clamp(0.5+0.5*(dist-bead)/k,0.0,1.0);
		dist = mix(dist,bead,h)-k*h*(1.0-h);
		uvw = mix(uvw,vec3(q/r,r),h);
	}
	return vec4(uvw,dist);
}

// The wake lingers. Its two refracting banks narrow unevenly and pinch
// into separate droplets as the glass dries, from the top down.
vec4 streak(vec2 p, vec2 step_uv, vec2 uv) {
	float s = p.y-route.y;
	float head = route.z-p.y;
	float life = smoothstep(0.0,14.0,s)*smoothstep(0.0,10.0,head)*film.y;
	if (life < 0.005) { return vec4(0.0); }
	float x = p.x-route.x - 1.75*sin(s*0.052+route.w) - 0.64*sin(s*0.143);
	float glass = sin(s*0.96 + 0.83*sin(s*0.28) + route.w);
	float wobble = 0.48+0.52*sin(s*0.22+route.w+glass*0.17);
	float dry = smoothstep(0.45,1.93,film.x-0.006*s);
	dry = max(dry,smoothstep(48.0,146.0,head));
	dry = max(dry,smoothstep(0.02,0.62,film.z));
	float radius = max(0.016,(0.58+0.57*wobble + 0.29*glass)*life - 1.07*dry);
	float bank = abs(x)-radius;
	if (bank > 1.04) { return vec4(0.0); }
	vec3 refracted = textureLod(scene,uv+step_uv*vec2(-2.44*x,-0.98*glass),0.0).rgb;
	vec3 glint = vec3(0.75,0.86,0.94)*exp2(-5.4*abs(x+0.63*radius));
	float gleam = 0.29+0.31*wobble+0.31*smoothstep(0.73,1.0,glass);
	vec3 colour = refracted*0.78 + glint*gleam + vec3(0.028,0.046,0.058);
	return vec4(colour,life*smoothstep(0.01,0.39,radius)*(1.0-smoothstep(-0.15,0.54,bank)));
}

void fragment() {
	vec2 step_uv = SCREEN_PIXEL_SIZE / max(fwidth(sheet),vec2(0.05));
	vec4 sample_drop = meniscus(sheet);
	vec4 wake = streak(sheet,step_uv,SCREEN_UV);
	float d = sample_drop.w;
	if (d > 2.1) {
		if (wake.a < 0.005) { discard; }
		COLOR = wake;
	} else {
		vec2 q = sample_drop.xy;
		float r = max(0.01,sample_drop.z);
		float rim = 1.0-smoothstep(0.0,0.24,-d/r);
		float tail = 1.0-smoothstep(0.81,1.72,-q.y);
		q = clamp(q,vec2(-1.0),vec2(1.0));
		vec2 shift = -q*(0.71+0.59*rim)+vec2(0.10,-0.21);
		vec3 thru = textureLod(scene,SCREEN_UV+shift*r*step_uv,0.0).rgb;
		float shadow = 0.62*rim + 0.31*smoothstep(-0.45,0.91,-q.y);
		vec3 rgb = thru*mix(vec3(1.04,1.06,1.06),vec3(0.31,0.39,0.46),shadow);
		vec2 z = (q+vec2(0.36,0.49))*vec2(0.87,1.17);
		float highlight = exp2(-40.0*dot(z,z));
		float sky = exp2(-34.0*abs(length(q)-0.74))*smoothstep(-0.15,0.49,-q.y);
		float caustic = exp2(-8.1*abs(length(q-vec2(0.22,-0.13))-0.88))*smoothstep(0.12,0.94,q.y);
		float cold = 0.042+0.08*rim+0.033*q.y;
		rgb += vec3(0.94,0.98,1.0)*(1.45*highlight+0.55*sky+0.76*caustic);
		rgb += vec3(0.62,0.86,0.99)*cold;
		float solid = 1.0-smoothstep(-0.35,0.4,d);
		float shade = 0.41*(1.0-smoothstep(0.0,1.68,d))*smoothstep(-0.82,0.42,q.y+0.26);
		vec3 liquid = mix(vec3(0.018,0.03,0.04),rgb,solid);
		float a = max(solid,shade)*(0.43+0.57*tail);
		float opacity = wake.a + (1.0-wake.a)*a;
		COLOR = vec4(mix(wake.rgb,liquid,a/max(0.001,opacity)),opacity);
	}
}
