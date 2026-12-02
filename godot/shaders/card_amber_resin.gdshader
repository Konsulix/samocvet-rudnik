// The triceratops's amber running out over its card's panel (CardAmber): a thick layer of resin over the slate and its
// words. It comes down from under the stone's window in tongues (`cover` 0..1), a swollen lip at its front; what is
// under it is seen through it — tinted honey, bent by its thickness, and carried a little by its slow flow (`flow_t`
// runs only while it is liquid: set, everything stays where the resin left it). Bubbles ride in it; lamps shine in
// its skin. A finger leaves a furrow in it (`trail`), that closes; a rap on the stone sends a web of fine cracks
// through it for a moment (`knock`).
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 area = vec2(340.0, 200.0);
uniform float corner = 18.0;        // the panel's top corners
uniform float cover = 0.0;
uniform float liquid = 0.0;
uniform float flow_t = 0.0;
uniform float now = 0.0;
uniform float seed = 0.0;
uniform vec3 knock = vec3(0.0, 0.0, 99.0);     // where, and seconds since
uniform vec4 trail[16];                         // x, y, seconds since (below 0: none)
uniform vec3 tone = vec3(1.0, 0.66, 0.2);

float h21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// how thick the resin lies at p (0 none .. 1 its full depth)
float thick(vec2 p) {
	// its front: lower in some places than others — tongues — and creeping
	float n = vn(vec2(p.x / 46.0 + seed, 0.3 + flow_t * 0.05)) * 0.7 + vn(vec2(p.x / 17.0 + seed * 3.0, 1.7)) * 0.3;
	float front = cover * (area.y * 1.12) * (0.74 + 0.4 * n) - 6.0;
	float h = smoothstep(0.0, 30.0, front - p.y);
	// a finger's furrows
	for (int i = 0; i < 16; i++) {
		if (trail[i].z < 0.0) continue;
		float d = length(p - trail[i].xy);
		h *= 1.0 - 0.85 * exp(-d * d / 120.0) * (1.0 - smoothstep(0.0, 3.2, trail[i].z));
	}
	return h;
}

void fragment() {
	vec2 p = UV * area;
	float h = thick(p);
	// the panel's rounded top corners
	vec2 cq = vec2(min(p.x, area.x - p.x), p.y);
	if (cq.x < corner && cq.y < corner && length(cq - vec2(corner)) > corner) h = 0.0;
	if (h <= 0.002) discard;
	// its skin's slope, and what that does to the light through it
	float e = 1.5;
	vec2 g = vec2(thick(p + vec2(e, 0.0)) - thick(p - vec2(e, 0.0)), thick(p + vec2(0.0, e)) - thick(p - vec2(0.0, e))) / (2.0 * e);
	// (slow swells over its surface, alive while it runs)
	float sw = vn(p / 26.0 + vec2(flow_t * 0.25, -flow_t * 0.18)) - 0.5;
	g += vec2(dFdx(sw), dFdy(sw)) * 0.5 * h;
	vec2 drift = vec2(sin(p.y / 23.0 + flow_t * 0.7 + seed), cos(p.x / 31.0 - flow_t * 0.5)) * 3.2 * h;
	vec2 off;
	// (in screen pixels: the rect's own points to the screen's — by how UV moves across it)
	vec2 px = vec2(length(vec2(dFdx(SCREEN_UV.x), dFdy(SCREEN_UV.x))), length(vec2(dFdx(SCREEN_UV.y), dFdy(SCREEN_UV.y))))
		/ max(vec2(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))), vec2(1e-5));
	off = (-g * 90.0 + drift) * px;
	vec3 under = texture(screen, SCREEN_UV + off).rgb;
	// honey: it swallows blue first, then green; thick, it glows a little of itself
	vec3 col = under * mix(vec3(1.0), tone * vec3(1.15, 1.1, 0.95), clamp(h * 0.85, 0.0, 1.0));
	col += tone * vec3(0.5, 0.3, 0.08) * h * (0.3 + 0.12 * liquid);
	// flow lines in it, and a bubble here and there riding with it
	float lines = vn(vec2(p.x / 60.0 + seed, p.y / 7.0 - flow_t * 0.3));
	col += tone * 0.06 * smoothstep(0.6, 0.9, lines) * h;
	vec2 bc = p / 34.0 + vec2(seed, -flow_t * 0.07);
	vec2 bi = floor(bc);
	vec2 bf = fract(bc) - (0.25 + 0.5 * vec2(h21(bi), h21(bi + 9.1)));
	float br = 0.045 + 0.06 * h21(bi + 3.3);
	float bd = length(bf);
	if (h21(bi + 7.7) > 0.62) {
		col += vec3(1.0, 0.9, 0.7) * (smoothstep(br, br * 0.8, bd) * 0.12 + (1.0 - smoothstep(0.0, 0.012, abs(bd - br))) * 0.35) * h;
		col += vec3(1.0) * (1.0 - smoothstep(0.0, br * 0.3, length(bf + vec2(br * 0.4)))) * 0.5 * h;
	}
	// its skin: a lamp from the upper left in the slopes that face it; a soft sheen wandering over the flat of it
	vec3 nrm = normalize(vec3(-g * 26.0, 1.0));
	float spec = pow(max(dot(nrm, normalize(vec3(-0.45, -0.6, 0.66))), 0.0), 46.0);
	col += vec3(1.0, 0.95, 0.82) * spec * 0.9;
	float sheen = smoothstep(0.62, 0.9, vn(p / 55.0 + vec2(now * 0.03 + flow_t * 0.1, seed))) * 0.07 * h;
	col += vec3(1.0, 0.9, 0.7) * sheen;
	// the lip of its front throws a little shade ahead of it, and is darker just inside (the thick edge)
	col *= 1.0 - 0.22 * smoothstep(0.0, 0.2, h) * (1.0 - smoothstep(0.2, 0.55, h));
	// a rap on the stone: fine cracks flash through it, out from where it was struck
	if (knock.z < 1.4) {
		float kr = length(p - knock.xy);
		float reach = knock.z * 620.0;
		vec2 kc = p / 15.0 + seed;
		vec2 ki = floor(kc);
		vec2 kf = fract(kc);
		float d1 = 9.0;
		float d2 = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 gg = vec2(float(x), float(y));
				float d = length(gg + vec2(h21(ki + gg), h21(ki + gg + 17.3)) - kf);
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
			}
		}
		float web = (1.0 - smoothstep(0.0, 0.05, d2 - d1)) * step(kr, reach) * exp(-kr / 170.0) * (1.0 - smoothstep(0.2, 1.4, knock.z));
		col += vec3(1.0, 0.93, 0.75) * web * 0.8 * h;
	}
	COLOR = vec4(col, smoothstep(0.0, 0.06, h));
}
