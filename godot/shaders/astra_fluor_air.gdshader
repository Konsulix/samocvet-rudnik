shader_type canvas_item;

// Compose the two exposures at the stone's own window, below all type.
uniform sampler2D night : filter_linear;
uniform vec3 tint;
uniform vec4 exposure; // darkness, outer zones, residual core, touch

void fragment() {
	vec3 day = COLOR.rgb;
	if (dot(exposure,vec4(1))>0.0) {
		vec3 data = texture(night,UV).rgb;
		vec2 px = 1.0/vec2(textureSize(night,0));
		vec3 a = texture(night,UV+vec2(px.x,0)).rgb;
		vec3 b = texture(night,UV-vec2(px.x,0)).rgb;
		vec3 c = texture(night,UV+vec2(0,px.y)).rgb;
		vec3 d = texture(night,UV-vec2(0,px.y)).rgb;
		vec3 near = (a+b+c+d)*0.25;
		float face = smoothstep(0.06,0.18,data.b);
		float edge = length(vec2(a.b-b.b,c.b-d.b));
		float bevel = smoothstep(0.037,0.32,edge)*face;
		float contact = smoothstep(0.05,0.32,near.b-data.b);
		float value = dot(day,vec3(0.26,0.61,0.13));
		float detail = (value-0.42)*face;
		float emission = (data.r*(1.0+0.38*detail)+0.035*face+0.31*bevel)
			*(1.0-0.65*contact);
		float deep = data.g*(0.78+0.22*data.r);
		// Narrow zoning responds first. The core charges more slowly.
		float k = exposure.y*max(0.0,emission-deep)
			+ (exposure.y*exposure.y+exposure.z)*min(deep,emission)
			+ exposure.w*(0.24*emission+0.16*deep);
		vec3 hue = mix(tint*tint,tint,smoothstep(0.0,0.68,k));
		vec3 light = hue*k+vec3(0.46*max(k-0.67,0.0));
		COLOR.rgb = day*(1.0-exposure.x)+light*(1.0-day*(1.0-exposure.x)*0.73);
	}
}
