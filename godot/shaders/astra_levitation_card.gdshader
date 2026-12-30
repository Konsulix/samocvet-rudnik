shader_type canvas_item;
render_mode unshaded;

// The weight of the entire case on the collection below it.
uniform vec2 rect;
uniform vec2 half_size;
uniform float height;

void fragment() {
	float h = max(0.0, height);
	vec2 p = (UV - 0.5) * rect - vec2(0.14 * h, 5.0 + 0.72 * h);
	vec2 q = abs(p) - half_size + vec2(20.0) - 0.19 * h;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 20.0;
	float blur = 7.0 + 1.15 * h;
	float shade = 1.0 - smoothstep(-blur, blur, d);
	COLOR = vec4(0.006, 0.004, 0.008, shade * (0.50 - 0.28 * smoothstep(0.0, 21.0, h)));
}
