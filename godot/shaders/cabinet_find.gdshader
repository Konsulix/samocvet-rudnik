shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

// Fifteen photographs of ONE player's specimen. The camera, not the
// specimen, moved round it. CabinetFinds uses this same angular spacing.
uniform sampler2D plates : source_color, filter_linear, repeat_disable;
uniform float angle_step = 0.028;
uniform float offset = 0.0;
uniform float presence = 0.0;
uniform vec3 glint : source_color = vec3(.38, .52, .6);
uniform bool shadow = false;
uniform bool back = false;
varying flat float frame;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	float x = dot(MODEL_MATRIX[0].xyz,eye);
	float z = dot(MODEL_MATRIX[2].xyz,eye);
	// Bearing relative to THIS plinth. No link to screen UV, yaw wrap,
	// time, or tilt. Parallax comes from the actual eye's translation.
	float a = atan(x, max(.001,z));
	frame = clamp(7.+(a-offset)/angle_step, 0., 14.);
	if (!shadow) {
		// The recorded angles already include foreshortening.
		VERTEX.x /= max(.94,cos(a));
	}
}

vec4 view_at(float i, vec2 st) {
	vec2 cell = vec2(mod(i,5.), floor(i/5.));
	return texture(plates, (cell+st)/vec2(5.,3.));
}

void fragment() {
	if (shadow) {
		vec2 p = (UV-.5)*2.;
		float d = dot(p,p);
		ALBEDO = vec3(.0015,.0006,.002);
		ALPHA = (1.-smoothstep(.07,1.,d))*(back ? .46 : .88)*presence;
	} else {
		float low = floor(frame);
		float w = fract(frame);
		vec4 a = view_at(low,UV);
		vec4 b = view_at(min(14.,low+1.),UV);
		vec4 c = mix(a,b,w);
		// The lamp goes out under the rock. Leave its face and cut
		// unchanged, including the highlights of the card's studio.
		float contact = smoothstep(.85,1.,UV.y);
		float top = 1.-smoothstep(.0,.68,UV.y);
		vec3 lit = c.rgb * (1.-.65*contact);
		lit *= vec3(.838,.828,.78)+vec3(.32,.273,.185)*top;
		lit += vec3(.058,.034,.011)*top*top;
		// A trace of reflected colour on the boards just behind it.
		vec2 q = UV-vec2(.5,.53);
		float halo = .048*(1.-smoothstep(.01,.25,dot(q,q)));
		ALBEDO = mix(glint,lit,min(1.,c.a*12.));
		ALPHA = (c.a+(1.-c.a)*halo)*presence;
	}
}
