// (9.12) The candles' flames on the card (CardCandle), added: each a teardrop standing on its wick — a blue root, a
// pale core, a yellow-orange body, a soft halo — swaying, licking, leaning when a draught takes it; one on a finger too
shader_type canvas_item;
render_mode blend_add;
uniform vec2 card = vec2(350.0, 612.0);
uniform vec4 fl[16];      // xy: the wick's top on the card, z: its height (pt), w: how lit (0 out .. 1, more in a flare)
uniform vec2 fl2[16];     // x: its lean (pt at its tip, + right), y: its own seed
uniform int nf = 0;
uniform float now = 0.0;

float ch(float x) { return fract(sin(x * 91.7) * 43758.5453); }
float cn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(ch(i), ch(i + 1.0), f); }

void fragment() {
	vec2 p = UV * card;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		if (i >= nf) break;
		vec4 f = fl[i];
		if (f.w <= 0.01) continue;
		vec2 q = p - f.xy;
		float h = f.z * (0.85 + 0.25 * f.w);
		if (q.y > 6.0 || q.y < -h * 1.6 - 10.0 || abs(q.x) > h + 14.0) continue;
		float sd = fl2[i].y;
		float u = clamp(-q.y / h, 0.0, 1.4);       // 0 at the wick .. 1 at its tip
		// (it sways and licks: its body bends along its height, its tip most; a draught leans it)
		float sway = (cn(now * 2.3 + sd) - 0.5) * 2.2 + (cn(now * 7.0 + sd * 3.0) - 0.5) * 0.8;
		float lean = fl2[i].x;
		float x = q.x - (sway + lean) * u * u;
		float lick = 1.0 + 0.12 * sin(now * 13.0 + sd * 5.0) + 0.1 * (cn(now * 9.0 + sd) - 0.5);
		// a teardrop: round below, drawn to a point above
		float w = h * 0.24 * (sin(clamp(u * lick, 0.0, 1.0) * 3.1416 * 0.92 + 0.25) * (1.0 - 0.55 * u)) + 0.4;
		float body = 1.0 - smoothstep(w * 0.55, w * 1.05, abs(x));
		body *= smoothstep(-2.5, 0.8, -q.y) * (1.0 - smoothstep(0.85, 1.12, u * lick));
		float core = (1.0 - smoothstep(0.0, w * 0.55, abs(x))) * (1.0 - smoothstep(0.15, 0.6, u)) * smoothstep(-1.0, 1.5, -q.y);
		float root = (1.0 - smoothstep(0.0, w * 1.1, abs(x))) * (1.0 - smoothstep(0.0, 0.22, u)) * smoothstep(-2.0, 0.5, -q.y);
		vec3 col = mix(vec3(1.0, 0.42, 0.06), vec3(1.0, 0.78, 0.3), smoothstep(0.9, 0.2, u));
		vec3 fc = col * body * 1.2 + vec3(1.0, 0.95, 0.8) * core * 0.9 + vec3(0.15, 0.3, 1.0) * root * 0.35;
		// its halo
		vec2 hq = vec2(q.x - lean * 0.5, q.y + h * 0.45);
		float halo = exp(-dot(hq, hq) / (h * h * 0.9));
		fc += vec3(1.0, 0.55, 0.18) * halo * 0.35;
		c += fc * min(f.w, 1.4);
	}
	// (many together stay warm, not white)
	float m = max(c.r, max(c.g, c.b));
	c *= (1.0 - exp(-m * 1.4)) / max(m, 1e-4);
	COLOR = vec4(c, 1.0);
}
