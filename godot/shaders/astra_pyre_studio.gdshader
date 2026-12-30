shader_type canvas_item;
render_mode unshaded;
uniform vec4 heat;
uniform vec4 rhythm;
uniform sampler3D coals : filter_linear, repeat_enable;

void fragment() {
	// The dark reaches the entire specimen, including the flowers, slab
	// and insects. Preserve the amber veins and the original alpha.
	vec3 c = COLOR.rgb;
	// The brightest crystal facets approach yellow after tonemapping.
	// Red minus green alone would turn those highlights to grey ash.
	float red = smoothstep(.025,.36,c.r-c.g)*smoothstep(.06,.43,c.r-c.b);
	float amber = smoothstep(.47,.91,c.r)*smoothstep(-.037,.084,c.r-c.g);
	amber *= smoothstep(.088,.31,c.r-c.b);
	float hot = max(red,amber);
	float cool = dot(c,vec3(.28,.58,.14));
	float cover = smoothstep(.0,.94,heat.x);
	vec3 soot = cool*vec3(.23,.18,.19)+.079*c;
	c = mix(c,mix(soot,c,hot),cover*.95);
	c += vec3(.14,.039,.0)*heat.y*cool;
	// Pinching may carry the live 3D scan beyond its own TextureRect.
	// With the brass gone, lose the exposed cut into patches of soot.
	vec2 gap = min(UV,vec2(1.)-UV)*vec2(340.,420.);
	float margin = min(gap.x,gap.y);
	if (heat.x>.24 && margin<37. && COLOR.a>.0) {
		vec3 soot_uv = vec3(UV*vec2(6.7,8.4),rhythm.x*.076);
		vec2 coal = texture(coals,soot_uv).rg;
		float ragged = 9.+25.*coal.r;
		float dissolve = smoothstep(.24,.94,heat.x);
		float mask = smoothstep(.0,ragged,margin);
		float speck = 4.*mask*(1.-mask)*smoothstep(.44,.82,coal.g);
		COLOR.a *= mix(1.,mask,dissolve);
		c = mix(c,c*(.27+.73*mask)+vec3(.39,.066,.007)*speck,dissolve);
	}
	COLOR.rgb = c;
}
