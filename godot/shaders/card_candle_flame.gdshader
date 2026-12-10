// (9.12) The candles' flames on the card (CardCandle), added: each a teardrop standing on its wick — a blue root, a
// pale core, a yellow-orange body, a soft halo — swaying, licking, leaning when a draught takes it; one on a finger too
shader_type canvas_item;
render_mode blend_add;
#include "res://shaders/opal.gdshaderinc"
uniform vec2 card = vec2(350.0, 612.0);
uniform vec4 fl[16];      // xy: the wick's top on the card, z: its height (pt), w: how lit (0 out .. 1, more in a flare)
uniform vec2 fl2[16];     // x: its lean (pt at its tip, + right), y: its own seed
uniform int nf = 0;
uniform float now = 0.0;
uniform vec3 gem : source_color = vec3(0.55, 0.22, 0.75);   // the colour of the find's own crystals
uniform float cold = 0.0;   // (9.12) the candles' song sung: the flames burn in the colour of the find's crystals —
                            // deep at the root, the crystal's colour in the body, pale at the tips (was: a witch's violet-pink)
                            // in its body, gold at the tips; one for all the candles (not each its own: too gaudy)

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
		// (9.12) the very flame of the skull's candle (skull_flame.gdshader, mode 0 and its halo, mode 1), drawn flat:
		// its quad 0.41 as wide as high, its foot a little below the wick
		float t = now * 1.3;
		float H = h * 1.75;
		float v = (-q.y + h * 0.12) / H;           // 0 at the quad's foot .. 1 at its top
		float sway = (cn(now * 2.3 + sd) - 0.5) * 1.6;
		float lean = fl2[i].x;
		float px = (q.x - (sway + lean) * v * v) / (H * 0.205);
		vec3 fc = vec3(0.0);
		if (v > 0.0 && v < 1.0 && abs(px) < 1.0) {
			float x = px + (vn(vec3(v * 2.5 - t * 1.8, sd, 0.0)) - 0.5) * 0.5 * v;
			float n = fbm(vec3(px * 3.0, v * 4.0 - t * 3.2, sd));
			float prof = pow(max(sin(3.1416 * clamp(v * 0.85 + 0.15, 0.0, 1.0)), 0.0), 0.7) * pow(max(0.0, 1.0 - v), 0.3);
			float w = 0.6 * prof * (0.75 + 0.5 * n);
			float body = smoothstep(w, w * 0.15, abs(x)) * smoothstep(0.0, 0.12, v);
			body *= 1.0 - smoothstep(0.45, 1.0, v + (n - 0.5) * 0.6);
			float core = smoothstep(w * 0.5, 0.0, abs(x)) * (1.0 - smoothstep(0.0, 0.45, v));
			vec3 witch = mix(mix(gem * 0.55, gem, smoothstep(0.05, 0.45, v)), mix(gem, vec3(1.0), 0.2), smoothstep(0.6, 0.95, v));
			vec3 cc = mix(mix(vec3(1.0, 0.55, 0.15), witch, cold), mix(vec3(1.0, 0.97, 0.9), mix(gem, vec3(1.0), 0.45), cold), core * 0.7) * (1.3 - v * 0.6);
			// (in the crystal's colour a little dimmer: bright, a big flame was squeezed to white)
			fc += cc * body * 1.6 * 1.2 * mix(1.0, 0.6, cold);
		}
		// its halo (mode 1 of the same shader: a round soft glow round the flame)
		vec2 hq = vec2(q.x - lean * 0.5, q.y + h * 0.36) / (H * 0.47);
		float hd = length(hq);
		fc += mix(vec3(1.0, 0.55, 0.2), gem * 0.6, cold) * pow(max(0.0, 1.0 - hd), 2.2) * (0.85 + 0.15 * sin(t * 3.0 + sd)) * 0.35;
		c += fc * min(f.w, 1.4);
	}
	// (many together stay warm, not white)
	float m = max(c.r, max(c.g, c.b));
	c *= (1.0 - exp(-m * 1.4)) / max(m, 1e-4);
	COLOR = vec4(c, 1.0);
}
