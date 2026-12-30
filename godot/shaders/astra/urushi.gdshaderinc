// Card points, time since impact, number of breaks. The stone heats first.
uniform vec4 fracture = vec4(175.0,177.0,-1.0,0.0);
uniform sampler2D aurotex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D hammered : repeat_enable, filter_linear_mipmap;
uniform sampler2D worn : repeat_enable, filter_linear_mipmap;
uniform float pour = 3.92;

// Native gold, the same recipe as card_kin_gold: a worked metal that
// mirrors the dark studio, its warm key up left and a cold strip right.
// n: the bead's slope, q: texture place, x: way along for the slow gleam.
vec3 native(vec3 n,vec2 q,float x,vec3 body) {
	vec3 tn = texture(hammered,q).xyz*2.0-1.0;
	float gr = texture(worn,q).r;
	n = normalize(normalize(n)+vec3(tn.x,-tn.y,0.0)*0.5);
	vec3 r = reflect(vec3(0.0,0.0,-1.0),n);
	vec3 key = normalize(vec3(-0.55,-0.7,0.55));
	float dif = max(dot(n,key),0.0);
	float rough = clamp(gr*0.9,0.08,0.6);
	float spec = pow(max(dot(r,key),0.0),mix(60.0,6.0,rough))*(1.2-rough);
	float fill = pow(max(dot(r,normalize(vec3(0.8,-0.2,0.55))),0.0),8.0)*0.35;
	vec3 gold = body*texture(aurotex,q).r*1.15;
	vec3 c = gold*(0.42+0.72*dif+spec*1.3+fill)+vec3(1.0,0.95,0.8)*spec*0.35;
	float gx = fract(x-TIME*0.16)*320.0-24.0;
	return c+body*exp(-gx*gx/160.0)*0.5*(1.0-gr);
}

vec3 leaf(float value) {
	vec3 ochre = mix(vec3(0.27,0.107,0.031),vec3(0.92,0.63,0.19),smoothstep(0.0,0.62,value));
	return mix(ochre,vec3(1.0,0.967,0.72),smoothstep(0.59,1.08,value));
}

float molten(float age) {
	return smoothstep(-0.066,0.025,age)*(1.0-smoothstep(0.045,0.73,age));
}

vec3 anneal(vec3 gold, float age) {
	float heat = molten(age);
	vec3 liquid = mix(vec3(1.0,0.39,0.045),vec3(1.0,0.98,0.74),heat*heat);
	return mix(gold,liquid,heat);
}
