shader_type spatial;
// Water on the lapidary's wheel (Lapidary): mode 1 — a falling drop, clear with a bright fresnel edge and a glint;
// mode 0 — where a drop met the steel: a flat quad lying on the disc (parented to it, so the water is carried round
// as the disc turns), a dark wet patch smeared along the turning and two thin rings running out, fading with age.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform int mode = 0;
uniform float age = 0.0;        // 0..1 over the splash's life
uniform float seed = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (mode == 1) {
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float glint = smoothstep(0.92, 0.99, dot(NORMAL, normalize(vec3(-0.4, 0.7, 0.6))));
		ALBEDO = mix(vec3(0.7, 0.8, 0.86), vec3(1.0), glint);
		ALPHA = clamp(0.12 + 0.7 * f + glint, 0.0, 1.0);
	} else {
		vec2 p = UV * 2.0 - 1.0;
		// the patch drawn out along the disc's turning (x) and ragged at its edge
		vec2 q = p * vec2(0.55 + 0.45 * (1.0 - age), 1.0);
		float r = length(q) + 0.18 * (n2(p * 3.0) - 0.5);
		float wet = smoothstep(0.85, 0.35, r) * (1.0 - age);
		float rr = length(p);
		float ring = exp(-pow((rr - age * 1.1) * 18.0, 2.0)) + 0.6 * exp(-pow((rr - max(age - 0.18, 0.0) * 1.1) * 22.0, 2.0));
		ring *= (1.0 - age) * smoothstep(1.0, 0.85, rr);
		vec3 c = mix(vec3(0.05, 0.06, 0.07), vec3(0.85, 0.9, 0.95), clamp(ring, 0.0, 1.0));
		ALBEDO = c;
		ALPHA = clamp(wet * 0.6 + ring * 0.95, 0.0, 1.0);
	}
}
