shader_type spatial;
// The lantern's globe: hardly there face on, dark and then pale where it turns away (thick old glass), warm round the
// flame, sooty at the top. The barred window lies along its left shoulder; the far wall is seen through the near one.
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform float level = 1.0;
varying vec3 v_p;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { v_p = VERTEX; }
void fragment() {
	vec3 n = normalize(NORMAL);
	float near = FRONT_FACING ? 1.0 : 0.0;
	float f = 1.0 - clamp(abs(n.z), 0.0, 1.0);
	float edge = pow(f, 5.0);
	float ring = smoothstep(0.55, 0.80, f) * smoothstep(1.0, 0.86, f);      // the thickness, dark just inside the edge
	vec2 w = vec2(n.x + 0.60, n.y - 0.12);
	float win = smoothstep(0.16, 0.09, abs(w.x)) * smoothstep(0.46, 0.38, abs(w.y)) * (1.0 - 0.75 * smoothstep(0.03, 0.012, abs(w.x)))
		* (1.0 - 0.75 * smoothstep(0.045, 0.02, abs(w.y)));
	float tick = smoothstep(0.05, 0.0, abs(n.x - 0.72)) * smoothstep(0.5, 0.1, abs(n.y + 0.1));
	float glow = exp(-pow((v_p.y + 0.60) / 0.11, 2.0));
	float soot = smoothstep(-0.52, -0.42, v_p.y) * (0.5 + 0.6 * vn2(vec2(atan(v_p.z, v_p.x) * 5.0, v_p.y * 40.0)));
	vec3 warm = mix(vec3(1.0, 0.46, 0.13), vec3(1.0, 0.72, 0.38), f);
	float a = 0.10 + 0.20 * glow * level;
	vec3 c = warm * (0.45 + 0.75 * level * (0.4 + glow));
	c = mix(c, vec3(0.10, 0.06, 0.035), ring * 0.6);
	a += ring * 0.26;
	c = mix(c, vec3(0.05, 0.035, 0.025), soot * 0.75);
	a += soot * 0.30;
	// never quite wiped: a film in smears, thicker toward the metal
	vec2 q = vec2(atan(v_p.z, v_p.x) * 3.0, v_p.y * 14.0);
	float film = smoothstep(0.40, 0.85, vn2(q * vec2(1.6, 0.8) + 3.0) * 0.6 + vn2(q * vec2(5.0, 1.8)) * 0.4);
	film = clamp(film * 0.7 + smoothstep(-0.66, -0.72, v_p.y) * 0.5, 0.0, 1.0);
	c = mix(c, vec3(0.62, 0.42, 0.24) * (0.35 + 0.5 * level), film * 0.5);
	a += film * 0.12;
	float lit = clamp(win * (0.62 - 0.35 * film) + tick * 0.35 + edge * 0.5, 0.0, 1.0) * near;
	c = mix(c, vec3(1.0, 0.94, 0.83), lit);
	a = mix(a, 0.78, lit);
	ALBEDO = c;
	ALPHA = clamp(a * mix(0.55, 1.0, near), 0.0, 0.9);
}
