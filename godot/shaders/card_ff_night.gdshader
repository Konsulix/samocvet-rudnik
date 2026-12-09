// (9.12) The fireflies' card at night (CardFlies): the card darkened — less over the stone's own window, its swarm
// lighting it — but where a firefly glows, there the night opens round it
shader_type canvas_item;
#include "res://shaders/card_ff.gdshaderinc"
uniform vec2 card = vec2(350.0, 612.0);
uniform vec4 win = vec4(0.0);      // the stone's window: xy, wh
uniform float dark = 0.6;
uniform float win_dark = 0.3;
uniform vec3 night : source_color = vec3(0.012, 0.03, 0.04);

void fragment() {
	vec2 p = UV * card;
	vec2 wq = abs(p - win.xy - win.zw * 0.5) - win.zw * 0.5;
	float inwin = 1.0 - smoothstep(-14.0, 0.0, max(wq.x, wq.y));
	float d = mix(dark, win_dark, inwin);
	float l = ff_lit(p);
	COLOR = vec4(night, d * clamp(1.0 - l * 1.1, 0.0, 1.0));
}
