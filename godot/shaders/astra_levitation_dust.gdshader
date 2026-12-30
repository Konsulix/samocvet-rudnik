shader_type canvas_item;
render_mode unshaded;

uniform vec4 sand : source_color;
uniform vec4 motion;
uniform vec2 foot;
varying vec2 particle;
varying float radius;
varying float opacity;

void vertex() {
	float t = motion.x;
	float lift = motion.y;
	float i = UV.x;
	float u = UV.y;
	float a = i * 4.317;
	float x = sin(a) * (motion.w + 13.0 + lift * (21.0 + 18.0 * motion.z));
	float y = 8.0 * cos(a * 2.9) - lift * u * (51.0 + abs(x) * 1.28);
	vec2 drift = vec2(cos(1.3 * t + a), sin(1.72 * t + i)) * lift * 9.0;
	opacity = (0.28 + 0.18 * sin(a + t * 2.34)) * lift;
	radius = 0.46 + 0.57 * u;
	particle = VERTEX * (radius + 0.47);
	VERTEX = foot + vec2(x,y) + drift + particle;
}

void fragment() {
	float coverage = 1.0 - smoothstep(radius - 0.42, radius + 0.42, length(particle));
	COLOR = vec4(sand.rgb, opacity * coverage);
}
