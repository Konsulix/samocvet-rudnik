shader_type canvas_item;
// Applied directly to the real brass, slate and type in the card viewport.
uniform vec3 tint;
uniform vec2 source;
uniform float dark;
uniform bool lettering;
varying vec2 point;

void vertex() {
	point = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	vec2 dist = (point-source)*vec2(0.0057,0.0043);
	float spill = exp2(-1.28*dot(dist,dist));
	float luma = dot(COLOR.rgb,vec3(0.29,0.59,0.12));
	vec3 dim = 0.21*COLOR.rgb+tint*luma*(0.08+0.93*spill);
	if (lettering) {
		float rim = clamp(fwidth(COLOR.a)*1.6,0.0,1.0);
		dim = mix(COLOR.rgb*0.87,tint*luma,(0.28+0.61*rim)*spill);
	}
	COLOR.rgb = mix(COLOR.rgb,dim,dark);
}
