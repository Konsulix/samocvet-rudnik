shader_type spatial;
// The 3D geode's rind (GeodeOpen, model art/geode3d/model): the model's own maps, and the cracks drawn over it.
// mask_tex: R the pale veins, G the lines where the stone really splits into its chunks (1 on the line, 0 at 0.08).
// A crack runs out from the blow (hit, in the model's space) as far as `reach`, along the split lines; its gap opens
// with `open` (dark sides, a hot thread of the light inside); the veins near the light glow a little. `burst` 1 —
// every line lit (the chunks flying apart: their outer faces keep the cracks hot as they go).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D mask_tex : hint_default_black, filter_linear;
uniform vec3 light_col : source_color = vec3(1.0, 0.9, 0.74);
uniform float power = 0.0;
uniform vec3 hit = vec3(0.0, 0.0, 1.0);
uniform float reach = 0.0;
uniform float open = 0.0;
uniform float burst = 0.0;
uniform float flicker = 1.0;
// a legendary one smoulders before it is ever struck: its light seeps through the lines it will split along, the
// old veins and the deepest pores, slowly throbbing (0 on any other)
uniform float smoulder = 0.0;
uniform vec3 smoulder_col : source_color = vec3(1.0, 0.75, 0.18);

// a chunk's mesh is around its own centroid: `offset` (its rest place in the stone) brings it back to the stone's space
uniform vec3 offset = vec3(0.0);
varying vec3 v_pos;

void vertex() {
	v_pos = VERTEX;
}

// a cheap smooth 3D noise (the crack's width and heat wander along it)
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void fragment() {
	vec3 p = v_pos + offset;
	vec4 m = texture(mask_tex, UV);
	float line = m.g;
	float vein = m.r;
	// how far the crack has run here: from the blow outward, a ragged front
	float d = distance(p, hit);
	float n = vnoise(p * 9.0);
	float n2 = vnoise(p * 23.0 + 7.0);
	float ran = max(smoothstep(reach + 0.02, reach - 0.2, d + (n - 0.5) * 0.25), burst);
	// the crack's width wanders along it and grows with every tap; pinched here and there to a hairline
	float wid = mix(0.1, 0.3, open) * (0.45 + 0.9 * n) * smoothstep(0.15, 0.4, n2 + 0.2);
	float gap = smoothstep(1.0 - wid - 0.05, 1.0 - wid, line) * ran;
	// the light deep inside: a thin white-hot thread in the gap, the rarity's colour round it
	float core = smoothstep(1.0 - wid * 0.35 - 0.02, 1.0 - wid * 0.2, line) * ran;
	// the stone darkens in the gap and is scorched a little round it
	vec3 base = texture(albedo_tex, UV).rgb;
	float scorch = smoothstep(0.55, 0.92, line) * ran;
	// where it was struck: a fresh pale pock where the rind flaked off, scorched dark round its rim
	float dent = smoothstep(0.11, 0.03, d + (n2 - 0.5) * 0.04) * step(0.001, reach) * (1.0 - burst);
	float rimd = smoothstep(0.16, 0.1, d) * (1.0 - dent) * step(0.001, reach) * (1.0 - burst);
	ALBEDO = base * (1.0 - gap * 0.92) * (1.0 - scorch * 0.35) * (1.0 - rimd * 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.26, 0.24, 0.23) * (0.7 + 0.6 * n2), dent * 0.85);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = texture(rough_tex, UV).g;
	// hotter near the blow, and pulses of light running out along the cracks
	float near_hit = mix(1.0, 0.45, smoothstep(0.0, max(reach, 0.3), d));
	float run = 0.7 + 0.3 * sin(d * 16.0 - TIME * 7.0 + n * 6.0);
	float heat = (0.7 + 0.6 * n2) * near_hit * run;
	vec3 hot = mix(light_col, vec3(1.0), 0.75);
	vec3 e = light_col * gap * 1.5 + hot * core * 2.6 + light_col * scorch * 0.06;
	// the old veins wake faintly where the light has reached
	e += light_col * vein * ran * 0.12 * smoothstep(0.7, 0.0, d - reach + 0.7);
	EMISSION = e * heat * power * flicker;
	// a few tiny pinpricks of it through the deepest pores, each throbbing on its own
	float speck = smoothstep(0.86, 0.94, vnoise(p * 70.0)) * (0.5 + 0.5 * sin(TIME * 3.0 + vnoise(p * 13.0) * 20.0));
	float seep = smoothstep(0.84, 1.0, line) * (0.4 + 0.6 * n2) + vein * 0.35 + speck * 0.8;
	EMISSION += smoulder_col * seep * smoulder * (1.0 - burst);
}
