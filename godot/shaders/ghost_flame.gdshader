shader_type spatial;
// The ghost arm's flame (Lapidary): a cold spirit-fire on the arm's open upper end — a quad always facing the camera,
// tongues licking upwards, a white core, cyan edges; mixed with alpha (over the transparent 3D layer an added glow
// would leave the empty wall black).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.55, 0.85, 1.0);
uniform float power = 1.0;
uniform float seed = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return 0.55 * n2(p) + 0.3 * n2(p * 2.1) + 0.15 * n2(p * 4.3); }

void vertex() {
	// face the camera, keep the node's place and size
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);        // x -1..1, y 0 (base) .. 1 (top)
	float t = TIME;
	// the tongues: noise running upwards, stretched; the flame narrows as it rises
	float n = fbm(vec2(p.x * 2.2, p.y * 2.6 - t * 2.4));
	float n2v = fbm(vec2(p.x * 4.0 + 3.0, p.y * 3.5 - t * 3.3));
	float width = mix(0.42, 0.03, pow(p.y, 0.7)) * (0.7 + 0.6 * n);
	float xx = abs(p.x + 0.15 * (n2v - 0.5) * p.y);
	float body = 1.0 - smoothstep(width * 0.35, width, xx);
	float lick = smoothstep(0.15, 0.85, n * 1.2 - p.y * 0.9 + 0.35);
	// a rounded root, no straight base
	float root = smoothstep(0.0, 0.18, p.y + 0.12 - 0.5 * p.x * p.x);
	float k = body * lick * root;
	float core = smoothstep(0.55, 0.95, k) * smoothstep(0.7, 0.1, p.y);
	ALBEDO = mix(tint, vec3(0.95, 1.0, 1.0), core);
	ALPHA = clamp(k * 0.9 * power, 0.0, 1.0);
}
