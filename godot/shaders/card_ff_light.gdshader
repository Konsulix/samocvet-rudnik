// (9.12) The fireflies' light on the card (CardFlies), added: a green-gold glow round each lit one, on the brass and
// the slate and the words under it
shader_type canvas_item;
render_mode blend_add;
#include "res://shaders/card_ff.gdshaderinc"
uniform vec2 card = vec2(350.0, 612.0);
uniform float gain = 0.22;
uniform float lamp_k = 1.0;   // (the fireflies' lanterns; the candles draw their own flames: 0)

void fragment() {
	vec2 p = UV * card;
	float l = ff_lit(p);
	// (eased: many together stay green, not white)
	l = 1.0 - exp(-l * 1.3);
	float lamp = ff_lamp(p) * lamp_k;
	vec3 c = ff_col * l * gain + mix(ff_col, vec3(1.0, 1.0, 0.85), clamp(lamp - 1.0, 0.0, 1.0) * 0.6) * (1.0 - exp(-lamp * 1.5));
	COLOR = vec4(c, 1.0);
}
