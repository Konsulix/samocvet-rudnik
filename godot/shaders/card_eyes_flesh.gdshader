shader_type canvas_item;
// (11.12) The watching eyes' card (CardEyes): the flesh the eye clusters grow in. Over the whole card (after a
// BackBufferCopy: it reads the card under it). `mask` — where the flesh is (R: 0..1, drawn by CardEyes on the CPU, a
// texel 3 pt, mipmapped: its blurred levels say how near the flesh is); round it the card's own material is torn — the
// brass (or slate) under the edge dragged outward and curled up into a lip, lit along its top, shadowed toward the
// flesh; inside, dark red wet tissue, veins, a slow pulse; out from the flesh, over the info panel's slate, cracks
// (by the reference the user chose: art/card_eyes_ref — the frame grown through with eyes, the slate cracked).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
// (black till CardEyes gives it one: white by default, the whole card flashed with flesh as it opened — the user)
uniform sampler2D mask : filter_linear_mipmap, hint_default_black;
uniform vec2 card = vec2(360.0, 640.0);
// (the rect, and the mask, reach this far out past the card: the flesh bulges a little past its edge, as the eyes do)
uniform float pad = 8.0;
uniform vec4 panel = vec4(0.0, 400.0, 360.0, 640.0);   // the info panel: x0, y0, x1, y1
uniform vec3 glow_col = vec3(1.0, 0.35, 0.05);   // the irises' light
// the cracks over the slate: segments (a, b), each its own time to appear and width; drawn as breaks into plates
uniform int nseg = 0;
uniform vec4 seg[64];
uniform vec2 segt[64];
uniform float t = 0.0;
uniform float pulse = 0.0;       // the flesh's slow heave
uniform float pt_px = 1.0;       // screen pixels a card point

float h21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 2.1) * 0.15;
}
// the cells' edges, for cracks: 0 on an edge
float cell_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 pt = o + vec2(h21(i + o), h21(i + o + 19.7)) * 0.9;
			float d = length(f - pt);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 p = UV * (card + 2.0 * pad) - pad;
	vec2 muv = UV;
	// (13.12) nothing near: the flesh's blurred mask is empty here and no crack can reach (they lie on the panel's
	// slate) — the card shows through untouched. Most of the card is so; the full work below ran in every pixel of
	// three card-sized copies (the eyes' card cost the GPU 13–17 ms a frame on a desktop)
	float far = textureLod(mask, muv, 5.0).r;
	bool on_panel = nseg > 0 && p.x > panel.x - 16.0 && p.x < panel.z + 16.0 && p.y > panel.y - 16.0 && p.y < panel.w + 16.0;
	if (far < 0.0005 && !on_panel) {
		COLOR = vec4(0.0);
	} else {
	// the flesh's edge, ragged
	float m = texture(mask, muv).r;
	float rag = (fbm(p * 0.09) - 0.5) * 0.5 + (vn(p * 0.35) - 0.5) * 0.18;
	float f = m + rag * smoothstep(0.0, 0.35, m) * (1.0 - smoothstep(0.65, 1.0, m));
	// out past the card's own rounded edge it bulges only a few points, raggedly
	vec2 hq = abs(p - card * 0.5) - (card * 0.5 - vec2(19.5));
	float out_d = length(max(hq, vec2(0.0))) + min(max(hq.x, hq.y), 0.0) - 19.5;
	f -= smoothstep(1.0, 6.5 + 3.0 * vn(p * 0.2), out_d);
	// how near the flesh is (its mask blurred): near and far
	float near = textureLod(mask, muv, 3.0).r;
	vec4 outc = vec4(0.0);
	vec2 tx = 1.0 / vec2(textureSize(mask, 0));
	float gx = textureLod(mask, muv + vec2(tx.x, 0.0), 1.0).r - textureLod(mask, muv - vec2(tx.x, 0.0), 1.0).r;
	float gy = textureLod(mask, muv + vec2(0.0, tx.y), 1.0).r - textureLod(mask, muv - vec2(0.0, tx.y), 1.0).r;
	vec2 gr = vec2(gx, gy);
	vec2 outward = length(gr) > 0.0001 ? -normalize(gr) : vec2(0.0);
	vec3 L = normalize(vec3(-0.45, -0.6, 0.66));

	// the cracks: the slate broken into plates — a dark gap, a pale chipped edge on one side, the other side's plate a
	// little raised (lit), a soft shadow down from it
	float gap = 0.0;
	float chip = 0.0;
	float lift = 0.0;
	for (int i = 0; i < (on_panel ? nseg : 0); i++) {
		vec4 sg = seg[i];
		float k = clamp((t - segt[i].x) / 0.18, 0.0, 1.0);
		if (k <= 0.0) continue;
		vec2 a = sg.xy;
		vec2 b = mix(sg.xy, sg.zw, k);
		vec2 ab = b - a;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		vec2 dv = p - (a + ab * h);
		float d = length(dv);
		// (far from it: no noise can bring it near — w ≤ 1.3 its width, the wobble ±0.25 of that)
		if (d > segt[i].y * 1.3 * 1.25 + 6.5) continue;
		float w = segt[i].y * (0.7 + 0.6 * vn(p * 0.5));
		d += (vn(p * 0.8 + float(i)) - 0.5) * w * 0.5;
		if (d > w + 6.0) continue;
		float side = sign(ab.x * dv.y - ab.y * dv.x);
		gap = max(gap, 1.0 - smoothstep(w * 0.25, w * 0.35 + 0.5, d));
		chip = max(chip, (1.0 - smoothstep(w * 0.4, w + 1.2, d)) * step(0.0, side) * smoothstep(w * 0.25, w * 0.4, d));
		lift = max(lift, (1.0 - smoothstep(w, w + 7.0, d)) * step(side, 0.0) * smoothstep(w * 0.3, w * 0.45, d));
	}
	if (gap + chip + lift > 0.001) {
		vec3 under = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
		vec4 c = vec4(under * 1.3 + vec3(0.05), lift * 0.8);
		c = mix(c, vec4(mix(under, vec3(0.6, 0.58, 0.54), 0.45), 1.0), chip * 0.85);
		c = mix(c, vec4(under * 0.22 + glow_col * 0.06 * near, 1.0), gap);
		outc = c;
	}

	// brass grown through: knotted cords of the frame's metal reaching out from the flesh over the card, thinning as
	// they go; across the flesh too, between the eyes
	float reach = smoothstep(0.12, 0.5, near) * smoothstep(0.02, 0.2, far);
	// (on the card only: off it they hung in the air as gold scribbles)
	reach *= 1.0 - smoothstep(-6.0, -1.0, out_d);
	if (reach > 0.01) {
		vec2 wp = p * 0.026 + vec2(fbm(p * 0.018), fbm(p * 0.018 + 5.0)) * 1.6;
		float n1 = fbm(wp) - 0.5;
		float n2 = fbm(wp * 1.7 + 11.0) - 0.5;
		float w1 = (0.012 + 0.04 * reach);
		float w2 = (0.012 + 0.02 * reach);
		float c1 = 1.0 - smoothstep(w1 * 0.6, w1, abs(n1));
		float c2 = (1.0 - smoothstep(w2 * 0.6, w2, abs(n2))) * smoothstep(0.6, 0.9, reach);
		float cord = max(c1, c2) * reach;
		// (not on the flesh's open ground far from it — only where the flesh is near, or over it)
		if (cord > 0.01) {
			float nn = (c1 >= c2) ? n1 : n2;
			float across = clamp(nn / ((c1 >= c2) ? w1 : w2), -1.0, 1.0);   // -1..1 over the cord
			// (its round side: the normal leans across the cord, the way the noise climbs)
			vec2 g = vec2(dFdx(nn), dFdy(nn));
			vec2 gd = length(g) > 0.000001 ? normalize(g) : vec2(0.0, 1.0);
			vec3 cn = normalize(vec3(gd * across * 0.95, 0.5));
			float lit = clamp(0.35 + 0.8 * dot(cn, L), 0.0, 1.4);
			vec3 bc = mix(vec3(0.1, 0.06, 0.025), vec3(0.72, 0.52, 0.26), lit * 0.7);
			bc *= 0.8 + 0.4 * vn(p * 0.6);
			bc += vec3(1.0, 0.85, 0.55) * pow(clamp(1.0 - abs(across + 0.45) * 2.5, 0.0, 1.0), 4.0) * 0.35;
			bc += glow_col * 0.25 * near;
			// a dark shadow just below the cord
			outc = mix(outc, vec4(bc, 1.0), cord);
		}
	}

	// the torn lip of the card's material round the flesh: the card under it dragged outward and raised — lit along
	// its crest, dark where it folds into the flesh
	float lip = smoothstep(0.08, 0.24, f) * (1.0 - smoothstep(0.42, 0.5, f));
	if (lip > 0.001) {
		float across = clamp((f - 0.08) / 0.42, 0.0, 1.0);
		vec3 under = textureLod(screen_tex, SCREEN_UV - outward * across * 7.0 * pt_px * SCREEN_PIXEL_SIZE, 0.0).rgb;
		float crest = sin(across * 3.14159);
		vec3 c = under * (0.7 + 1.1 * crest) + vec3(0.35, 0.22, 0.1) * pow(crest, 5.0);
		c = mix(c, vec3(0.62, 0.45, 0.22) * (0.5 + crest), 0.35);
		c *= mix(1.0, 0.2, smoothstep(0.55, 1.0, across));
		c += glow_col * 0.2 * near;
		outc = mix(outc, vec4(c, 1.0), lip);
	}
	// the shadow the raised lip throws outward
	float sh = smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.1, 0.18, f)) * 0.55;
	if (sh > 0.001) outc = mix(outc, vec4(0.0, 0.0, 0.0, max(outc.a, sh)), sh * (1.0 - outc.a));
	// the flesh: near black, a deep maroon in its folds, wet, heaving a little
	float fl = smoothstep(0.44, 0.52, f);
	if (fl > 0.001) {
		float depth = smoothstep(0.5, 1.0, f);
		vec2 wp = p + vec2(0.0, pulse * 1.5);
		vec3 c = mix(vec3(0.11, 0.015, 0.015), vec3(0.035, 0.004, 0.006), depth);
		c *= 0.65 + 0.7 * fbm(wp * 0.16);
		float v2 = 1.0 - smoothstep(0.0, 0.04, abs(fbm(wp * 0.14 + 9.7) - 0.5));
		c = mix(c, vec3(0.3, 0.03, 0.03), v2 * 0.35 * (1.0 - depth));
		float wet = pow(fbm(wp * 0.5 + t * 0.05), 6.0) * 6.0;
		c += vec3(0.9, 0.55, 0.45) * wet * 0.25;
		// the irises' warm light on it
		c += glow_col * 0.18 * near;
		// brass strands across it too, under the eyes
		vec2 sp = p * 0.04 + vec2(fbm(p * 0.03), fbm(p * 0.03 + 3.0));
		float sn = fbm(sp) - 0.5;
		float st = 1.0 - smoothstep(0.02, 0.035, abs(sn));
		vec3 sc = mix(vec3(0.2, 0.12, 0.05), vec3(0.7, 0.52, 0.27), clamp(0.5 - sn / 0.035 * 0.5, 0.0, 1.0));
		c = mix(c, sc, st * 0.85);
		outc = mix(outc, vec4(c, 1.0), fl);
	}
	COLOR = outc;
	}
}
