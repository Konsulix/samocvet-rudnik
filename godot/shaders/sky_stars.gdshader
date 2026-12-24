shader_type canvas_item;
render_mode blend_add;
// The stars of the Mines tab: one MultiMesh of quads (screens/mines_sky.gd), each star's place on the sphere and its size in
// INSTANCE_CUSTOM. The vertex shader turns the sphere and puts the quad where the star is seen; behind the eye or under the
// mountains it goes nowhere. So thousands of sharp points cost one draw call and nothing per frame in the script.

uniform vec2 mid = vec2(195.0, 380.0);
uniform float focal = 420.0;
uniform float yaw = 0.0;
uniform float pit = 0.0;
varying float dim;
varying float big;

void vertex() {
	vec3 d = INSTANCE_CUSTOM.xyz;
	float sy = sin(yaw);
	float cy = cos(yaw);
	float x = d.x * cy - d.z * sy;
	float z0 = d.x * sy + d.z * cy;
	float y = d.y * cos(pit) - z0 * sin(pit);
	float z = d.y * sin(pit) + z0 * cos(pit);
	float s = INSTANCE_CUSTOM.w;
	big = smoothstep(2.6, 7.0, s);
	// each twinkles in its own time: most a little, one in four down to almost nothing and back in a flash; the air near the
	// ground dims them all and shakes them harder
	float low = smoothstep(-0.16, 0.30, d.y);
	float n = fract(sin(dot(d.xy, vec2(127.1, 311.7))) * 43758.5);
	float m = fract(n * 37.7);
	float rate = 0.9 + 2.6 * m;
	float tw = 0.5 + 0.5 * sin(TIME * rate + n * 60.0) * (0.55 + 0.45 * sin(TIME * rate * 0.37 + m * 40.0));
	float deep = mix(mix(0.38, 0.92, step(0.74, n)), 0.95, (1.0 - low) * 0.5);
	dim = (0.45 + 0.75 * low) * (1.0 - deep + deep * 1.35 * tw * tw * (3.0 - 2.0 * tw));
	s *= 1.0 + step(0.74, n) * 0.45 * (tw - 0.4);
	if (z < 0.08) {
		VERTEX = vec2(-9999.0);
	} else {
		VERTEX = mid + vec2(x, -y) / z * focal + VERTEX * s;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = exp(-r * r * mix(7.0, 60.0, big)) + big * (0.30 * exp(-r * r * 11.0) + 0.10 * exp(-r * 3.4));
	vec2 q = abs(p);
	a += big * 0.35 * (exp(-q.x * 44.0) * exp(-q.y * 5.5) + exp(-q.y * 44.0) * exp(-q.x * 5.5));
	COLOR = vec4(COLOR.rgb, COLOR.a * a * dim * smoothstep(1.0, 0.8, r));
}
