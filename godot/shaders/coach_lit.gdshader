shader_type canvas_item;
// The thing a tutorial tip shows (Coach), lit in itself — not a frame or a halo round it: its brass warms and glows
// with the breath, and a bright band of light runs over it, on its own pixels only. Given for the tip's time to the
// thing and everything drawn inside it (they use its material), taken back after.
uniform vec4 rect = vec4(0.0, 0.0, 100.0, 40.0);   // the thing's box in the canvas (x, y, w, h)
uniform float breath = 0.0;                        // 0..1, the tip's pulse
uniform float sweep = 0.0;                         // where the band is: 0 before the thing, 1 past it
uniform vec3 warm = vec3(1.0, 0.82, 0.5);

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = COLOR;
	float lum = max(c.r, max(c.g, c.b));
	// brass and gold: warm, bright — it glows (the slate, the dark seams stay as they are)
	float brass = smoothstep(0.25, 0.55, lum) * smoothstep(1.05, 1.5, c.r / max(c.b, 0.02));
	c.rgb *= 1.0 + 0.22 * breath;
	c.rgb += warm * brass * (0.12 + 0.3 * breath);
	// the band: across the thing, leaning
	vec2 q = (wpos - rect.xy) / max(rect.zw, vec2(1.0));
	float u = (q.x * rect.z + q.y * rect.w * 0.7) / (rect.z + rect.w * 0.7);
	float b = exp(-pow((u - mix(-0.25, 1.25, sweep)) / 0.07, 2.0));
	c.rgb += warm * b * (0.35 + 0.5 * smoothstep(0.15, 0.5, lum));
	COLOR = c;
}
