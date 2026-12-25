shader_type canvas_item;
render_mode blend_add;
// The stars of the Mines tab: one MultiMesh of quads (screens/mines_sky.gd), each star's place on the sphere and its size in
// INSTANCE_CUSTOM. The vertex shader turns the sphere and puts the quad where the star is seen; behind the eye or under the
// mountains it goes nowhere. So thousands of sharp points cost one draw call and nothing per frame in the script.

uniform vec2 mid = vec2(195.0, 380.0);
uniform float focal = 420.0;
uniform float yaw = 0.0;
uniform float pit = 0.0;
uniform float trail = 0.0;   // whirled round (SkyWhirl): how far back along its way each star is drawn out, radians
uniform float flash = 0.0;
varying float run;
varying float dim;
varying float big;

// where a star is seen with the sky turned to `yw`: x, y over z, and z
vec3 seen(vec3 d, float yw) {
	float x = d.x * cos(yw) - d.z * sin(yw);
	float z0 = d.x * sin(yw) + d.z * cos(yw);
	float z = d.y * sin(pit) + z0 * cos(pit);
	return vec3(x, -(d.y * cos(pit) - z0 * sin(pit)), z);
}

void vertex() {
	vec3 d = INSTANCE_CUSTOM.xyz;
	vec3 now = seen(d, yaw);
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
	run = 0.0;
	if (now.z < 0.08) {
		VERTEX = vec2(-9999.0);
	} else {
		vec2 a = now.xy / now.z * focal;
		if (abs(trail) > 0.0005) {
			vec3 old = seen(d, yaw - trail);
			vec2 b = old.xy / max(old.z, 0.08) * focal;
			vec2 e = b - a;
			float l = length(e);
			e = l > 0.001 ? e / l : vec2(1.0, 0.0);
			run = l / s;
			// a point of light spread along its way is fainter, but not by as much: the arcs are what is looked at
			dim *= 1.0 / (1.0 + 0.10 * run);
			dim += 0.10 * smoothstep(0.0, 6.0, run);
			VERTEX = mid + (a + b) * 0.5 + e * VERTEX.x * (s + l) + vec2(-e.y, e.x) * VERTEX.y * s;
		} else {
			VERTEX = mid + a + VERTEX * s;
		}
	}
	dim *= 1.0 + 1.6 * flash;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float along = UV.x;
	p.x = sign(p.x) * max(0.0, abs(p.x) * (1.0 + run) - run);
	float r = length(p);
	float a = exp(-r * r * mix(7.0, 60.0, big)) + big * (0.30 * exp(-r * r * 11.0) + 0.10 * exp(-r * 3.4));
	vec2 q = abs(p);
	a += big * 0.35 / (1.0 + 4.0 * run) * (exp(-q.x * 44.0) * exp(-q.y * 5.5) + exp(-q.y * 44.0) * exp(-q.x * 5.5));
	COLOR = vec4(COLOR.rgb, COLOR.a * a * dim * mix(1.0, 1.0 - 0.75 * along, min(1.0, run)) * smoothstep(1.0, 0.8, r));
}
