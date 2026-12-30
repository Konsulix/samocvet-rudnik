shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform vec3 lamp; // left, right, darkness

void fragment() {
	vec2 at = SCREEN_UV;
	vec2 p = (at-vec2(.5,.53))*vec2(.974,1.08);
	float l = dot(p,p);
	float black = lamp.z;
	vec3 cave = vec3(.0015,.0018,.0025);
	if (black<.993) {
		vec3 light = vec3(.009,.011,.014)*max(0.,1.-l*4.);
		float edge = smoothstep(.020,.294,l)*smoothstep(.067,.37,at.y);
		if (edge>.001) {
			vec2 uv = at*vec2(.844,.91)+vec2(.093,.042);
			vec3 n = texture(relief,uv).rgb*2.-1.;
			vec3 stone = texture(rock,uv).rgb;
			float fold = clamp(.218+.507*n.y+.54*n.x,0.,1.);
			float rim = mix(lamp.x,lamp.y,at.x)*edge;
			float height = smoothstep(.43,1.26,at.y);
			light += stone*rim*fold*(.38+2.25*height)*vec3(.089,.043,.023);
			light += rim*height*vec3(.013,.0057,.003);
		}
		cave += light*(1.-black);
	}
	ALBEDO = cave;
}
