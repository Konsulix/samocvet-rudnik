shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Distant scenery on its own focal plane. The bench and shadows are 3D.
uniform bool alpine;
uniform bool grotto;
uniform float focus;
uniform float reveal;
uniform float flame = 1.0;
uniform float height_ratio = 1.0;

void fragment() {
	vec2 at = vec2(0.5, 0.0);
	vec2 uv = (UV - at) * vec2(1.0, height_ratio) + at;
	uv.x = 0.5 + (uv.x - 0.5) * (1.0 - 0.32 * focus);
	uv.x += focus * (alpine ? -0.105 : -0.015);
	if (grotto) uv.x = UV.x * (1.0 - 0.12 * focus);
	float lod = 0.42 + focus * 1.99 + reveal * 0.75;
	vec2 blur = (0.00015 + 0.0039 * focus + 0.0026 * reveal) * vec2(0.47, 1.24);
	vec3 room = 0.25 * (textureLod(TEXTURE, uv + blur, lod).rgb + textureLod(TEXTURE, uv - blur, lod).rgb
		+ textureLod(TEXTURE, uv + vec2(blur.y, -blur.x), lod).rgb + textureLod(TEXTURE, uv - vec2(blur.y, -blur.x), lod).rgb);
	vec2 edge = (SCREEN_UV - vec2(0.47, 0.36)) * vec2(1.0, 1.8);
	float shade = smoothstep(0.12, 0.66, dot(edge, edge));
	if (grotto) {
		float beam = max(0.0, 1.0 - 3.5 * abs(uv.x + 0.54*uv.y - 0.67 - 0.028*sin(TIME*0.51)));
		room *= (1.0 - 0.46*shade) * (1.0 - 0.28*focus);
		room += vec3(0.02,0.14,0.22)*beam*beam;
	} else if (alpine) {
		room *= 1.0 - 0.19 * shade;
		room *= 0.56 + 0.44*smoothstep(0.0,0.22,SCREEN_UV.y);
		room = mix(room, room * vec3(0.48,0.68,0.80), focus * 0.62);
	} else {
		vec2 wick = uv - vec2(0.25, 0.34);
		float light = max(0.0, 1.0 - length(wick) * 3.5);
		room *= 1.0 - 0.50 * shade;
		room *= 1.0 - 0.30 * focus;
		room += vec3(1.0, 0.52, 0.13) * light * light * (flame - 0.82);
	}
	vec3 dusk = alpine ? vec3(0.085, 0.28, 0.45) : vec3(0.30, 0.23, 0.33);
	if (grotto) dusk = vec3(0.13,0.42,0.59);
	room *= mix(vec3(1.0), dusk, reveal);
	COLOR = vec4(room, 1.0);
}
