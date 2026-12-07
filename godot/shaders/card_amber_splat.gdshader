// The triceratops shakes the molten amber off (CardAmber, 7.12): gobs of resin thrown from the stone land all over its
// card — the frame, the panel, the glass before the stone — and hang there: a blot with a few droplets round it and a
// drip growing down from it. What is under one is seen through it, tinted and bent. In flight a gob is drawn out along
// its way (its `tail`); going home, a thread runs from it to the stone, draws tight, and takes it.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 area = vec2(350.0, 600.0);
uniform int n = 0;
uniform vec4 blob_a[14];      // x, y, radius, seed
uniform vec4 blob_b[14];      // its tail's end x, y; its drip's length; its thread 0..1
uniform vec2 src = vec2(0.0); // the stone
uniform vec3 tone = vec3(1.0, 0.56, 0.14);

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * area;
	float d = 1e5;
	float th = 0.0;
	for (int i = 0; i < n; i++) {
		vec4 a = blob_a[i];
		vec4 b = blob_b[i];
		float r = a.z;
		if (r <= 0.0) continue;
		vec2 pa = p - a.xy;
		vec2 ba = b.xy - a.xy;
		float fly = smoothstep(0.0, 6.0, length(ba));
		float hh = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
		float ang = atan(pa.y, pa.x);
		// (a blot's ragged edge; in flight it is a smooth gob)
		// (7.12: ragged, they were maple leaves stuck on the card — a drop on glass is round)
		float wob = 1.0 + (0.07 * sin(ang * 2.0 + a.w) + 0.04 * sin(ang * 3.0 + a.w * 2.3)) * (1.0 - fly);
		float db = length(pa - ba * hh) - r * mix(wob, 0.28, hh);
		// its drip: down from it, thinning, a bead at its end
		float dl = b.z;
		if (dl > 1.0) {
			float sx = sin(a.w * 3.7) * r * 0.3;
			float hy = clamp(pa.y / dl, 0.0, 1.0);
			float dd = length(vec2(pa.x - sx, pa.y - hy * dl)) - r * mix(0.4, 0.16, hy);
			float bead = length(pa - vec2(sx, dl)) - r * 0.27;
			db = smin(db, min(dd, bead), r * 0.35);
		} else if (dl < -1.0) {
			// (below 0: the wet track it leaves above it as it slides down the glass, thinning away)
			float hy = clamp(pa.y / dl, 0.0, 1.0);
			float tx = sin(hy * 5.0 + a.w) * r * 0.12 * hy;
			float dd = length(vec2(pa.x - tx, pa.y - hy * dl)) - r * mix(0.5, 0.05, hy);
			db = smin(db, dd, r * 0.4);
		}
		// droplets thrown round it as it struck
		for (int k = 0; k < 2; k++) {
			float fk = float(k) + a.w;
			vec2 o = vec2(cos(fk * 2.4), sin(fk * 2.4)) * r * (1.45 + 0.55 * fract(fk * 0.618));
			float ds = length(pa - o) - r * (0.07 + 0.08 * fract(fk * 1.37)) * (1.0 - fly);
			db = min(db, ds + fly * 99.0);
		}
		d = smin(d, db, 5.0);
		th = max(th, b.w * (1.0 - smoothstep(0.5, 1.5, seg(p, a.xy, src))));
	}
	float m = 1.0 - smoothstep(-0.8, 0.8, d);
	float al = max(m, th * 0.9);
	if (al <= 0.003) discard;
	float h = smoothstep(0.5, -7.0, d);
	// its skin's slope (thick in the middle, falling to its edge): what it does to the light through it
	vec2 g = vec2(dFdx(h), dFdy(h));
	vec2 px = vec2(length(vec2(dFdx(SCREEN_UV.x), dFdy(SCREEN_UV.x))), length(vec2(dFdx(SCREEN_UV.y), dFdy(SCREEN_UV.y))))
		/ max(vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))), vec2(1e-5));
	vec2 gp = g / max(vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))), vec2(1e-5));
	vec3 under = texture(screen, SCREEN_UV - gp * 34.0 * px).rgb;
	// (clear resin with a little light of its own in it: over the card's dark it read as dried blood; laid on flat
	// and bright, as paint) a domed drop: thin and clear at its edge, deep in its middle, lit from the upper left
	vec2 gd = vec2(dFdx(d), dFdy(d)) / max(vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))), vec2(1e-5));
	float slope = smoothstep(-11.0, 0.0, d);
	vec3 nrm = normalize(vec3(gd * slope * 1.5, 1.0));
	vec3 lamp = normalize(vec3(-0.5, -0.62, 0.6));
	float lit = dot(nrm, lamp);
	vec3 col = under * mix(vec3(1.0), tone * vec3(1.15, 0.95, 0.7), clamp(0.3 + h * 0.6, 0.0, 1.0));
	col += tone * vec3(0.9, 0.5, 0.12) * (0.07 + 0.3 * h) * (0.55 + 0.75 * lit);
	// the light gathered at its far edge (down and right, through the drop), its near edge in its own shade
	col += tone * vec3(1.0, 0.75, 0.3) * 0.55 * smoothstep(0.25, 0.75, -dot(nrm.xy, lamp.xy)) * slope * m;
	col *= 1.0 - 0.3 * smoothstep(0.3, 0.8, dot(nrm.xy, lamp.xy)) * slope * m;
	// the lamp in its skin: a small hard glint up and to the left of its middle, a soft one round it
	float spec = pow(max(dot(nrm, normalize(lamp + vec3(0.0, 0.0, 1.0))), 0.0), 90.0);
	col += vec3(1.0, 0.97, 0.88) * (spec * 1.3 + pow(max(lit, 0.0), 14.0) * 0.22) * m;
	col = mix(tone * vec3(0.95, 0.8, 0.5), col, m);
	COLOR = vec4(col, al);
}
