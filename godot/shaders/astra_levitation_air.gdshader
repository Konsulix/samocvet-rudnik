shader_type canvas_item;
render_mode unshaded;

// A small translucent footprint over the ordinary studio background.
uniform float strength;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y -= p.x * 0.09;
	float d = dot(p, p);
	float soft = exp(-3.7 * d) * (1.0 - smoothstep(0.65, 1.0, d));
	COLOR = vec4(0.0, 0.0, 0.0, COLOR.a * strength * soft);
}
