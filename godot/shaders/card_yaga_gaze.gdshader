// (9.12) Yaga's gaze (CardYaga): out of each eye socket a cone of fire-light reaching to where the skull looks —
// broad and soft from the socket, narrowing onto the spot as through a lens, tongues of flame running along it
// toward the spot; where it falls, a white-hot point; at the sockets, a flare. Added over the card.
shader_type canvas_item;
render_mode blend_add;
uniform vec2 card = vec2(360.0, 700.0);
uniform vec2 e1 = vec2(0.0);
uniform vec2 e2 = vec2(0.0);
uniform vec2 to = vec2(0.0);
uniform float focus = 0.0;    // 0 just fallen (wide), 1 narrowed to a point
uniform float k = 0.0;        // its strength
uniform float now = 0.0;
uniform vec3 col : source_color = vec3(1.0, 0.5, 0.15);

float yh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 65536);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float yn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(yh(i), yh(i + vec2(1.0, 0.0)), f.x), mix(yh(i + vec2(0.0, 1.0)), yh(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 cone(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float l = max(length(ab), 1.0);
	vec2 dir = ab / l;
	float u = dot(p - a, dir) / l;
	if (u < -0.05 || u > 1.08) return vec3(0.0);
	float side = dot(p - a, vec2(-dir.y, dir.x));
	// (wide in the middle of its way, a point at its end: a lens's cone of light)
	float hw = mix(3.5, mix(30.0, 17.0, focus), smoothstep(0.0, 0.5, u)) * mix(1.0, 0.1, smoothstep(0.45, 1.0, u) * focus) + 1.0;
	float x = abs(side) / hw;
	// flames running along it toward the spot
	float fl = yn(vec2(u * l * 0.06 - now * 7.0, side * 0.22)) * 0.6 + yn(vec2(u * l * 0.15 - now * 13.0, side * 0.5)) * 0.4;
	float body = exp(-x * x * 2.2) * (0.3 + 1.1 * fl * fl);
	float core = exp(-x * x * 14.0) * (0.6 + 0.6 * fl);
	float fade = smoothstep(-0.05, 0.12, u) * (1.0 - smoothstep(1.0, 1.08, u));
	vec3 c = col * body * 0.42 + mix(col, vec3(1.0, 0.92, 0.75), 0.7) * core * 0.9;
	return c * fade;
}

void fragment() {
	vec2 p = UV * card;
	vec3 c = vec3(0.0);
	if (k > 0.001) {
		c += cone(p, e1, to) + cone(p, e2, to);
		// the white-hot point
		float d = length(p - to);
		float f = 0.85 + 0.15 * sin(now * 31.0);
		c += vec3(1.0, 0.9, 0.7) * exp(-d * d / (4.0 + 6.0 * focus)) * 2.0 * focus * f;
		c += col * exp(-d * d / (520.0 - 300.0 * focus)) * 0.6 * f;
		// a flare at each socket
		for (int i = 0; i < 2; i++) {
			float de = length(p - (i == 0 ? e1 : e2));
			c += mix(col, vec3(1.0, 0.95, 0.8), 0.5) * exp(-de * de / 90.0) * (0.9 + 0.3 * yn(vec2(now * 9.0, float(i) * 7.0)));
		}
		c *= k;
	}
	COLOR = vec4(c, 1.0);
}
