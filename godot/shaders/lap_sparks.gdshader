shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// A hot core in a fainter sleeve. Each quad ends at the physical
// particle. UV2 selects the streak, its steel reflection or a wet spot.
void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	if (UV2.x > 1.5) {
		float rim = 1.0-smoothstep(0.026,0.17,abs(r-0.77));
		ALBEDO = vec3(0.67,0.82,1.0) * (0.014 + 0.63*rim*max(0.0,p.x-p.y*0.56));
		ALPHA = COLOR.a*(1.0-smoothstep(0.89,1.0,r));
	} else if (UV2.x > 0.5) {
		ALBEDO = COLOR.rgb*2.1;
		ALPHA = COLOR.a*exp(-r*r*5.0);
	} else {
		float core = 1.0-smoothstep(0.056,0.46,abs(p.y)*(1.26-0.42*p.x));
		float head = 1.0-smoothstep(0.0,0.46,length(vec2(p.x-0.66,p.y)));
		ALBEDO = pow(COLOR.rgb,vec3(1.65))*(0.26+core*2.6) + vec3(1.55,1.1,0.84)*head;
		ALPHA = COLOR.a*smoothstep(-1.0,0.66,p.x)*(1.0-smoothstep(0.39,1.0,abs(p.y)));
	}
}
