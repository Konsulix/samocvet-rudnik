shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// The glazing itself is the portal. The sky is at infinity, the wooded
// ground at finite distance, so both panes of a corner agree while
// the eye travels. No transparent full-screen pass or second camera.
uniform sampler2D sky_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D horizon : filter_linear_mipmap, repeat_disable;
uniform sampler2D vapour : filter_linear_mipmap, repeat_enable;
uniform bool garden = false;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float crystal_hash(vec2 p) {
	vec3 d = fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	d += dot(d,d.yzx+19.19);
	return fract((d.x+d.y)*d.z);
}

// A few stray flakes, passing at two distances. Cell coordinates stay
// in the mountain frame when the phone turns.
float flurry(vec2 p, float t, float speed) {
	p.y -= t*speed;
	p.x += .093*t+.13*sin(.42*t+.38*p.y);
	vec2 cell = floor(p);
	float a = crystal_hash(cell);
	float b = crystal_hash(cell+5.73);
	vec2 d = fract(p) - (.15+.7*vec2(a,b));
	float q = dot(d,d);
	return (1.0-smoothstep(0.0,.0012,q)) * smoothstep(.5,.99,a) * (.54+.46*b);
}

// Keep parallax at the centre, easing into the outermost branches.
// Clamping would echo the same row of trees all the way to the sill.
float border(float x) {
	return .5+.5*atan(2.*x-1.);
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * (-VIEW);
	vec2 front = garden ? vec2(0.,1.) : vec2(.70710678,-.70710678);
	vec2 right = vec2(-front.y,front.x);
	vec2 f = vec2(dot(ray.xz,right), dot(ray.xz,front));
	float lon = atan(f.x, max(.0001,f.y));
	float lat = asin(clamp(ray.y,-1.0,1.0));
	vec2 st = vec2(.5+lon/1.82,.8-lat/1.365);
	if (!garden) st += vec2(-.036,-.197);
	vec3 sky = texture(sky_map,st).rgb;
	vec2 wind = texture(vapour, st*2.7 + vec2(.0024,-.0031)*TIME).rg;
	sky *= mix(vec3(.77,.803,.86),vec3(1.13,1.08,1.03),smoothstep(.38,.76,sky.r));
	sky *= .90+.22*wind.r;
	sky += smoothstep(.74,.97,wind.g)*vec3(.028,.039,.058);
	// The cold ivory disc is seen only on the glass-roofed side.
	if (garden) {
		vec2 m = vec2(.90*(lon-.083),lat-.476);
		float rr = dot(m,m);
		float maria = texture(vapour,m*4.1).b;
		sky += vec3(.34,.48,.68) * (.396/(1.+115.*rr)+.389/(1.+1100.*rr));
		sky = mix(sky,vec3(.94,.957,1.0)*(.779+.275*maria),1.-smoothstep(.00052,.00059,rr));
	}
	vec2 eye = vec2(dot(CAMERA_POSITION_WORLD.xz,right),dot(CAMERA_POSITION_WORLD.xz,front));
	float depth = garden ? 15.0 : 62.0;
	float dist = (depth-eye.y)/max(.001,f.y);
	vec2 p = vec2(eye.x+f.x*dist, CAMERA_POSITION_WORLD.y-1.6+ray.y*dist);
	vec2 angle = vec2(atan(p.x,depth),atan(p.y,length(vec2(p.x,depth))));
	vec2 at = garden ? vec2(.5,.562) + angle*vec2(.926,-2.36)
	                 : vec2(.431,.497) + angle*vec2(1.69,-2.656);
	vec4 land = texture(horizon,vec2(garden ? at.x : border(at.x),at.y));
	land.a *= smoothstep(.0,.008,at.y);
	land.rgb *= garden ? vec3(.79,.81,.88) : vec3(.91,.855,.94);
	if (!garden) {
		// Only the distant village has a warm glimmer.
		land.rgb += vec3(.56,.268,.065)*smoothstep(.209,.482,land.r-land.b*.46)*(.75+.25*wind.r);
	}
	vec3 night = mix(sky,land.rgb,land.a);
	float snow = flurry(p * (garden ? 1.24 : .345), TIME, .49)
	           + .42*flurry(p * (garden ? 2.71 : .715)+.56, TIME, .77);
	night += vec3(.46,.60,.83)*snow*smoothstep(-.4,.05,.22-lat);
	// Reflections sit on the glazing. A rim of frost hugs only the bottom
	// and the cold joints. The overhead panes stay clear of condensation.
	vec2 uv = vec2(dot(world.xz,right)+world.z*.43, world.y);
	vec3 glass = texture(vapour,uv*vec2(.83,.58)).rgb;
	float graze = 1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
	vec3 reflected = reflect(ray,mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 lamp = cabinet_dir(vec3(0.,3.451,0.)-world);
	float ghost = 1./(1.+233.*max(.0,1.-dot(reflected,lamp)));
	night += vec3(.054,.092,.146)*graze*graze*(.42+glass.r);
	night += vec3(1.,.592,.24)*ghost*(garden ? .034 : .111)*(.58+glass.b);
	float sill = world.y - (garden ? .674 : .615);
	if (!garden) {
		vec2 arch = vec2(dot(world.xz,right),max(.0,world.y-1.55));
		sill = min(sill,1.24-length(arch));
	}
	float frost = 1.-smoothstep(.006,.124,max(0.,sill+.079*(glass.g-.41)));
	night += vec3(.115,.161,.21)*frost*glass.r*(.75+glass.b);
	ALBEDO = cabinet_linear(night);
}
