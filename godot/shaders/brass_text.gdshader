shader_type canvas_item;
// Words over the board (FxLayer.chain_text, Level._cheer): letters of the frames' brass - lit cream at the top, honey,
// a quiet step at the waist, brown at the foot - and one glint that crosses them as they come. The dark edge and the
// shadow, drawn with the same material, are left alone.
uniform float top = 0.0;       // the letters' top and foot, in the label's own points
uniform float foot = 30.0;
uniform float wide = 100.0;
uniform float glint = -1.0;    // 0..1 across the word
varying vec2 p;

void vertex() { p = VERTEX; }

void fragment() {
	float lum = max(COLOR.r, max(COLOR.g, COLOR.b));
	float u = clamp((p.y - top) / max(foot - top, 1.0), 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.955, 0.82), vec3(0.93, 0.775, 0.50), smoothstep(0.0, 0.46, u));
	c = mix(c, vec3(0.76, 0.575, 0.315), smoothstep(0.48, 0.60, u) * 0.75);
	c = mix(c, vec3(0.88, 0.70, 0.42), smoothstep(0.72, 1.0, u) * 0.7);
	float x = (p.x + (p.y - top) * 0.5) / wide;
	float gx = (x - glint * 1.3 + 0.1) / 0.07;
	float g = exp(-gx * gx) * step(0.0, glint);
	c += vec3(1.0, 0.95, 0.8) * g * 0.45;
	COLOR.rgb = mix(COLOR.rgb, min(c, vec3(1.0)), step(0.5, lum));
}
