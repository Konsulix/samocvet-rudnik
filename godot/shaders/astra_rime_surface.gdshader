shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

#include "res://shaders/astra/rime.gdshaderinc"

uniform mat4 from_world;
uniform mat4 shot_a;
uniform mat4 shot_b;
uniform vec2 window;
uniform vec3 origin;
uniform vec3 middle;
uniform float span = 1.0;
uniform float tilt;
instance uniform float bed = 0.0;
varying vec3 site;
varying vec3 face;
varying vec4 at_a;
varying vec4 at_b;

void vertex() {
	mat4 to_stone = from_world * MODEL_MATRIX;
	vec4 local = to_stone * vec4(VERTEX, 1.0);
	site = local.xyz;
	face = mat3(from_world) * MODEL_NORMAL_MATRIX * NORMAL;
	// Capture where THIS facet was when touched, even after a spin or zoom.
	at_a = shot_a * local;
	at_b = shot_b * local;
	VERTEX += NORMAL * (span * 0.0007 / max(0.001, length(to_stone[0].xyz)));
}

vec2 to_card(vec4 clip) {
	return (clip.xy * vec2(0.5,-0.5) / max(clip.w, 0.001) + 0.5) * window;
}

void fragment() {
	vec3 p = (site - middle) / span;
	vec3 n = face * inversesqrt(max(dot(face, face), 0.0001));
	vec3 m = n * n;
	m *= m;
	m = m / max(0.0001, m.x + m.y + m.z);
	// A ridge field anchored in the rotating specimen. Local tangent
	// projections keep the branches legible across steeply turned facets.
	vec3 tex = p * 1.14 + vec3(tilt, 0.45, 0.18 - tilt * 0.29);
	vec3 chip = texture(crystal_map, tex.xy).rgb * m.z
	          + texture(crystal_map, tex.zx + vec2(0.42, 0.75)).rgb * m.y
	          + texture(crystal_map, tex.zy + vec2(0.17, 0.28)).rgb * m.x;
	// Put the six-armed seed of the baked lattice on the crown.
	vec3 branch = (site-origin) / span;
	vec2 sprout = branch.xy + vec2(-0.21,0.16)*branch.z;
	vec3 kernel = texture(crystal_map, vec2(0.471,0.639) + sprout*0.94).rgb;
	float seed = 1.0 - smoothstep(0.045,0.195,length(sprout));
	chip = mix(chip, kernel, seed);
	float fern = clamp(chip.r * 1.44, 0.0, 1.0);
	float vein = chip.g / max(0.08, chip.r);
	float bevel = chip.b / max(0.08, chip.r);
	float grain = ice_noise(floor((p.xy + p.z * vec2(0.64,-0.29)) * 174.0));
	float d = length(branch);
	float t = phase - 0.072 - 2.64 * d - 0.61 * vein - 0.103 * grain;
	float loss = phase - 9.16 + 1.75 * p.y + 0.66 * p.x + 0.45 * vein;
	float coverage = smoothstep(-0.15, 0.18, t) * (1.0 - smoothstep(-0.38,1.14,loss));
	if (coverage < 0.001) { discard; }
	float rough = (grain - 0.5) * 2.8 + (vein - 0.4) * 6.3;
	float warmth = max(eroded(to_card(at_a), heat_a, rough), eroded(to_card(at_b), heat_b, rough));
	if (warmth > 0.998) { discard; }
	float rim = pow(max(0.0, 1.0 - abs(dot(VIEW, NORMAL))), 2.3);
	float sky = clamp(0.40 + 0.57 * NORMAL.y - 0.28 * NORMAL.x + 0.24 * rim, 0.0, 1.0);
	float flare = sparkle((t - 0.13) * 2.7);
	float wet = 4.0 * warmth * (1.0 - warmth);
	float beam = sparkle(sin(phase * 2.16 + tilt * 2.0 + dot(p, vec3(3.2, 2.3, -1.6))) * 3.2);
	float flash = beam * smoothstep(0.69, 0.97, grain + 0.27 * bevel);
	vec3 tone = mix(vec3(0.06,0.22,0.35), vec3(0.46,0.8,0.9), 0.68 * sky + 0.25 * grain);
	vec3 needles = mix(vec3(0.34,0.66,0.82), vec3(1.0,1.0,1.0), clamp(0.86 * bevel + 0.41 * sky,0.0,1.0));
	vec3 color = mix(tone, needles, fern) + vec3(0.12,0.31,0.38) * (rim + 0.47 * wet);
	float glints = (0.65 * flash + 0.62 * flare) * (0.18 + fern) + wet * 0.31;
	ALBEDO = color * color;
	EMISSION = vec3(0.47, 0.88, 1.0) * glints;
	float body = (0.092 + 0.18 * sky + 0.17 * rim + 0.058 * grain) * (1.0 - 0.26 * bed);
	ALPHA = clamp(body + 0.59 * fern + 0.27 * flare + 0.28 * wet, 0.0, 0.98) * coverage * (1.0 - warmth);
}
