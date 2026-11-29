shader_type canvas_item;
render_mode blend_add, unshaded;
// The Forged Iron portrait frame alive (PortraitLife "brontes"): the red cracks drawn in the frame itself glow. They
// smoulder between the blows; at a hammer blow the heat runs out from `origin` along the frame as a wave - white-yellow
// at its front, cooling through orange to dark red behind it.
uniform float since = 9.0;                  // seconds since the blow
uniform vec2 origin = vec2(0.2, 0.5);       // where it struck, in the picture's UV
uniform float speed = 1.1;                  // the wave, UV per second
uniform float since2 = 9.0;                 // seconds since the second, weaker one
uniform float iron_k = 0.75;                // how much the iron itself reddens round the blow
uniform float gain = 1.0;

// how much of a hot crack a texel is: red well above green and blue
float crack(vec4 c) {
	float hot = c.r - max(c.g * 1.25, c.b * 1.6);
	return smoothstep(0.06, 0.3, hot) * c.a;
}

float h2(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.y);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 3.0;     // (the frame is a 1-pt pixel picture stored x3)
	float m = crack(texture(TEXTURE, UV));
	// a soft halo round the cracks: the mask spread over the cells about
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		halo += crack(texture(TEXTURE, UV + vec2(cos(a), sin(a)) * px * 1.6));
		halo += crack(texture(TEXTURE, UV + vec2(cos(a + 0.39), sin(a + 0.39)) * px * 3.2)) * 0.5;
	}
	halo /= 12.0;
	// the blows' wave (the hammer falls twice: `since`, and the weaker second one `since2`): it reaches a place after
	// dist / speed, flares there and cools
	float d = distance(UV, origin);
	float age = since - d / speed;
	float age2 = since2 - d / speed;
	float far = 1.0 - smoothstep(0.0, 1.5, d) * 0.45;
	float flare = (age > 0.0 ? exp(-age * 1.5) : 0.0) + (age2 > 0.0 ? exp(-age2 * 1.8) * 0.6 : 0.0);
	flare *= far;
	// between the blows each crack smoulders in its own slow breath
	vec2 cell = floor(UV / (px * 4.0));
	float ember = 0.2 + 0.12 * sin(TIME * (0.9 + h2(cell) * 1.3) + h2(cell + 7.0) * 6.28);
	float heat = clamp(ember + flare * 1.7, 0.0, 1.6);
	// dark red -> orange -> hot orange-yellow at the very front only
	vec3 col = mix(vec3(0.8, 0.06, 0.015), vec3(1.0, 0.33, 0.04), smoothstep(0.25, 0.8, heat));
	col = mix(col, vec3(1.0, 0.66, 0.26), smoothstep(1.0, 1.55, heat));
	float k = (m * heat * 1.2 + halo * heat * heat * 1.3) * gain;
	// the iron itself: round the blow the metal reddens in a wide patch that spreads with the wave and cools; the
	// lighter parts of the forging (edges, rivets) take more of it, so the iron's own drawing shows through
	vec4 tx = texture(TEXTURE, UV);
	float lum = dot(tx.rgb, vec3(0.3, 0.5, 0.2));
	float patch = (age > 0.0 ? exp(-age * 2.4) : 0.0) + (age2 > 0.0 ? exp(-age2 * 2.8) * 0.55 : 0.0);
	patch *= 1.0 - smoothstep(0.1, 0.75, d);
	float iron = tx.a * (1.0 - m) * patch * (0.35 + lum * 2.2) * iron_k * gain;
	vec3 iron_col = mix(vec3(0.85, 0.1, 0.02), vec3(1.0, 0.36, 0.06), clamp(patch, 0.0, 1.0));
	float all = k + iron;
	COLOR = vec4((col * k + iron_col * iron) / max(all, 0.0001), clamp(all, 0.0, 1.0));
}
