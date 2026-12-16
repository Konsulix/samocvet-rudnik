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

// a chunk's mesh is around its own centroid: `offset` (its rest place in the stone) brings it back to the stone's space
uniform vec3 offset = vec3(0.0);
varying vec3 v_pos;

void vertex() {
	v_pos = VERTEX;
}

void fragment() {
	vec3 p = v_pos + offset;
	vec4 m = texture(mask_tex, UV);
	float line = m.g;
	float vein = m.r;
	// how far the crack has run here: from the blow outward, a soft ragged front
	float d = distance(p, hit);
	float wob = sin(p.x * 23.0 + p.y * 17.0) * 0.05 + sin(p.z * 31.0 - p.x * 11.0) * 0.03;
	float ran = max(smoothstep(reach + 0.02, reach - 0.18, d + wob), burst);
	// the gap: narrow at the run's front and as it starts, wider with every tap
	float w = mix(0.9, 0.62, open) ;
	float gap = smoothstep(w, w + 0.08, line) * ran;
	float thread = smoothstep(0.9, 0.99, line) * ran;
	// the stone darkens along the gap; light leaks a little onto the rind round it and up the veins near it
	vec3 base = texture(albedo_tex, UV).rgb;
	ALBEDO = base * (1.0 - gap * 0.85);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = texture(rough_tex, UV).g;
	float near = smoothstep(0.35, 0.9, line) * ran;
	float glow = thread * 2.6 + gap * 0.9 + near * 0.18 + vein * ran * 0.22 * smoothstep(0.6, 0.0, d - reach + 0.6);
	EMISSION = light_col * glow * power * flicker;
}
