shader_type spatial;
// The ghost hand turning the lapidary's crank (Lapidary): a pale cold glow, bright at its edges (fresnel), faint in the
// middle, its light breathing and a slow mist drifting through it.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.62, 0.85, 1.0);
uniform float power = 2.4;
uniform float gone = 0.0;              // 0..1 burnt away from the fingers up (poked); back again from the arm down
uniform float arm_len = 0.45;         // from the grip to the arm's open end (its local units)
varying vec3 v_p;

float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_p = VERTEX;
}

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2);
	float mist = n3(v_p * 9.0 + vec3(0.0, TIME * 0.6, 0.0));
	float breathe = 0.85 + 0.15 * sin(TIME * 2.1);
	// towards its open end the arm catches fire: first it fills with the flame's light, then tears into its tongues
	float d = length(v_p) / arm_len;
	// (streaks drawn out along the arm, running up it)
	float torn = n3(vec3(v_p.x * 22.0, v_p.y * 6.0 - TIME * 3.0, v_p.z * 22.0));
	float torn2 = n3(vec3(v_p.x * 40.0, v_p.y * 11.0 - TIME * 4.5, v_p.z * 40.0));
	float burn = smoothstep(0.4, 0.78, d + 0.2 * (torn - 0.5));
	float fade = 1.0 - smoothstep(0.7, 1.08, d + 0.3 * (torn - 0.5) + 0.12 * (torn2 - 0.5));
	// (mixed, not added: over the transparent 3D layer an added glow would leave the empty wall black)
	float body = (0.05 + 1.1 * f + 0.1 * mist) * breathe * power;
	float fire = burn * (0.25 + 0.55 * torn * torn + 0.2 * torn2) * power * 0.6;
	// burning away: a front of fire runs from the fingers to the arm's end; below it nothing, on it a bright band
	float front = gone * 1.2 - 0.08;
	float edge = d + 0.14 * (torn - 0.5) - front;
	float band = (1.0 - smoothstep(0.0, 0.14, edge)) * step(0.001, gone);
	float shown = smoothstep(-0.01, 0.02, edge);
	float k = clamp(max(body, fire) * fade * shown + band * shown * (0.6 + 0.6 * torn2) * power * 0.5, 0.0, 1.0);
	vec3 ghost = mix(tint, vec3(0.92, 0.97, 1.0), f);
	vec3 flame = mix(vec3(0.45, 0.78, 1.0), vec3(0.95, 1.0, 1.0), smoothstep(0.75, 1.0, torn));
	ALBEDO = mix(mix(ghost, flame, burn), vec3(0.85, 0.97, 1.0), band);
	ALPHA = k;
}
