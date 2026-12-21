shader_type canvas_item;
// Convex inspection mirror on the bench, with a rolled brass bezel.
uniform float flare = 0.0;

varying float opacity;
void vertex() { opacity = COLOR.a; }

void fragment() {
	vec2 p = UV*2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	vec4 feed = texture(TEXTURE, 0.5 + p*(0.39 + 0.12*r*r));
	float lamp = dot(p,vec2(-0.65,-0.76));
	vec3 glass = mix(vec3(0.048,0.07,0.109),vec3(0.28,0.17,0.10),0.38 + 0.32*p.y);
	glass = mix(glass,feed.rgb,feed.a);
	glass += (0.15 + 0.32*flare)*vec3(0.11,0.61,1.0)*(1.0-r*r);
	glass += vec3(0.24,0.3,0.38) * smoothstep(0.47,0.9,lamp);
	glass *= 1.0 - smoothstep(0.71,0.87,r)*0.76;
	float lip = 1.0 - smoothstep(0.0,0.035,abs(r-0.857));
	float band = 1.0 - smoothstep(0.0,0.047,abs(r-0.925));
	float k = 0.5 + 0.5*lamp;
	vec3 brass = vec3(0.105,0.062,0.04) + vec3(0.97,0.64,0.29) *
		(lip*(1.0-k) + band*(0.26+0.78*k));
	brass += vec3(0.38,0.37,0.28) * (band + lip) * smoothstep(0.72,0.91,abs(lamp));
	COLOR = vec4(mix(glass,brass,smoothstep(0.824,0.84,r)), (1.0-smoothstep(0.965,1.0,r))*opacity);
}
