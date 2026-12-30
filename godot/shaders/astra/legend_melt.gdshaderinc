// Basalt is a tileable data map. R is the broad height field, G the
// seams, B the relief of the smaller scales. Keep crust and current apart.
uniform sampler2D basalt : repeat_enable, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float heat = 0.0;

// Display-space ramp. The hot centre of a fissure can burn almost white
// while its walls stay dull cherry red and the outside turns to glass.
vec3 blackbody(float t) {
	vec3 c = mix(vec3(0.13, 0.011, 0.007), vec3(0.74, 0.068, 0.011), smoothstep(0.01, 0.34, t));
	c = mix(c, vec3(1.0, 0.37, 0.016), smoothstep(0.25, 0.54, t));
	c = mix(c, vec3(1.0, 0.78, 0.21), smoothstep(0.48, 0.81, t));
	return mix(c, vec3(1.0, 0.986, 0.74), smoothstep(0.76, 1.03, t));
}

// Distort the cell edges at two different wavelengths. Opening up parts
// of a contour gives uneven channels rather than a regular polygon grid.
vec3 fractures(vec2 q, vec2 v) {
	vec3 bend = texture(basalt, v * 1.18 + 0.38).rgb;
	vec3 grain = texture(basalt, q * 4.65 + 0.16 * v).rgb;
	vec2 warp = 0.069 * vec2(bend.r, grain.r) + 0.011 * (grain.bg - 0.4);
	vec3 skin = texture(basalt, q + warp).rgb;
	float depth = abs(0.70 * bend.r + 0.30 * skin.r - 0.49 + 0.075 * (grain.r - 0.5));
	float gap = min(depth * 3.68, skin.g + max(0.0, 0.57 - bend.r) * 1.8);
	return vec3(gap, 0.71 * skin.r + 0.29 * grain.r, 0.43 * skin.b + 0.57 * grain.b);
}
