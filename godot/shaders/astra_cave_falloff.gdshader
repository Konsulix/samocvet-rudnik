shader_type canvas_item;
render_mode unshaded;

// The fire dies at the foot of the window as the bear rises above it.
uniform float shade;
uniform float foot;
void fragment() {
	float lower = smoothstep(.42,.769,UV.y);
	float breath = mix(.017,.375,lower)*shade;
	float a = breath+.087*foot*lower;
	COLOR = vec4(.008,.009,.014,a);
}
