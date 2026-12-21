shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Defocus only what lies beyond the worktop. The near instrument, the grit
// coming off the wheel and the ghost's fingertips stay in sharp focus.
uniform vec2 wick;
uniform vec2 window;
uniform float flame = 1.0;
uniform float focus;
uniform float reveal;

void fragment() {
	vec2 ratio = vec2(1., TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y);
	float blur = 0.00165 + 0.022 * focus + 0.008 * reveal;
	vec2 d = vec2(0., 1.);
	vec3 room = texture(TEXTURE, UV).rgb;
	for (int i=0; i<16; i++) {
		d = mat2(vec2(-0.73737,0.67549),vec2(-0.67549,-0.73737)) * d;
		room += texture(TEXTURE, UV + blur * sqrt(float(i+1)/16.) * d / ratio).rgb;
	}
	room /= 17.;
	vec2 delta = (UV - wick)*ratio;
	float r = length(delta);
	float warm = exp(-6.0*r) + 0.33*exp(-1.9*r);
	float mist = exp(-4.3*length((UV-window)*ratio));
	float beam = smoothstep(-0.13,0.23,delta.x) * exp(-4.*r)
		* exp(-7.*abs(delta.y-0.42*delta.x));
	vec3 amber = vec3(1.,0.46,0.097);
	room += amber*(0.49*warm + 0.67*beam)*flame + vec3(0.012,0.17,0.23)*mist;
	room *= 1.0 - 0.55*focus;
	room += focus * (amber*exp(-3.2*length((UV-vec2(-0.08,0.31))*ratio))*0.58*flame
		+ vec3(0.013,0.042,0.052));
	room *= vec3(0.76,0.82,0.90);
	// A soft corona at the mantle and a narrow fan under the shade.
	float core = length(delta * vec2(1.0,0.63));
	room += vec3(1.,0.73,0.27) * exp(-15.*core)*0.46*flame;
	room += amber * smoothstep(0.,0.25,delta.x) * exp(-2.2*abs(delta.x))
		* exp(-15.*abs(delta.y-0.39*delta.x)) * (1.-focus) * 0.46;
	vec2 edge = (UV-vec2(0.5,0.35))*vec2(1.,2.);
	room *= 1.0 - 0.63*smoothstep(0.12,0.64,dot(edge,edge));
	COLOR = vec4(mix(room,room*vec3(0.25,0.21,0.33),reveal),1.);
}
