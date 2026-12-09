shader_type canvas_item;
// The tutorial's dark (Coach): the screen dims but for a few rounded holes, soft at their edge; round each hole a warm
// corona flickers off the edge of the thing shown there (the thing lights itself: coach_lit.gdshader).
uniform vec2 size = vec2(390.0, 844.0);
uniform int n = 0;
uniform vec4 holes[8];          // x, y, w, h (points, screen)
uniform float radii[8];
uniform vec4 dim = vec4(0.02, 0.02, 0.03, 0.66);
uniform vec3 warm = vec3(1.0, 0.78, 0.42);
uniform float glow_k = 0.5;     // the light round the holes, breathing
uniform float feather = 12.0;   // the dark's soft edge (points)
uniform float time = 0.0;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 q) {
	return vnoise(q) * 0.7 + vnoise(q * 2.03 + 7.1) * 0.3;
}

float sd_round(vec2 p, vec4 h, float r) {
	vec2 c = h.xy + h.zw * 0.5;
	vec2 q = abs(p - c) - (h.zw * 0.5 - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = 1e6;
	vec4 hn = vec4(0.0);
	float rn = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= n) break;
		float di = sd_round(p, holes[i], radii[i]);
		if (di < d) { d = di; hn = holes[i]; rn = radii[i]; }
	}
	// a corona on the edge, as on the rim of the sun: short flame-like wisps, flowing out of the edge and along it,
	// each its own length, melting into one another (noise stretched along the way out, drifting outwards)
	vec2 c = hn.xy + hn.zw * 0.5;
	vec2 inner = clamp(p, c - hn.zw * 0.5 + vec2(rn), c + hn.zw * 0.5 - vec2(rn));
	vec2 out_d = p - inner;
	out_d = length(out_d) > 0.001 ? normalize(out_d) : vec2(0.0, -1.0);
	vec2 tg = vec2(-out_d.y, out_d.x);
	float along = dot(p, tg);
	float away = max(d, 0.0);
	vec2 q = vec2(along * 0.14 + time * 0.12, away * 0.085 - time * 0.55);
	q += 0.8 * vec2(vnoise(q * 0.6 + time * 0.15), vnoise(q * 0.6 - time * 0.13));
	float f = fbm(q);
	float wisp = smoothstep(0.38, 0.78, f);
	float dark = dim.a * smoothstep(0.0, feather, d);
	// the bright skin right at the edge, and the wisps off it (none past ~9 pt)
	float skin = exp(-away / 2.5);
	float flame = wisp * exp(-away / (2.5 + 7.0 * f));
	float glow = n > 0 ? glow_k * (0.7 * skin + 1.2 * flame) * smoothstep(-0.5, 1.0, d) : 0.0;
	float a = clamp(dark + glow, 0.0, 1.0);
	vec3 col = dim.rgb * dark + warm * glow;
	COLOR = vec4(col / max(a, 0.001), a);
}
