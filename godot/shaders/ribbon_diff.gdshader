shader_type canvas_item;
// (13.12) Deathless (CardDeathless): a ribbon taken off the screen — the screen with it (TEXTURE) and without it
// (`without`); how much they differ is how solid the ribbon is. Was a pixel loop in GDScript at every fall.
uniform sampler2D without : filter_linear;

void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec3 b = texture(without, UV).rgb;
	vec3 d = abs(a.rgb - b);
	COLOR = vec4(a.rgb, clamp(max(d.r, max(d.g, d.b)) * 9.0, 0.0, 1.0)) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
