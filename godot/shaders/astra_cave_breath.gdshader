shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float age;
uniform float wind;
uniform float gain;

float fog(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 i = floor(p);
	vec4 d = dot(i,vec2(17.,139.))+vec4(0.,17.,139.,156.);
	vec4 h = fract(sin(d)*1374.672);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

// One warm, ragged exhalation. Two folds of vapour spread and rise in the
// draught after the nose has moved on. No continuously emitting nozzle.
void fragment() {
	vec2 q = UV-.5;
	float a = 0.;
	vec3 color = vec3(.18,.157,.128);
	if (dot(q,q)<.234 && age>0. && age<1.78) {
		vec2 p = q;
		p.x *= wind;
		float swirl = fog(4.3*p+vec2(age*.326,age*.18));
		p += vec2(.09,.145)*(swirl-.5);
		p.y -= .096*sin(3.12*p.x-age*1.83);
		float w = fog(p*6.1+vec2(-age*.472,age*.403));
		float curls = w*.52+.32*fog(12.*p+vec2(w+age,.71*age))+.16*fog(p*24.+w-age*.46);
		// Two lobes roll out of the nostrils, then meet and cool.
		float split = .173*(1.-smoothstep(.031,.88,age));
		vec2 l = (p+vec2(split,-.038))*vec2(1.05,1.18);
		vec2 r = (p-vec2(split,.097*swirl))*vec2(1.12,1.03);
		float radius = min(length(l),length(r)+.016);
		float billow = 1.-smoothstep(.028,.39,radius+.174*(curls-.51));
		a = smoothstep(.229,.881,curls)*billow*(1.-smoothstep(.119,.234,dot(q,q)));
		a *= smoothstep(0.,.307,age)*(1.-smoothstep(.396,1.54,age))*gain;
		color = mix(vec3(.178,.237,.269),vec3(.306,.18,.094),.5+.81*q.x);
	}
	ALBEDO = color;
	ALPHA = a;
}
