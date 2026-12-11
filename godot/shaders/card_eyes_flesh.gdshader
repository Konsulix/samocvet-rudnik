shader_type canvas_item;
// (11.12) The watching eyes' card (CardEyes): the flesh the eye clusters grow in. Over the whole card (after a
// BackBufferCopy: it reads the card under it). `mask` — where the flesh is (R: 0..1, drawn by CardEyes on the CPU, a
// texel 3 pt, mipmapped: its blurred levels say how near the flesh is); round it the card's own material is torn — the
// brass (or slate) under the edge dragged outward and curled up into a lip, lit along its top, shadowed toward the
// flesh; inside, dark red wet tissue, veins, a slow pulse; out from the flesh, over the info panel's slate, cracks
// (by the reference the user chose: art/card_eyes_ref — the frame grown through with eyes, the slate cracked).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D mask : filter_linear_mipmap;
uniform vec2 card = vec2(360.0, 640.0);
uniform vec4 panel = vec4(0.0, 400.0, 360.0, 640.0);   // the info panel: x0, y0, x1, y1
uniform float crack_k = 0.0;     // how far the cracks have run, 0..1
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
	vec2 p = UV * card;
	vec2 muv = UV;
	// the flesh's edge, ragged
	float m = texture(mask, muv).r;
	float rag = (fbm(p * 0.09) - 0.5) * 0.5 + (vn(p * 0.35) - 0.5) * 0.18;
	float f = m + rag * smoothstep(0.0, 0.35, m) * (1.0 - smoothstep(0.65, 1.0, m));
	// how near the flesh is (blurred mask)
	float near = textureLod(mask, muv, 3.0).r;
	vec4 outc = vec4(0.0);
	// the flesh's gradient: which way is out
	vec2 tx = 1.0 / vec2(textureSize(mask, 0));
	float gx = textureLod(mask, muv + vec2(tx.x, 0.0), 1.0).r - textureLod(mask, muv - vec2(tx.x, 0.0), 1.0).r;
	float gy = textureLod(mask, muv + vec2(0.0, tx.y), 1.0).r - textureLod(mask, muv - vec2(0.0, tx.y), 1.0).r;
	vec2 gr = vec2(gx, gy);
	vec2 outward = length(gr) > 0.0001 ? -normalize(gr) : vec2(0.0);
	// the torn lip of the card's material: a band just outside the flesh, the card under it dragged outward and
	// raised — lit along its outer crest, dark where it folds into the flesh
	float lip = smoothstep(0.08, 0.24, f) * (1.0 - smoothstep(0.42, 0.5, f));
	if (lip > 0.001) {
		float across = clamp((f - 0.08) / 0.42, 0.0, 1.0);     // 0 outer edge .. 1 at the flesh
		// (the material that was nearer the flesh, pushed out here)
		vec3 under = textureLod(screen_tex, SCREEN_UV - outward * across * 7.0 * pt_px * SCREEN_PIXEL_SIZE, 0.0).rgb;
		float crest = sin(across * 3.14159);
		vec3 c = under * (0.7 + 1.1 * crest) + vec3(0.35, 0.22, 0.1) * pow(crest, 5.0);
		c *= mix(1.0, 0.25, smoothstep(0.55, 1.0, across));
		// rusted, burnt red at its torn edge
		c = mix(c, vec3(0.35, 0.08, 0.04), smoothstep(0.7, 1.0, across) * 0.6);
		outc = vec4(c, lip);
	}
	// the shadow the raised lip throws outward over the card
	float sh = smoothstep(0.02, 0.16, f) * (1.0 - smoothstep(0.14, 0.2, f)) * 0.5;
	if (outc.a < 0.01 && sh > 0.001) outc = vec4(0.0, 0.0, 0.0, sh);
	// the flesh: dark red, wet, veined, heaving a little
	float fl = smoothstep(0.44, 0.52, f);
	if (fl > 0.001) {
		float depth = smoothstep(0.5, 1.0, f);
		vec2 wp = p + vec2(0.0, pulse * 1.5);
		vec3 c = mix(vec3(0.2, 0.025, 0.025), vec3(0.06, 0.008, 0.01), depth);
		c *= 0.7 + 0.6 * fbm(wp * 0.16);
		// veins: dark, branching, and a few livid ones
		float v1 = 1.0 - smoothstep(0.0, 0.06, abs(fbm(wp * 0.07 + 3.1) - 0.5));
		float v2 = 1.0 - smoothstep(0.0, 0.04, abs(fbm(wp * 0.14 + 9.7) - 0.5));
		c = mix(c, vec3(0.05, 0.0, 0.01), v1 * 0.7);
		c = mix(c, vec3(0.42, 0.05, 0.04), v2 * 0.4 * (1.0 - depth));
		// wet: small bright glints that drift with the heave
		float wet = pow(fbm(wp * 0.5 + t * 0.05), 6.0) * 6.0;
		c += vec3(0.9, 0.6, 0.5) * wet * 0.35;
		// warm light from the burning irises in it
		c += vec3(0.5, 0.12, 0.02) * near * 0.25;
		outc = mix(outc, vec4(c, 1.0), fl);
	}
	// cracks across the info panel's slate, running out from the flesh
	if (outc.a < 0.5 && crack_k > 0.0 && p.x > panel.x + 4.0 && p.x < panel.z - 4.0 && p.y > panel.y + 4.0 && p.y < panel.w - 4.0) {
		float reach = smoothstep(0.0, 0.05 + 0.25 * (1.0 - crack_k), textureLod(mask, muv, 5.0).r * 2.0 * crack_k);
		if (reach > 0.01) {
			vec2 cp = p / 38.0 + vec2(vn(p * 0.05), vn(p * 0.05 + 4.0)) * 0.8;
			float e = cell_edge(cp);
			float w = 0.035 + 0.03 * vn(p * 0.2);
			float line = (1.0 - smoothstep(w * 0.4, w, e)) * reach;
			// only some of the edges: a crack, not a grid
			line *= step(0.6, vn(floor(cp * 1.0) * 1.7 + floor(cp.yx * 1.3)));
			if (line > 0.01) {
				vec3 c = mix(vec3(0.02, 0.01, 0.01), vec3(0.45, 0.06, 0.02), (1.0 - smoothstep(0.0, w * 0.4, e)) * 0.6);
				outc = mix(outc, vec4(c, 1.0), line * 0.9);
				// a pale chipped edge beside it
			} else {
				float chip = (1.0 - smoothstep(w, w * 2.2, e)) * reach * step(0.6, vn(floor(cp) * 1.7 + floor(cp.yx * 1.3)));
				if (chip > 0.01) outc = mix(outc, vec4(vec3(0.55, 0.52, 0.48), 1.0), chip * 0.18);
			}
		}
	}
	COLOR = outc;
}
