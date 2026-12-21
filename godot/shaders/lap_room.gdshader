shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Distant scenery on its own focal plane. The bench and shadows are 3D.
uniform bool alpine;
uniform float focus;
uniform float reveal;
uniform float flame = 1.0;
uniform float height_ratio = 1.0;

void fragment() {
	vec2 at = vec2(0.5, 0.0);
	vec2 uv = (UV - at) * vec2(1.0, height_ratio) + at;
	uv.x = 0.5 + (uv.x - 0.5) * (1.0 - 0.32 * focus);
	uv.x += focus * (alpine ? 0.07 : -0.07);
	float lod = 0.55 + focus * 3.45 + reveal * 1.6;
	vec3 room = textureLod(TEXTURE, uv, lod).rgb;
	vec2 edge = (UV - vec2(0.47, 0.36)) * vec2(1.0, 1.8);
	float shade = smoothstep(0.12, 0.66, dot(edge, edge));
	if (alpine) {
		room *= 1.0 - 0.19 * shade;
		room = mix(room, room * vec3(0.48,0.68,0.80), focus * 0.62);
	} else {
		vec2 wick = uv - vec2(0.25, 0.34);
		float light = max(0.0, 1.0 - length(wick) * 3.5);
		room *= 1.0 - 0.50 * shade;
		room *= 1.0 - 0.30 * focus;
		room += vec3(1.0, 0.52, 0.13) * light * light * (flame - 0.82);
	}
	room *= mix(vec3(1.0), vec3(0.115, 0.135, 0.21), reveal);
	COLOR = vec4(room, 1.0);
}
