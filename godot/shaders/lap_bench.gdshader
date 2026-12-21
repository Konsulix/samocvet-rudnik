shader_type canvas_item;
// Sample the painted workshop only. Let the shelf lose focus as we
// approach the steel, keeping the outer wood away from lamp exposure.
uniform float focus = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE * (0.46 + 1.16*focus);
	vec2 d = vec2(step_uv.x,-step_uv.y);
	vec3 wood = (texture(TEXTURE,UV+step_uv).rgb + texture(TEXTURE,UV-step_uv).rgb
		+ texture(TEXTURE,UV+d).rgb + texture(TEXTURE,UV-d).rgb) * 0.25;
	vec2 p = (SCREEN_UV-vec2(0.42,0.51))*vec2(1.0,1.52);
	float falloff = smoothstep(0.07,0.85,dot(p,p));
	float spot = 1.0-smoothstep(0.0,0.42,length(p+vec2(0.22,0.05)));
	wood *= (1.0 - 0.55 * falloff) * (1.0 - 0.35*focus);
	wood += vec3(0.17,0.081,0.015) * spot * focus;
	COLOR = vec4(wood,1.0) * tint;
}
