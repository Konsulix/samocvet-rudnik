shader_type spatial;
// The lapidary's lap (Lapidary): a steel disc spinning — fine concentric grooves catching the lamp in rings, a few
// radial scratches and a dark smear of slurry that show it turning, a wet sheen near the stone.
render_mode cull_back;

float h(float x) { return fract(sin(x * 91.7) * 43758.5); }

void fragment() {
	vec3 lp = (inverse(MODEL_MATRIX) * vec4((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 1.0)).xyz;
	float r = length(lp.xz) * (1.75 / 0.72);   // (the disc is 0.72 across now: its patterns laid out as for 1.75)
	float a = atan(lp.z, lp.x);
	float groove = 0.5 + 0.5 * sin(r * 260.0);
	float band = smoothstep(0.0, 0.04, abs(fract(r * 2.2) - 0.5) - 0.42);
	float scratch = 0.0;
	for (int i = 0; i < 6; i++) {
		float ai = h(float(i) + 1.3) * 6.2832;
		float da = abs(mod(a - ai + 3.1416, 6.2832) - 3.1416);
		scratch += (1.0 - smoothstep(0.0, 0.012, da)) * step(0.35, r) * step(r, 1.6) * h(float(i) * 3.1);
	}
	float slurry = smoothstep(0.6, 1.0, sin(a * 1.0 + 0.7) * 0.5 + 0.5) * smoothstep(0.5, 1.2, r) * smoothstep(1.7, 1.3, r);
	vec3 steel = vec3(0.55, 0.56, 0.6) * (0.82 + 0.18 * groove) * (0.9 + 0.1 * band);
	steel = mix(steel, vec3(0.18, 0.16, 0.14), slurry * 0.55);
	steel += vec3(0.25) * scratch;
	ALBEDO = steel;
	METALLIC = 0.85;
	ROUGHNESS = 0.28 + 0.2 * (1.0 - groove) + 0.2 * slurry;
	if (r > 1.72) { ALBEDO = vec3(0.12); ROUGHNESS = 0.5; }
}
