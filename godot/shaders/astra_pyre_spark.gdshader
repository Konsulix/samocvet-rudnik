shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float now;
varying vec4 spark;

void vertex() {
	float t = now-INSTANCE_CUSTOM.z;
	float k = t/max(.001,INSTANCE_CUSTOM.w);
	spark = vec4(.0);
	if (k>=1. || t<.0) {
		VERTEX.y += 2300.;
	} else {
		float seed = COLOR.r;
		float ash = step(.75,COLOR.a);
		float power = COLOR.b;
		float size = (.61+1.17*COLOR.g+.71*power+.43*ash)*(1.-.44*k);
		float resistance = exp(-t*1.6);
		float eddy = 7.3*t+seed*37.;
		vec2 v = INSTANCE_CUSTOM.xy;
		vec2 wind = vec2(9.*sin(2.6*t+seed*7.)+8.*sin(eddy),-15.*power+4.*cos(eddy));
		vec2 p = (v*.625+wind)*(1.-resistance);
		p.y += (84.*ash-32.)*t*t;
		float angle = (seed-.5)*.81+ash*(seed-.5)*t*28.+.14*sin(eddy);
		float a = cos(angle), b = sin(angle);
		vec2 cell = (UV-.5)*vec2(4.2,5.1)*size;
		cell.y *= 1.+.47*power*resistance;
		float skew = v.x*resistance/(41.+abs(v.y)*resistance);
		cell.x -= clamp(skew,-1.,1.)*cell.y*(1.-ash);
		VERTEX = p+mat2(vec2(a,b),vec2(-b,a))*cell;
		float fade = smoothstep(.0,.045,k)*(1.-smoothstep(.26,1.,k));
		float flicker = .66+.31*sin(eddy*1.9+seed);
		spark = vec4(ash,fade,.18+.63*power+.21*flicker-.19*k,seed);
	}
}

void fragment() {
	vec2 p = 2.*UV-1.;
	float d = dot(p,p);
	if (d>1. || spark.y<.001) discard;
	float hot = spark.z;
	float raw = exp(-d*20.);
	float haze = exp(-d*4.8);
	vec3 orange = vec3(1.,.092+.37*hot,.017);
	vec3 tip = mix(orange,vec3(1.,.867,.46),smoothstep(.41,.89,hot));
	vec3 coal = tip*raw*1.47+vec3(.58,.066,.002)*haze;
	float dim = .21*raw;
	if (spark.x>.5) {
		float chip = 1.-smoothstep(.09,.26,d+.071*sin(14.*p.x+4.*spark.w)+.03*cos(22.*p.y));
		coal = chip*(vec3(.131,.103,.119)+vec3(.74,.162,.024)*hot*raw);
		dim = chip*.93;
	}
	COLOR = vec4(coal,dim)*spark.y;
}
