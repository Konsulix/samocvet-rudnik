shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/legend_melt.gdshaderinc"

uniform mat4 from_world;
uniform vec3 centre;
uniform vec3 span;
uniform float spread;
varying vec3 specimen;
varying vec3 face;

void vertex() {
	specimen = ((from_world * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centre) / span;
	face = normalize(mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL);
	VERTEX += NORMAL * (0.0015 * length(span) / max(length((from_world * MODEL_MATRIX)[0].xyz), 0.01));
}

void fragment() {
	vec3 p = specimen;
	float y = -p.y;
	if (pressure <= 0.0 || y < 0.09 - 0.57 * spread) { discard; }
	vec2 q = vec2(p.x + p.z * 0.57, y + p.z * 0.33);
	vec3 veins = texture(basalt, q * 1.39 + 0.13).rgb;
	float warp = (veins.r - 0.5) * 0.23 + 0.038 * sin(13.3 * y + p.z * 6.0);
	float channel = abs(p.x + warp);
	float radius = (0.064 + 0.201 * spread) * (0.68 + y);
	float flow = 1.0 - smoothstep(0.0, radius, channel);
	float low = smoothstep(0.05, 0.37, y + 0.33 * (veins.r - 0.52));
	float seams = 1.0 - smoothstep(0.017, 0.075 + spread * 0.091, veins.g);
	float land = smoothstep(0.15 - spread * 0.36, 0.25 - spread * 0.25, y + 0.22 * (veins.r - 0.5));
	float ore = smoothstep(0.067, 0.55, flow + 0.64 * low * spread) * land;
	float cover = max(ore, seams * smoothstep(0.11-spread*0.44, 0.21-spread*0.42, y+veins.r*0.22));
	if (cover < 0.015) { discard; }
	// The dark skin moves much more slowly than the melt under the cracks.
	vec3 rock = plates(q * vec2(1.69, 1.43), vec2(0.006, 0.092) * flow_s);
	float current = texture(basalt, q * vec2(2.5, 1.1) - vec2(0.0, flow_s * 0.41)).r;
	float heat = 0.064 + pressure * (0.23 + flow * 0.52 + 0.12 * low) + 0.052 * face.y + 0.29 * (current - 0.5);
	float t = max(temperature(rock, heat), seams * (0.29 + pressure * 0.53 + 0.25 * (current - 0.51)));
	vec3 lava = incandescent(t, rock.b);
	float side = 0.69 + 0.19 * face.y - 0.10 * face.x;
	vec3 linear_c = lava * lava;
	ALBEDO = linear_c * mix(side, 0.72, smoothstep(0.05, 0.36, t));
	EMISSION = linear_c * smoothstep(0.04, 0.63, t) * (0.27 + t * 0.51);
	ALPHA = cover * mix(0.72, 0.99, spread);
}
