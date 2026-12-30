shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age;
uniform vec4 tint : source_color;
uniform bool willow;
varying vec3 glow;
varying float point;

// Integrate drag and gravity, with a little crosswind after ignition.
vec2 path(vec2 v, float t, float seed) {
	float drag = 1.19+.57*seed;
	float travel = (1.-exp(-drag*t))/drag;
	return v*travel+vec2(-9.+3.*seed,78.)*(t-travel)/drag;
}

void vertex() {
	vec2 v = INSTANCE_CUSTOM.xy;
	float h = fract(INSTANCE_CUSTOM.z);
	float kind = floor(INSTANCE_CUSTOM.z);
	float j = INSTANCE_CUSTOM.w;
	if (kind > 2.5) {
		if (j < 1.) {
			point = 2.;
			VERTEX *= 284.;
			glow = mix(tint.rgb,vec3(1.,.88,.62),.26)*step(0.,age);
		} else {
			float s = min(0.,age-.011*(j-1.));
			vec2 rocket = vec2(32.*s+2.*sin(s*7.),-160.*s+130.*s*s);
			VERTEX = rocket+VERTEX*(j < 2. ? 19. : 7.);
			point = 1.;
			glow = vec3(1.,.67,.24)*(j < 2. ? 2. : .84)*(1.-j/20.)*step(age,.011*(j-1.))*smoothstep(-.68,-.54,s);
		}
	} else {
		float duration = (willow ? 1.62 : 1.03)+.94*h;
		float spacing = (willow ? .035 : .019)*(.64+.46*h);
		float lag = j*spacing;
		float start = h*.034;
		float t = max(0.,age-start-lag);
		vec2 pos = path(v,t,h);
		vec2 past = path(v,max(0.,t-spacing),h);
		float power = (1.-smoothstep(.41*duration,duration,age))*step(start+lag,age);
		vec3 colour = mix(tint.rgb,vec3(1.,.94,.76),.42*h);
		float radius = 1.35;
		point = 0.;
		if (kind > 1.5) {
			// Silver points appear after the primary wave, then flicker out.
			power *= smoothstep(.29,.64,age)*pow(.5+.5*sin(age*(24.+h*13.)+h*173.),5.)*2.;
			colour = vec3(1.,.92,.71);
			radius = 1.03;
		} else if (kind > .5) {
			colour = mix(vec3(1.,.53,.14),vec3(.86,.95,1.),h);
			power *= 1.-smoothstep(.29,1.08,age);
		}
		float fraction = j/20.;
		float dust = .5+.5*sin(77.*h+age*18.+j*3.1);
		power *= pow(1.-fraction,2.)*mix(1.,dust,smoothstep(.22,.85,age));
		if (j < 1.) {
			point = 1.;
			VERTEX = pos + VERTEX*radius*9.;
			power *= 1.58;
		} else {
			vec2 delta = pos-past;
			vec2 axis = delta/max(.001,length(delta));
			VERTEX = .5*(pos+past) + axis*VERTEX.x*(length(delta)+1.)
				+ vec2(-axis.y,axis.x)*VERTEX.y*radius*(2.25-fraction);
			power *= .68;
		}
		glow = power*colour;
	}
}

void fragment() {
	vec2 u = 2.*UV-1.;
	float d = dot(u,u);
	float light = point > .5 ? (exp(-29.*d)+.13*exp(-4.2*d)) : (1.-smoothstep(.0,1.,abs(u.y)));
	if (point > 1.5) {
		float flash = exp(-12.*max(0.,age));
		light = .41*exp(-2.6*max(0.,age)-4.*d)+flash*(1.9*exp(-33.*d)+8.*exp(-590.*d));
	}
	COLOR = vec4(glow*light,1.);
}
