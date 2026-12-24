shader_type canvas_item;
// A plate with something ready behind it (Home: the next depth, all of its price in hand): now and then a soft slanted
// band of light crosses it, on its own pixels — the brass of the rim takes most of it, the slate only warms. Nothing else moves.
uniform vec2 size = vec2(180.0, 70.0);   // the plate, in points
uniform float every = 4.0;               // from one to the next, seconds
uniform float takes = 1.6;               // how long it crosses
uniform vec3 warm = vec3(1.0, 0.84, 0.55);

varying vec2 at;

void vertex() {
	at = VERTEX * length(MODEL_MATRIX[0].xy);   // (KitBox draws its picture scaled: back to points)
}

void fragment() {
	vec4 c = COLOR;
	float t = mod(TIME, every) / takes;
	if (t < 1.0) {
		float k = smoothstep(0.0, 1.0, t);
		float full = size.x + size.y * 0.6;
		float d = (at.x + at.y * 0.6 - mix(-0.25, 1.25, k) * full) / 24.0;
		float band = exp(-d * d) * sin(t * 3.14159);
		c.rgb += warm * band * (0.20 + 0.85 * smoothstep(0.22, 0.6, max(c.r, max(c.g, c.b))));
	}
	COLOR = c;
}
