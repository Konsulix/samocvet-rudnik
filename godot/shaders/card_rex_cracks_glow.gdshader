shader_type canvas_item;
render_mode blend_add;
// the cracks' light on the slate round them (card_rex_cracks.gdshaderinc), added
#include "res://shaders/card_rex_cracks.gdshaderinc"

void fragment() {
	vec2 p = UV * area;
	float glow;
	vec4 c = cracks(p, glow);
	float g = min(glow, 1.6);
	if (g < 0.01) discard;
	vec3 col = heat_col(clamp(g * 0.5, 0.0, 0.62)) * g * 0.42;
	// (the white-hot middle burns out a little)
	col += vec3(1.0, 0.8, 0.5) * (1.0 - smoothstep(-0.6, 0.5, c.x)) * c.z * c.z * c.y * 0.5;
	COLOR = vec4(col, 1.0);
}
