shader_type canvas_item;
// the cracks themselves (card_rex_cracks.gdshaderinc): the split, the lava in it, the shadow of its lip
#include "res://shaders/card_rex_cracks.gdshaderinc"

void fragment() {
	vec2 p = UV * area;
	float glow;
	vec4 c = cracks(p, glow);
	if (c.x > 8.0) discard;
	float body = 1.0 - smoothstep(-0.6, 0.5, c.x);
	// the lava in it: brightest down the middle, flowing along, breathing a little
	float flow = vn(p / 5.0 + vec2(0.0, now * 0.6)) * 0.3 + 0.12 * sin(now * 3.0 + p.x * 0.12 + p.y * 0.07);
	float t = c.z * (0.5 + 0.55 * c.y + flow * c.z);
	vec3 col = heat_col(clamp(t, 0.0, 1.0));
	// cold: a dark split, a little lighter grit in its bottom
	vec3 dark = vec3(0.012, 0.009, 0.008) + 0.02 * vn(p / 1.7);
	col = mix(dark, col, smoothstep(0.03, 0.2, c.z));
	// its lip: scorched and shadowed just outside it, a thin light chip along the upper edge
	float lip = exp(-max(c.x, 0.0) / 2.6) * (1.0 - body);
	float chip = smoothstep(0.4, 1.0, c.x) * (1.0 - smoothstep(1.0, 2.2, c.x)) * 0.16;
	vec3 outc = mix(vec3(0.0), vec3(0.75, 0.74, 0.8), chip);
	float outa = max(lip * 0.6, chip);
	// it closes: the split thins and goes as the last of the heat leaves it
	float there = 1.0 - smoothstep(12.0, 18.0, c.w);
	COLOR = vec4(mix(outc, col, body), max(body, outa) * there);
}
