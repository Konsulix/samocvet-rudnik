shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The cabinet behind the lapidary's stone. Sharp while the work goes on
// (the machine is part of the picture); a finished gem has the room
// darken and soften behind it.
uniform float focus;
uniform float reveal;

void fragment() {
	vec2 ratio = vec2(1., TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y);
	vec3 room = texture(TEXTURE, UV).rgb;
	if (reveal > .01) {
		vec2 d = vec2(0., 1.);
		for (int i = 0; i < 12; i++) {
			d = mat2(vec2(-0.73737,0.67549),vec2(-0.67549,-0.73737)) * d;
			room += texture(TEXTURE, UV + .017*reveal*sqrt(float(i+1)/12.)*d/ratio).rgb;
		}
		room /= 13.;
	}
	vec2 edge = (UV-vec2(.5,.38))*vec2(1.,1.5);
	room *= 1. - focus*.42*smoothstep(.05,.42,dot(edge,edge));
	COLOR = vec4(mix(room,room*vec3(.27,.26,.33),reveal),1.);
}
