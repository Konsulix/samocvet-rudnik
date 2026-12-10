shader_type canvas_item;
// The thing a tutorial tip shows (Coach), lit in itself: a bright rim of light along its own edge (where its pixels
// end — the button's outer brass, a stone's outline), breathing; and now and then a soft broad band of light slowly
// crossing it, on its own pixels only. (The rays out of that edge are the dark's: coach_dim.gdshader.)
// Given for the tip's time to the thing (rim on) and to what is drawn inside it (rim off: text would get outlines).
uniform vec4 rect = vec4(0.0, 0.0, 100.0, 40.0);   // the thing's box in the canvas (x, y, w, h)
uniform float breath = 0.0;                        // 0..1, the tip's pulse
uniform float sweep = -1.0;                        // where the band is: 0 before the thing, 1 past it (<0: none)
uniform float rim_on = 1.0;
uniform float rim_px = 6.0;                        // the rim's width, in the picture's own pixels
uniform vec3 warm = vec3(1.0, 0.84, 0.55);

varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float amin(sampler2D t, vec2 uv, vec2 d) {
	float m = 1.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		m = min(m, texture(t, uv + vec2(cos(a), sin(a)) * d).a);
	}
	return m;
}

void fragment() {
	vec4 c = COLOR;
	if (rim_on > 0.5 && c.a > 0.02) {
		// how near its edge: the alpha round about falls off there
		float e1 = 1.0 - amin(TEXTURE, UV, TEXTURE_PIXEL_SIZE * rim_px * 0.4);
		float e2 = 1.0 - amin(TEXTURE, UV, TEXTURE_PIXEL_SIZE * rim_px);
		// only near the thing's own edge: its text, drawn by the same item, would get outlines and wash out
		vec2 q0 = wpos - rect.xy;
		float border = min(min(q0.x, rect.z - q0.x), min(q0.y, rect.w - q0.y));
		float band = min(min(rect.z, rect.w) * 0.3, 14.0);
		float rim = max(e1, e2 * 0.55) * c.a * (1.0 - smoothstep(band * 0.6, band, border));
		c.rgb += warm * rim * (0.55 + 0.55 * breath);
	}
	if (sweep >= 0.0) {
		vec2 q = (wpos - rect.xy) / max(rect.zw, vec2(1.0));
		float u = (q.x * rect.z + q.y * rect.w * 0.7) / (rect.z + rect.w * 0.7);
		float s = mix(-0.4, 1.4, sweep);
		float b = exp(-(((u - s) / 0.16) * ((u - s) / 0.16))) * sin(sweep * 3.14159);
		c.rgb += warm * b * 0.28 * smoothstep(0.08, 0.4, max(c.r, max(c.g, c.b)));
	}
	COLOR = c;
}
