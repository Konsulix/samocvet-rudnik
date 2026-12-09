// (9.12) The coloured light of Yaga's fire on its card, added: the eyes' colour, and the embers of what burns
shader_type canvas_item;
render_mode blend_add;
#include "res://shaders/card_yaga.gdshaderinc"
uniform float gain = 0.16;

void fragment() {
	vec2 p = UV * card;
	vec3 c = col * yg_eyes(p) * gain * (1.0 - 0.7 * yg_window(p)) + ember * yg_spots(p) * 0.16;
	COLOR = vec4(c * yg_inside(p), 1.0);
}
