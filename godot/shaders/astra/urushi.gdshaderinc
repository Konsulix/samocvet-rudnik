// Card points, time since impact, number of breaks. The stone heats first.
uniform vec4 fracture = vec4(175.0,177.0,-1.0,0.0);
uniform sampler2D aurotex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D hammered : repeat_enable, filter_linear_mipmap;
uniform float pour = 3.92;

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
