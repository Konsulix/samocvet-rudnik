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
uniform float reach = 7.0;      // how far the light falls from a hole's edge (the rays reach further)
uniform float time = 0.0;

float sd_round(vec2 p, vec4 h, float r) {
	vec2 c = h.xy + h.zw * 0.5;
	vec2 q = abs(p - c) - (h.zw * 0.5 - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = 1e6;
	vec2 at = vec2(0.0);
	for (int i = 0; i < 8; i++) {
		if (i >= n) break;
		float di = sd_round(p, holes[i], radii[i]);
		if (di < d) { d = di; at = holes[i].xy + holes[i].zw * 0.5; }
	}
	// rays out of the edge: thin, uneven, slowly shifting (by the angle round the hole's middle)
	float th = atan(p.y - at.y, p.x - at.x);
	float sr = 0.5 * sin(th * 23.0 + time * 0.7) + 0.3 * sin(th * 37.0 - time * 1.1) + 0.2 * sin(th * 11.0 + time * 0.4);
	float ray = pow(clamp(0.5 + 0.5 * sr, 0.0, 1.0), 3.0);
	float dark = dim.a * smoothstep(0.0, feather, d);
	float glow = n > 0 ? glow_k * exp(-max(d, 0.0) / (reach * (0.6 + 2.6 * ray))) * (0.45 + 0.55 * ray) * smoothstep(-0.5, 1.0, d) : 0.0;
	float a = clamp(dark + glow, 0.0, 1.0);
	vec3 col = dim.rgb * dark + warm * glow;
	COLOR = vec4(col / max(a, 0.001), a);
}
