shader_type canvas_item;
// (12.12) The lion's card (CardRoar): its info panel's slate is its pelt — short tawny fur (a scan of fur, TextureCan,
// CC0: assets/specimen/lion/fur.jpg, its hairs lying at 134° in the picture), the lie of the coat running down from
// the window and out to the sides, lighter down the middle, darker to the edges, a sheen where the hairs catch the
// light. A finger drawn over it is a hand over velvet: the fur under it lies the way it was stroked — paler and
// shining with the grain, darker against it — and slowly stands up again. The roar: a wave from the muzzle runs
// through the coat, the fur bristling as it passes. In the panel's points (size).
#include "res://shaders/opal.gdshaderinc"

uniform sampler2D fur : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(340.0, 200.0);
uniform float scale = 150.0;          // points per tile of the fur
uniform vec4 strokes[48];             // xy where (points), z the angle it was stroked (radians, y down), w strength 0..1
uniform int stroke_n = 0;
uniform vec2 wave_at = vec2(-999.0);
uniform float wave_r = -1.0;
uniform float wave_k = 0.0;
uniform float settle = 0.0;           // lying down
uniform float seed = 0.0;
uniform vec2 light = vec2(-0.55, -0.83);

const float HAIR = 2.3387;            // 134°: how the hairs lie in the picture

vec2 rot(vec2 v, float a) { float c = cos(a), s = sin(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }

void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	float t = TIME;
	// the lie of the coat: down from the top, fanning out to the sides, with whorls and drifts
	float base = 1.5708 + (p.x - c.x) / size.x * 0.55 + (fbm(vec3(p * 0.006, seed)) - 0.5) * 0.35;
	// stroked: each stroke pulls the hairs round to its way, near it
	float sx = 0.0, sy = 0.0, sw = 0.0, grain = 0.0;
	// (12.12, «a worm»: a glowing band of one width. A hand's mark on velvet is wide and ragged at its edges, and
	// it shows only as the nap turned — not as a light of its own)
	float rr = 30.0 * (0.7 + 0.6 * fbm(vec3(p * 0.045, seed + 7.0)));
	for (int i = 0; i < 48; i++) {
		if (i >= stroke_n) break;
		vec4 s = strokes[i];
		vec2 dv = p - s.xy;
		float w = exp(-dot(dv, dv) / (rr * rr)) * s.w;
		sx += cos(s.z) * w;
		sy += sin(s.z) * w;
		sw += w;
	}
	float brushed = clamp(sw, 0.0, 1.0);
	float ang = base;
	float with_ = 0.0;
	if (sw > 0.001) {
		float sa = atan(sy, sx);
		// with the grain (the way it lies) or against it
		with_ = cos(sa - base);
		ang = mix(base, sa, brushed);
	}
	// the roar's wave: the hairs lift and shiver as its front passes
	float lift = 0.0;
	vec2 wd = vec2(0.0);
	if (wave_r >= 0.0) {
		float dd = distance(p, wave_at);
		lift = exp(-pow((dd - wave_r) / 26.0, 2.0)) * wave_k;
		wd = normalize(p - wave_at + vec2(1e-3)) * lift * 3.0;
		ang = mix(ang, atan(p.y - wave_at.y, p.x - wave_at.x), lift * 0.6);
	}
	// the fur, turned so its hairs lie at ang. (12.12, «the stroke a smear»: turning the picture by an angle that
	// changes from point to point twists it — a swirl of smeared hairs. Now the fur is sampled at fixed turns, 16
	// round, and the two nearest the lie are blended: the hairs straight, only their way changing)
	float breath = sin(t * 1.57 + p.y * 0.02) * 0.004;
	vec2 pp = p + wd;
	float k = ang / (6.2831853 / 16.0);
	float k0 = floor(k);
	float fk = k - k0;
	vec3 t0 = texture(fur, rot(pp, HAIR - k0 * 6.2831853 / 16.0) / scale + vec2(breath, 0.0)).rgb;
	vec3 t1 = texture(fur, rot(pp, HAIR - (k0 + 1.0) * 6.2831853 / 16.0) / scale + vec2(breath, 0.0)).rgb;
	vec3 tx = mix(t0, t1, smoothstep(0.0, 1.0, fk));
	float hair = dot(tx, vec3(0.3, 0.5, 0.2));
	float h = smoothstep(0.03, 0.42, hair);
	// tawny: dark at the roots, sandy, pale gold where hairs catch light
	vec3 col = mix(vec3(0.16, 0.08, 0.03), vec3(0.66, 0.42, 0.19), h);
	col = mix(col, vec3(0.98, 0.82, 0.52), smoothstep(0.42, 0.85, hair) * 0.75);
	// the pelt: lighter down its middle, darker toward the edges; patches of tone
	vec2 r = (p - c) / c;
	col *= 0.78 + 0.32 * (1.0 - smoothstep(0.2, 1.1, length(r * vec2(0.85, 1.0))));
	col *= 0.88 + 0.24 * fbm(vec3(p * 0.008, seed + 3.0));
	// sheen: hairs lying across the light shine (a soft band that moves as the lie turns)
	vec2 hd = vec2(cos(ang), sin(ang));
	float sheen = pow(abs(dot(hd, normalize(vec2(-light.y, light.x)))), 6.0);
	col += vec3(0.5, 0.36, 0.18) * sheen * h * 0.35;
	// stroked: with the grain flatter and brighter, against it darker, the roots showing
	col *= 1.0 + brushed * 0.1 * with_ * (0.5 + 0.8 * h);
	// the wave: bristling — the roots show darker, the tips flash
	col = mix(col, col * 0.7 + vec3(0.6, 0.42, 0.2) * h * 0.6, lift);
	col *= 1.0 - 0.3 * settle;
	// a touch darker overall at the top, under the figures
	col *= 0.85 + 0.15 * smoothstep(0.0, 0.5, UV.y);
	COLOR = vec4(col, 1.0);
}
