shader_type canvas_item;
render_mode unshaded;

// The paw is photographed in sixteen distinct poses from the same
// Blender rig as the shadow. Hinge at the middle, longest claw.
uniform sampler2D strike : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 pose; // contact, span, mirror
uniform vec4 turn; // rotation, pose on the sheet, opacity
uniform vec2 fire;
varying vec2 point;

void vertex() { point = VERTEX; }

vec4 sample_paw(vec2 at, float frame) {
	vec2 cell = vec2(mod(frame,4.),floor(frame*.25));
	vec2 gutter = vec2(1.7/368.,1.7/522.);
	return texture(strike,(cell+clamp(at,gutter,1.-gutter))*.25);
}

vec2 local_uv(vec2 p) {
	p.x *= pose.w;
	vec2 q = vec2(dot(p,turn.xy),dot(p,vec2(-turn.y,turn.x)));
	return q*vec2(1.,368./522.)/max(1.,pose.z)+vec2(.44,.902);
}

float blocked(vec2 uv) {
	return smoothstep(.001,.043,min(uv.x,1.-uv.x))*smoothstep(.028,.497,uv.y)
		*(1.-smoothstep(.968,.996,uv.y));
}

vec4 draw_paw(vec2 p) {
	vec2 q = local_uv(p);
	if (min(q.x,q.y)<-.166 || max(q.x,q.y)>1.166 || turn.w<.001) return vec4(0.);
	float frame = floor(turn.z);
	float to = min(15.,frame+1.);
	float k = smoothstep(.09,.92,fract(turn.z));
	vec2 d = vec2(-pose.w*8.6,-12.1);
	vec2 at = local_uv(p+d);
	float shadow = .45*sample_paw(at,frame).a+.31*sample_paw(local_uv(p+d*1.56),frame).a;
	shadow *= blocked(at)*smoothstep(-146.,-14.,point.y);
	if (min(q.x,q.y)<0. || max(q.x,q.y)>1.) return vec4(0.,0.,0.,shadow*turn.w);
	vec4 a = sample_paw(q,frame);
	vec4 b = sample_paw(q,to);
	float alpha = mix(a.a,b.a,k)*blocked(q);
	vec3 rgb = mix(a.rgb,b.rgb,k);
	float nail = smoothstep(.195,.467,rgb.g)*smoothstep(.58,.8,q.y);
	float tip = smoothstep(.51,.911,q.y);
	vec3 key = vec3(1.,.793,.576)*(.54+.32*tip+.098*nail);
	vec3 c = rgb*key*fire.x;
	c += rgb*vec3(1.,.659,.315)*fire.y*tip*(.398-.108*nail);
	c += vec3(.022,.031,.047)*(1.-tip)*q.x;
	c += vec3(.315,.245,.17)*nail*tip*fire.x;
	float opacity = alpha+(1.-alpha)*shadow;
	return vec4(c*alpha/max(.0001,opacity),opacity*turn.w);
}

void fragment() {
	COLOR = draw_paw(point-pose.xy);
}
