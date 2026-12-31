shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/astra/pyre_heat.gdshaderinc"
#include "res://shaders/astra/pyre_bones.gdshaderinc"

// Picked on the actual curved vanes in Blender. Freeze the same skeleton
// at detachment, release lighter cinders against the heavier shower.
varying vec3 ember;

void vertex() {
	vec3 original = VERTEX-vec3(UV*.1,0.);
	float span = clamp((length(CUSTOM0.xyz)+length(original-CUSTOM0.xyz)*.72)/274.,0.,1.2);
	float a = fract(CUSTOM0.w*19.081+hand*.213);
	float b = fract(CUSTOM0.w*47.73+COLOR.r*1.21);
	float c = fract(CUSTOM0.w*312.703);
	float rise = 1.-step(.148,CUSTOM0.w);
	float takeoff = 1.814+.255*(1.-span)+.146*COLOR.r+.179*b;
	takeoff -= (1.-smoothstep(.0,.41,span))*.195;
	takeoff = mix(takeoff,.36+.67*span+.67*b,rise)+.016*(hand+1.);
	float t = stroke-takeoff;
	float life = .27+.87*a;
	ember = vec3(0.);
	if (t<.0 || t>=life) {
		POSITION = vec4(2.,2.,.5,1.);
	} else {
		vec3 n = NORMAL;
		vec2 wind;
		vec3 p = flying(original,n,COLOR.a,COLOR.rgb,UV2,takeoff,span,wind);
		float ash = step(.722,b)*(1.-rise);
		float drag = 1.-exp(-3.3*t);
		float swirl = 9.*t+36.*CUSTOM0.w;
		vec3 toss = vec3(hand*(-18.+96.*c),-78.+103.*a,-107.+230.*b);
		toss.y += rise*(68.+66.*a);
		p += toss*drag+n*(b*18.*drag);
		vec4 centre = MODELVIEW_MATRIX*vec4(p,1.);
		centre.xy += vec2(sin(swirl)*(9.+8.*a)*drag,
			t*t*(72.-203.*ash)+6.*cos(swirl)*drag);
		float angle = -.64*hand+2.*c+t*(.4+ash*12.);
		vec2 wobble = vec2(cos(angle),sin(angle));
		float size = (.73+1.86*c*c+.71*ash)*(1.-.52*t/life);
		vec2 xy = UV*vec2(.73,1.31+1.21*exp(-t*6.))*size;
		centre.xy += mat2(wobble,vec2(-wobble.y,wobble.x))*xy;
		POSITION = PROJECTION_MATRIX*centre;
		ember = vec3((1.-smoothstep(.20,1.,t/life))*smoothstep(.0,.053,t),
			.38+.39*c+.19*sin(11.*t+b*33.)-.34*t/life,ash);
	}
}

void fragment() {
	float r = dot(UV,UV);
	float flake = 1.-smoothstep(.15,.43,r+.12*sin(7.*UV.x+2.6*UV.y));
	float core = peak(r*5.2);
	ALBEDO = mix(firelight(ember.y+.24*core),vec3(.09,.039,.028)+vec3(.46,.058,.0)*core,ember.z);
	ALPHA = ember.x*mix(.66*core+.28*peak(r*2.7),.89*flake,ember.z);
}
