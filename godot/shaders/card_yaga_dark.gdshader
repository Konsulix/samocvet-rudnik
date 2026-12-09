// (9.12) The night over Yaga's card: dark everywhere the skull's eyes do not reach (card_yaga.gdshaderinc)
shader_type canvas_item;
render_mode blend_mix;
#include "res://shaders/card_yaga.gdshaderinc"
uniform float dark = 0.6;

void fragment() {
	vec2 p = UV * card;
	float l = yg_eyes(p) + yg_spots(p) * 0.8;
	// (the stone's own window: its studio is dark already, the skull in it must stay seen)
	float a = dark * (1.0 - smoothstep(0.0, 1.0, l)) * mix(1.0, 0.4, yg_window(p));
	COLOR = vec4(0.012, 0.008, 0.016, a * yg_inside(p));
}
