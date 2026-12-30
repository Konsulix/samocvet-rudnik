shader_type canvas_item;
render_mode blend_add;

uniform sampler2D paper : filter_linear;
uniform vec4 paper_rect;
uniform float charge;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

void fragment() {
	vec2 at = (sheet-paper_rect.xy)/paper_rect.zw;
	float size = 1.0/float(textureSize(paper,0).x);
	float pulp = texture(paper,at).g;
	float thread = pulp-texture(paper,at+vec2(2.0,-0.5)*size).g;
	float stain = texture(paper,at*0.68+0.12).g;
	float delay = clamp(0.13+0.41*(0.62-stain)+0.13*sheet.x/paper_rect.z,0.0,0.44);
	float k = smoothstep(delay,delay+0.56,charge);
	float wick = clamp(0.68+0.47*pulp+thread*1.95,0.47,1.29);
	COLOR.rgb = mix(COLOR.rgb,vec3(1.0),0.17*smoothstep(0.55,0.95,COLOR.a))*wick;
	COLOR.a *= k;
}
