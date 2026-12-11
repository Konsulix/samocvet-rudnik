// The triceratops's molten amber on its card (CardAmber, 7.12): drops of it — thrown onto the glass before the stone
// by the shake, fallen onto the panel and running down it. Each is a lens of clear resin, the same gold as the beads
// that fall off the skull: pale where it is thin, amber in its depth, lit from inside (it lies before a dark room);
// what is behind it is drawn in and bent in it; the lamp's light gathers in a crescent on its far side, a hard glint
// on its near one. In flight a drop is drawn out along its way (its `tail`); landed on the glass it has a ring of
// fine spray round it (`splash` 0 → 1 as it flies out and sticks); as it creeps down it leaves a wet track above it,
// thinning away.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 area = vec2(350.0, 600.0);
uniform int n = 0;
uniform vec4 blob_a[16];       // x, y, radius, seed
uniform vec4 blob_b[16];       // its tail's end x, y; its track (below 0: that long above it); its spray 0..1
uniform vec3 tone = vec3(1.0, 0.6, 0.14);
// (11.12) water, not resin: the frost bloom's thaw (CardFrost) runs down the card in clear drops
uniform float water = 0.0;

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

void fragment() {
	vec2 p = UV * area;
	float d = 1e5;
	// (water) the drop nearest: how frozen it is (blob_b.w, in water mode), and where its middle is
	float nb = 1e5;
	float fz = 0.0;
	vec2 npa = vec2(0.0);
	float nr = 1.0;
	for (int i = 0; i < n; i++) {
		vec4 a = blob_a[i];
		vec4 b = blob_b[i];
		float r = a.z;
		if (r <= 0.0) continue;
		vec2 pa = p - a.xy;
		vec2 ba = b.xy - a.xy;
		float reach = r * 3.2 + abs(b.z) + length(ba);
		if (dot(pa, pa) > reach * reach) continue;
		float fly = smoothstep(0.0, 6.0, length(ba));
		float hh = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
		float ang = atan(pa.y, pa.x);
		// (a drop on glass is all but round: a little heavier below)
		float wob = 1.0 + (0.05 * sin(ang * 2.0 + a.w) + 0.03 * sin(ang * 3.0 + a.w * 2.3) + 0.07 * max(sin(ang), 0.0)) * (1.0 - fly);
		float db = length(pa - ba * hh) - r * mix(wob, 0.22, hh);
		if (b.z < -1.0) {
			// the wet track it leaves above it: thinning, wandering a little, broken into beads at its end
			float hy = clamp(pa.y / b.z, 0.0, 1.0);
			float tx = sin(hy * 4.0 + a.w) * r * 0.16 * hy;
			float bead = 0.75 + 0.25 * sin(hy * abs(b.z) * 0.5 + a.w);
			float dd = length(vec2(pa.x - tx, pa.y - hy * b.z)) - r * mix(0.5, mix(0.07, 0.22, water), sqrt(hy)) * bead;
			db = smin(db, dd, r * 0.45);
		}
		if (water > 0.5) {
			if (db < nb) { nb = db; fz = b.w; npa = pa; nr = r; }
		} else if (b.w > 0.0 && fly < 0.5) {
			// the spray of its landing: fine drops flown out all round it, stuck where they came to
			for (int k = 0; k < 7; k++) {
				float fk = float(k) * 0.897 + a.w;
				float dist = r * (1.15 + (0.5 + 1.2 * fract(fk * 0.618)) * b.w);
				vec2 o = vec2(cos(fk * 2.4), sin(fk * 2.4)) * dist;
				db = min(db, length(pa - o) - r * (0.05 + 0.09 * fract(fk * 1.37)));
			}
		}
		d = smin(d, db, 4.0);
	}
	float m = 1.0 - smoothstep(-0.7, 0.7, d);
	if (m <= 0.003) discard;
	// a drop's section: steep at its edge, all but flat on top
	float t = clamp(-d / 11.0, 0.0, 1.0);
	float h = sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0));
	vec2 pt = max(vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))), vec2(1e-5));
	vec2 gd = vec2(dFdx(d), dFdy(d)) / pt;
	float gl = length(gd);
	gd = gl > 1e-4 ? gd / gl : vec2(0.0);
	float sl = (1.0 - t) / max(h, 0.16);
	vec3 nrm = normalize(vec3(gd * sl, 1.0));
	// through it: what is behind, drawn in towards its middle and bent hard at its edge
	vec2 px = vec2(length(vec2(dFdx(SCREEN_UV.x), dFdy(SCREEN_UV.x))), length(vec2(dFdx(SCREEN_UV.y), dFdy(SCREEN_UV.y)))) / pt;
	vec3 under = texture(screen, SCREEN_UV - gd * sl * 8.0 * px).rgb;
	// resin by its depth: pale gold where thin, amber where thick; and its own light (the beads' gold)
	vec3 tint = mix(mix(vec3(1.0, 0.93, 0.72), vec3(1.0, 0.72, 0.28), h), mix(vec3(0.97, 0.99, 1.0), vec3(0.86, 0.94, 1.0), h), water);
	vec3 col = under * tint * mix(0.8, 0.95, water) + tone * (0.14 + 0.42 * h);
	// lit from the upper left: its near edge in its own shade (a fine dark line), the light gathered in a crescent
	// inside its far edge, a hard glint of the lamp near the lit side
	vec2 lamp = normalize(vec2(-0.55, -0.83));
	float side = dot(gd, lamp);
	float edge = (1.0 - t) * (1.0 - t);
	col *= 1.0 - 0.4 * smoothstep(0.1, 0.9, side) * edge;
	col *= 1.0 - 0.3 * pow(max(1.0 - t, 0.0), 6.0);
	col += mix(vec3(1.0, 0.86, 0.5), vec3(0.8, 0.92, 1.0), water) * 0.7 * smoothstep(0.15, 0.95, -side) * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.3, 0.8, t));
	float spec = pow(max(dot(nrm, normalize(vec3(lamp * 0.62, 0.78))), 0.0), 140.0);
	col += vec3(1.0, 0.98, 0.92) * spec * 1.5;
	// water: a pale rim where its edge bends the light, so a clear drop reads on the dark card
	col += vec3(0.7, 0.85, 1.0) * water * 0.35 * pow(max(1.0 - t, 0.0), 3.0) * smoothstep(0.0, 0.1, t);
	if (fz > 0.0) {
		// (11.12) frozen: the drop goes milky from its rim in, a six-armed star of frost in it, the rim bright with rime
		float rr = length(npa) / max(nr, 1e-3);
		float ang = atan(npa.y, npa.x);
		float arms = pow(abs(cos(ang * 3.0)), 14.0) * (1.0 - smoothstep(0.1, 0.95, rr));
		float twig = pow(abs(cos(ang * 9.0)), 20.0) * smoothstep(0.35, 0.6, rr) * (1.0 - smoothstep(0.7, 0.95, rr)) * 0.6;
		float milk = smoothstep(1.0 - fz * 1.2, 1.15 - fz, rr) * 0.35 + fz * 0.12;
		col = mix(col, vec3(0.82, 0.9, 0.98), clamp(milk, 0.0, 0.45));
		col += vec3(0.85, 0.95, 1.0) * (max(arms, twig) * 0.7 + smoothstep(0.8, 1.0, rr) * 0.25) * fz;
	}
	COLOR = vec4(col, m);
}
