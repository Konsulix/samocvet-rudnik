shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform vec3 lamp; // left, right, darkness
uniform vec3 pane; // window in points, width of the liquid thread
uniform vec4 bead; // centre, horizontal and vertical radii

// Draw into the back wall's depth, never across the specimen. A narrow
// ligament joins the hanging drop to the rim until surface tension gives.
vec3 water(vec3 cave, vec2 p) {
	vec2 delta = p-bead.xy;
	if (abs(delta.x)>7. || abs(delta.y)>bead.w+6.) return cave;
	vec2 q = delta/max(bead.zw,vec2(.1));
	q.x *= 1.-.134*clamp(q.y,-1.,1.);
	float r = length(q);
	float neck = pane.z*(.96+1.51*(1.-smoothstep(0.,1.4,p.y)));
	float film = 1.-smoothstep(neck-.3,neck+.29,abs(delta.x));
	film *= (1.-smoothstep(-1.,0.,delta.y))*smoothstep(.0,.22,pane.z);
	float drop = 1.-smoothstep(.79,1.07,r);
	float catchlight = 1.-smoothstep(.042,.46,length(q+vec2(.29,.26)));
	float edge = smoothstep(.49,.96,r)*(.56-.32*q.x);
	vec3 cool = vec3(.51,.68,.91);
	vec3 fire = vec3(1.,.541,.183);
	float foot = smoothstep(.24,.91,q.y);
	vec3 shine = cool*(.025+.58*edge)+fire*foot*.51;
	shine += vec3(1.,.97,.91)*1.44*catchlight;
	float strength = (1.-.71*lamp.z)*smoothstep(.0,.64,bead.z);
	float halo = 1.-smoothstep(.3,6.6,length(delta));
	cave += strength*(.026*cool*halo*halo+film*mix(cool,fire,.43)*.45);
	return mix(cave,shine,strength*drop);
}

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
	if (bead.z>.01) cave = water(cave,at*pane.xy);
	ALBEDO = cave;
}
