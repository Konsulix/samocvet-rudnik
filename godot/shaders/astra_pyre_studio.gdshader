shader_type canvas_item;
render_mode unshaded;
uniform vec4 heat;
uniform vec4 rhythm;

void fragment() {
	// The dark reaches the entire specimen, including the flowers, slab
	// and insects. Preserve the amber veins and the original alpha.
	vec3 c = COLOR.rgb;
	float hot = smoothstep(.032,.38,c.r-c.g)*smoothstep(.06,.46,c.r-c.b);
	float cool = dot(c,vec3(.28,.58,.14));
	float cover = smoothstep(.0,.94,heat.x);
	vec3 soot = cool*vec3(.23,.18,.19)+.079*c;
	c = mix(c,mix(soot,c,hot),cover*.95);
	c += vec3(.14,.039,.0)*heat.y*cool;
	COLOR.rgb = c;
}
