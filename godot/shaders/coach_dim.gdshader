shader_type canvas_item;
// The tutorial's dark (Coach): the screen dims but for a few rounded holes, soft at their edge; round each hole a warm
// light breathes, hugging the thing shown there — the thing itself is lit, no frame drawn round it.
uniform vec2 size = vec2(390.0, 844.0);
uniform int n = 0;
uniform vec4 holes[8];          // x, y, w, h (points, screen)
uniform float radii[8];
uniform vec4 dim = vec4(0.02, 0.02, 0.03, 0.66);
uniform vec3 warm = vec3(1.0, 0.78, 0.42);
uniform float glow_k = 0.5;     // the light round the holes, breathing
uniform float feather = 12.0;   // the dark's soft edge (points)
uniform float reach = 10.0;     // how far the light falls from a hole

float sd_round(vec2 p, vec4 h, float r) {
	vec2 c = h.xy + h.zw * 0.5;
	vec2 q = abs(p - c) - (h.zw * 0.5 - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = 1e6;
	for (int i = 0; i < 8; i++) {
		if (i >= n) break;
		d = min(d, sd_round(p, holes[i], radii[i]));
	}
	float dark = dim.a * smoothstep(0.0, feather, d);
	float glow = n > 0 ? glow_k * exp(-max(d, 0.0) / reach) * smoothstep(-1.0, 1.5, d) : 0.0;
	float a = clamp(dark + glow, 0.0, 1.0);
	vec3 col = dim.rgb * dark + warm * glow;
	COLOR = vec4(col / max(a, 0.001), a);
}
