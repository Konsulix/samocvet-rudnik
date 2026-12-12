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
// (12.12, the user: «a two-sided sequin») the nap's side, per point of the panel: 0 lying down (sand), 1 brushed up
// against it (the dark side, the mane's chestnut) — drawn by the finger, kept
uniform sampler2D nap : filter_linear, repeat_disable;
uniform vec2 nap_px = vec2(3.0);
// (12.12) its mood: stroked with the grain the fur warms (it purrs); vexed, it darkens and its coat twitches
uniform float warm = 0.0;
uniform float twitch = 0.0;
uniform float vex = 0.0;
// the stars of Leo hidden in the fur: xy where (points), z how lit (0..1), w found; the lines joining them; `leo`
// how far the lines are drawn, `leo_flash` the golden roar
uniform vec4 stars[9];
uniform vec4 lines[10];
uniform float leo = 0.0;
uniform float leo_flash = 0.0;
// the claws' rips: xy..zw the line (points); rips2: width, how open (it heals), seed, bow
uniform vec4 rips[8];
uniform vec4 rips2[8];
uniform int rip_n = 0;
// the words' boxes (points): the stars and their lines fade under them
uniform vec4 words[16];
uniform int word_n = 0;

float seg_d(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0));
}
uniform vec2 wave_at = vec2(-999.0);
uniform float wave_r = -1.0;
uniform float wave_k = 0.0;
uniform float settle = 0.0;           // lying down
uniform float seed = 0.0;
uniform vec2 light = vec2(-0.55, -0.83);

const float HAIR = 2.3387;            // 134°: how the hairs lie in the picture

vec2 rot(vec2 v, float a) { float c = cos(a), s = sin(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }

// the fur with its hairs lying at `ang` (y down). (12.12, «the stroke a smear»: turning the picture by an angle that
// changes from point to point twists it into a swirl; sampled at fixed turns, 16 round, the two nearest blended)
vec3 fur_at(vec2 pp, float ang, float breath) {
	float k = ang / (6.2831853 / 16.0);
	float k0 = floor(k);
	vec3 t0 = texture(fur, rot(pp, HAIR - k0 * 6.2831853 / 16.0) / scale + vec2(breath, 0.0)).rgb;
	vec3 t1 = texture(fur, rot(pp, HAIR - (k0 + 1.0) * 6.2831853 / 16.0) / scale + vec2(breath, 0.0)).rgb;
	return mix(t0, t1, smoothstep(0.0, 1.0, k - k0));
}

void fragment() {
	vec2 p = UV * size;
	vec2 c = size * 0.5;
	float t = TIME;
	// the lie of the coat: down from the top, fanning out to the sides, with whorls and drifts
	float base = 1.5708 + (p.x - c.x) / size.x * 0.55 + (fbm(vec3(p * 0.006, seed)) - 0.5) * 0.35;
	// the nap: which side shows here (a soft edge where the finger passed)
	// (12.12, «a sausage»: read wobbled, so its outline is never a pen's line)
	vec2 wob = vec2(fbm(vec3(p * 0.07, seed + 11.0)), fbm(vec3(p * 0.07, seed + 13.0))) - 0.5;
	float side = texture(nap, (p + wob * 14.0) / (vec2(textureSize(nap, 0)) * nap_px)).r;
	// the roar's wave: the hairs lift and shiver as its front passes
	float lift = 0.0;
	vec2 wd = vec2(0.0);
	float wang = 0.0;
	if (wave_r >= 0.0) {
		float dd = distance(p, wave_at);
		lift = exp(-pow((dd - wave_r) / 26.0, 2.0)) * wave_k;
		wd = normalize(p - wave_at + vec2(1e-3)) * lift * 3.0;
		wang = lift * 0.6;
	}
	float breath = sin(t * 1.57 + p.y * 0.02) * 0.004;
	// a twitch of its coat: a shiver running across the skin
	wd += vec2(sin(p.y * 0.35 + t * 55.0), cos(p.x * 0.3 + t * 47.0)) * twitch * 2.2;
	vec2 pp = p + wd;
	// both sides of the fur: lying down (sand) and brushed up (the dark side), its hairs the other way round
	// (12.12, «not clear it is fur»: it moves) a breeze through it: gusts drifting across the pelt, the hairs swaying
	// as one passes, a ripple of sheen running with it
	vec2 wdir = normalize(vec2(1.0, 0.35));
	float gust = fbm(vec3(p * 0.012 - wdir * t * 0.9, seed + 21.0));
	float rip = sin(dot(p, wdir) * 0.05 - t * 2.2 + gust * 4.0);
	float wind = (gust - 0.5) * 1.0 + rip * 0.18 * smoothstep(0.35, 0.7, gust);
	float angA = base + wind + wang * sin(atan(p.y - wave_at.y, p.x - wave_at.x) - base);
	float angB = angA - wind * 0.5 + 3.14159 + (fbm(vec3(p * 0.03, seed + 2.0)) - 0.5) * 0.6;
	float hA = dot(fur_at(pp, angA, breath), vec3(0.3, 0.5, 0.2));
	float hB = dot(fur_at(pp + 37.0, angB, breath), vec3(0.3, 0.5, 0.2));
	// (12.12, «a sausage»: a hard line round the stroke. At the edge of a patch of turned fur its hairs reach over
	// the other side: a sand hair rooted just upstream lies over the dark, a dark hair rooted just past it lies back
	// over the sand — the edge is the hairs' own, combed along the lie)
	vec2 bd = vec2(cos(base), sin(base));
	vec2 sz = vec2(textureSize(nap, 0)) * nap_px;
	vec2 pw = p + wob * 10.0;
	float rA = 16.0 * smoothstep(0.04, 0.4, hA);
	float rB = 16.0 * smoothstep(0.04, 0.4, hB);
	float under = smoothstep(0.4, 0.6, side);
	float sandOver = 1.0 - smoothstep(0.4, 0.6, texture(nap, (pw - bd * rA) / sz).r);
	float darkOver = smoothstep(0.4, 0.6, texture(nap, (pw + bd * rB) / sz).r);
	// which shows: the dark where it is (or reaches) and no sand hair lies over it — or the dark hair is the brighter
	float sd = max(under, darkOver) * (1.0 - sandOver * step(hB, hA * 1.1));
	float tuft = fbm(vec3(p * 0.11, seed + 17.0));
	sd = clamp(sd + (tuft - 0.5) * 0.25 * under * (1.0 - under) * 4.0, 0.0, 1.0);
	float hair = mix(hA, hB, sd);
	float h = smoothstep(0.03, 0.42, hair);
	float ang = mix(angA, angB, step(0.5, sd));
	// tawny: dark at the roots, sandy, pale gold where hairs catch light
	float hh = smoothstep(0.03, 0.42, hA);
	vec3 col = mix(vec3(0.16, 0.08, 0.03), vec3(0.66, 0.42, 0.19), hh);
	col = mix(col, vec3(0.98, 0.82, 0.52), smoothstep(0.42, 0.85, hA) * 0.75);
	// the other side: the under-fur — deep chestnut, almost black, the tips a dull bronze
	vec3 dark = mix(vec3(0.05, 0.02, 0.01), vec3(0.46, 0.21, 0.08), smoothstep(0.02, 0.4, hB));
	dark = mix(dark, vec3(0.78, 0.5, 0.22), smoothstep(0.38, 0.8, hB) * 0.7);
	col = mix(col, dark, sd);
	// the gust's sheen: hairs lifted by it catch the light
	col *= 1.0 + (0.16 * rip * smoothstep(0.4, 0.75, gust) + (gust - 0.5) * 0.26) * (0.4 + 0.8 * h);
	// the pelt: lighter down its middle, darker toward the edges; patches of tone
	vec2 r = (p - c) / c;
	col *= 0.78 + 0.32 * (1.0 - smoothstep(0.2, 1.1, length(r * vec2(0.85, 1.0))));
	col *= 0.88 + 0.24 * fbm(vec3(p * 0.008, seed + 3.0));
	// sheen: hairs lying across the light shine (a soft band that moves as the lie turns)
	vec2 hd = vec2(cos(ang), sin(ang));
	float sheen = pow(abs(dot(hd, normalize(vec2(-light.y, light.x)))), 6.0);
	col += vec3(0.5, 0.36, 0.18) * sheen * h * 0.35;
	// the wave: bristling — the roots show darker, the tips flash
	col = mix(col, col * 0.7 + vec3(0.6, 0.42, 0.2) * h * 0.6, lift);
	col *= 1.0 - 0.3 * settle;
	// a touch darker overall at the top, under the figures
	col *= 0.85 + 0.15 * smoothstep(0.0, 0.5, UV.y);
	// the claws' rips: the pelt torn open along a bowed line, widest a third of the way, to the dark hide; the
	// fur at the lips pulled up and ragged hair by hair, a shadow along the lower lip
	for (int i = 0; i < 8; i++) {
		if (i >= rip_n) break;
		vec2 a = rips[i].xy, b = rips[i].zw;
		vec2 ab = b - a;
		float L = length(ab);
		if (L < 1.0 || rips2[i].y <= 0.0) continue;
		vec2 dir = ab / L;
		vec2 nrm = vec2(-dir.y, dir.x);
		float u = clamp(dot(p - a, dir) / L, 0.0, 1.0);
		float bowo = sin(u * 3.14159) * rips2[i].w;
		float sdist = dot(p - a, nrm) - bowo;
		float along = dot(p - a, dir);
		if (along < -6.0 || along > L + 6.0) continue;
		float prof = pow(sin(clamp(u, 0.0, 1.0) * 3.14159), 0.55) * (1.0 - 0.35 * u);
		float rag = (fbm(vec3(along * 0.18, sdist * 0.08, rips2[i].z)) - 0.5) * 5.0 + (hair - 0.25) * 6.0;
		float w = rips2[i].x * prof * rips2[i].y;
		float edge = abs(sdist) - w - rag * 0.6 * prof;
		// inside: the hide, raw — dark, a ruddy brown at the lips, darker in its depth
		float inside = 1.0 - smoothstep(-0.6, 0.6, edge);
		vec3 hide = mix(vec3(0.03, 0.012, 0.008), vec3(0.32, 0.1, 0.05), smoothstep(-w * 0.9, 0.0, edge));
		hide *= 0.8 + 0.4 * fbm(vec3(p * 0.4, rips2[i].z));
		// the lips: fur torn and lifted, paler at its broken tips; the lower lip's shadow
		float lip = (1.0 - smoothstep(0.0, 5.0, edge)) * step(0.0, edge);
		col = mix(col, col * 1.5 + vec3(0.2, 0.13, 0.05) * h, lip * 0.8 * prof);
		col *= 1.0 - (1.0 - smoothstep(0.0, 5.0, edge)) * step(0.0, edge) * step(0.0, sdist) * 0.45 * prof;
		col = mix(col, hide, inside * prof);
	}
	// calm: a warm glow in the coat, breathing slowly
	col *= 1.0 + warm * (0.18 + 0.08 * sin(t * 2.5));
	col += vec3(0.25, 0.13, 0.03) * warm * 0.35 * (0.5 + h);
	// vexed: darker, ruddier, the shade gathering at the edges
	col *= 1.0 - vex * 0.25 * smoothstep(0.2, 1.0, length(r));
	col = mix(col, col * vec3(1.15, 0.85, 0.75), vex * 0.4);
	// the stars of Leo: each lit star a point of gold-white with a soft cross, twinkling; the lines joining them
	vec3 gold = vec3(1.0, 0.82, 0.45);
	float txt = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= word_n) break;
		vec2 q0 = words[i].xy - 5.0, q1 = words[i].zw + 5.0;
		vec2 dd2 = max(max(q0 - p, p - q1), 0.0);
		txt = max(txt, 1.0 - smoothstep(0.0, 6.0, length(dd2)));
	}
	float sk = 1.0 - 0.88 * txt;
	for (int i = 0; i < 9; i++) {
		if (stars[i].w < 0.5) continue;
		vec2 dv = p - stars[i].xy;
		float dd = length(dv);
		float tw = 0.75 + 0.25 * sin(t * 3.1 + float(i) * 1.7);
		float core = exp(-dd * dd / 3.0);
		float halo = exp(-dd / 7.0) * 0.45;
		float cross_ = (exp(-abs(dv.x) * 1.6) * exp(-abs(dv.y) / 9.0) + exp(-abs(dv.y) * 1.6) * exp(-abs(dv.x) / 9.0)) * 0.4;
		col += gold * (core * 1.6 + halo + cross_) * stars[i].z * tw * (1.0 + 2.0 * leo_flash) * sk;
	}
	if (leo > 0.0) {
		for (int i = 0; i < 10; i++) {
			// drawn one after another
			float k = clamp(leo * 10.0 - float(i), 0.0, 1.0);
			if (k <= 0.0) continue;
			vec2 a = lines[i].xy;
			vec2 b = mix(a, lines[i].zw, k);
			float dd = seg_d(p, a, b);
			col += gold * (exp(-dd * dd / 0.9) * 0.7 + exp(-dd / 4.0) * 0.18) * (1.0 + leo_flash) * sk;
		}
		// the golden roar: the whole coat flushed gold
		col += vec3(0.5, 0.35, 0.1) * leo_flash * 0.5 * h;
	}
	COLOR = vec4(col, 1.0);
}
