shader_type canvas_item;
// (14.12) A word of the info panel dragged under the swamp's water by the lurker (CardLurker): its letters slide down
// into its own bottom edge as through the water's surface, wavering, darkening as they go; in a death roll they turn
// over as they sink. Coming back up, they rise out of it wet — a shimmer and a wobble that dry off.

uniform vec2 box = vec2(60.0, 20.0);   // the label's own size
uniform float sink = 0.0;              // 0 up, 1 gone under
uniform float roll = 0.0;              // a death roll's turn, radians
uniform float wet = 0.0;               // just back up: 1, dried: 0
uniform float now = 0.0;
// (14.12, «floating words») every word of the panel lies on the swamp's water: it drifts and bobs (off), turns a little
// (tilt), and rides up on the lurker's back as it passes under (lift: a touch bigger, as nearer the eye)
uniform vec2 off = vec2(0.0);
uniform float tilt = 0.0;
uniform float lift = 0.0;

varying float wy;
varying float wx;

void vertex() {
	vec2 c = box * 0.5;
	vec2 v = VERTEX - c;
	// (a death roll, seen from above: the word turns over about its own line — flattening, its letters mirrored)
	v.y *= cos(roll * smoothstep(0.2, 1.0, sink));
	v.y += sink * box.y * 1.25;
	v.x += sin(VERTEX.y * 0.35 + now * 7.0) * (sink * 2.2 + wet * 0.9);
	wy = v.y + c.y;
	wx = v.x + c.x;
	float ct = cos(tilt), st = sin(tilt);
	v = vec2(v.x * ct - v.y * st, v.x * st + v.y * ct) * (1.0 + lift * 0.05);
	VERTEX = v + c + off;
}

void fragment() {
	// the water's surface: the label's bottom edge, rippling
	float line = box.y + 1.5 + sin(now * 3.0 + wx * 0.25) * 0.6;
	float below = smoothstep(line - 4.0, line + 1.0, wy);
	vec4 c = COLOR;
	c.rgb = mix(c.rgb, c.rgb * vec3(0.35, 0.5, 0.3), below * 0.8 + sink * 0.3);
	c.a *= 1.0 - smoothstep(line - 1.0, line + 2.0, wy);
	// wet: a cold shimmer running along it
	c.rgb += vec3(0.25, 0.35, 0.3) * wet * (0.5 + 0.5 * sin(wx * 0.3 - now * 5.0)) * c.a;
	COLOR = c;
}
