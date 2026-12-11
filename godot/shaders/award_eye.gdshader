shader_type canvas_item;
// (11.12) The He Blinked First badge, alive (AwardEye): the drawn eye's iris slides about inside its own ring — the
// picture inside a disc round the iris read shifted, easing back to itself at the ring — and, on a blink, the drawn
// closed eye (`alt`) in its place.
uniform sampler2D alt : filter_linear_mipmap;
uniform float shut = 0.0;
uniform vec2 c = vec2(0.533, 0.472);     // the iris's middle, in the picture
uniform vec2 rad = vec2(0.145, 0.219);   // its radius
uniform vec2 look = vec2(0.0);           // -1..1

void fragment() {
	vec2 uv = UV;
	vec2 d = (uv - c) / rad;
	float r = length(d);
	float k = 1.0 - smoothstep(0.9, 1.18, r);
	uv -= look * rad * 0.24 * k;
	vec4 o = texture(TEXTURE, uv);
	vec4 a = texture(alt, UV);
	COLOR = mix(o, a, shut);
}
