shader_type canvas_item;

// A single pass of reflected lamp light over the relief after stamping.
uniform float pass_k = 0.0;

void fragment() {
	float x = UV.x * 0.79 + UV.y * 0.21;
	float d = abs(x - mix(-0.15, 1.15, pass_k));
	float shine = 1.0 - smoothstep(0.01, 0.145, d);
	COLOR.rgb += vec3(1.0,0.78,0.37) * shine * (0.11 + 0.81 * COLOR.g);
}
