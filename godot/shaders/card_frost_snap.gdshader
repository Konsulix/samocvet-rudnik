shader_type canvas_item;
// (11.12) The frost bloom's freeze over its card (CardFrost): at the start of each of its cycles a crackling front runs out
// from the stone over the whole card in a moment — a jagged white edge, a burst of cold light behind it, fine cracks
// left in its wake. The stone's window frosts white as it passes and clears again; the brass of the frame is left under
// a rime that holds while the frost holds and thaws with it. Laid over the whole card (its rounded outline).
render_mode blend_mix;

uniform vec2 card = vec2(360.0, 700.0);
uniform float frame_in = 7.0;    // the brass frame: this far in from the card's edge (Reveal.CARD_PAD)
uniform float frame_r = 19.5;    // the card's corner (Reveal.CARD_R)
uniform float win_r = 15.0;      // the stone's window's corners
uniform float info_y = 500.0;    // the info panel's top: the window's glass is above it
uniform vec2 at = vec2(180.0, 200.0);  // the stone, where the front starts
uniform float snap_t = 99.0;     // seconds since the freeze began (large: long since — all of the card passed)
uniform float rime = 0.0;        // the rime on the brass, 0..1 (the frost's growth, its thaw)
// (11.12) where the frost runs out from: the thaw's drops, frozen one by one, and the stone — x, y, the moment it starts
// (s after the freeze began), 1 for a drop (a patch of rime blooms round it and stays a while)
uniform vec4 src[17];
uniform int n_src = 0;
// (13.12) the freeze long over (every front past the whole card, the blooms gone, the window cleared, the light out):
// only the rime on the brass is left, and only it is drawn — the fronts' 17 sources, 3 noises each, cost the GPU
// ~2.4 ms a frame over the whole card for nothing (CardFrost sets it; the picture is the same)
uniform bool settled = false;
const float SPEED = 290.0;       // the front, points a second (11.12: at 760 it was gone before it was seen)

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 2.1) * 0.15; }
float sd_win(vec2 p, vec2 card_sz, float inset, float r) {
	vec2 q = abs(p - card_sz * 0.5) - (card_sz * 0.5 - inset) + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
// cell edges of a jittered grid: the cracks the front leaves
float cracks(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 31.7));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
vec4 over(vec4 dst, vec3 c, float a) {
	float na = a + dst.a * (1.0 - a);
	return vec4((c * a + dst.rgb * dst.a * (1.0 - a)) / max(na, 1e-4), na);
}

void fragment() {
	vec2 p = UV * card;
	vec2 cq = abs(p - card * 0.5) - card * 0.5 + frame_r;
	float e = -(length(max(cq, 0.0)) + min(max(cq.x, cq.y), 0.0) - frame_r);
	float inside = smoothstep(0.5, 1.5, e);
	if (inside <= 0.0) discard;
	float sw = sd_win(p, card, frame_in, win_r);
	float brass = smoothstep(-0.9, 0.3, sw) * smoothstep(1.0, 2.0, e);
	if (settled) {
		if (brass <= 0.0 || rime <= 0.0) discard;
		float rg0 = fbm(p / 6.0);
		float grain0 = step(0.55, hash(floor(p / 1.6))) * 0.5;
		float edge0 = 1.0 - smoothstep(0.0, frame_in * 1.6, e);
		float ra = brass * rime * clamp(0.2 + 0.55 * smoothstep(0.35, 0.75, rg0) + grain0 * rg0 + edge0 * 0.3, 0.0, 0.9);
		float tw0 = step(0.93, hash(floor(p / 3.0) + 9.0)) * pow(max(sin(TIME * 2.0 + hash(floor(p / 3.0)) * 50.0), 0.0), 20.0);
		vec4 o0 = over(vec4(0.0), vec3(0.86, 0.94, 1.0), ra);
		o0 = over(o0, vec3(1.0), tw0 * ra * 1.2);
		COLOR = vec4(o0.rgb, o0.a * inside);
	} else {
	float glass = (1.0 - smoothstep(-0.9, 0.3, sw)) * (1.0 - smoothstep(info_y - 8.0, info_y, p.y));
	// the front: jagged rings out from every source, merging (the nearest ahead wins)
	float front = 1e5;
	vec2 dir = vec2(1.0, 0.0);
	float bloom = 0.0;
	for (int i = 0; i < n_src; i++) {
		vec4 sr = src[i];
		float st = snap_t - sr.z;
		if (st <= 0.0) continue;
		vec2 dv = p - sr.xy;
		float dl = length(dv);
		vec2 di = dv / max(dl, 1e-3);
		float jag = noise(di * 3.0 + 4.0 + sr.x * 0.1) * 26.0 + noise(di * 11.0 + 1.0) * 10.0 + noise(di * 37.0) * 4.0;
		float f = dl - (st * SPEED - jag * smoothstep(0.0, 0.4, st));
		if (f < front) { front = f; dir = di; }
		// round a frozen drop a patch of rime blooms out, and stays while the ferns grow in
		if (sr.w > 0.5) {
			float rr = 42.0 * smoothstep(0.0, 1.4, st) * (0.75 + 0.5 * noise(di * 4.0 + sr.y * 0.1));
			float keep = 1.0 - smoothstep(4.0, 7.0, st);
			bloom = max(bloom, (1.0 - smoothstep(rr * 0.45, rr, dl)) * keep);
		}
	}
	if (n_src == 0) front = -1e4;   // (no freeze yet since the card opened: all of it long since passed)
	float passed = 1.0 - smoothstep(-14.0, 0.0, front);
	float age = max(-front, 0.0) / SPEED;        // how long since the front passed here
	float live = 1.0 - smoothstep(2.2, 3.2, snap_t);
	vec4 o = vec4(0.0);
	// the rime left on the brass: grains of hoar, denser at the frame's outer edge and its corners
	float rg = fbm(p / 6.0);
	float grain = step(0.55, hash(floor(p / 1.6))) * 0.5;
	float edge = 1.0 - smoothstep(0.0, frame_in * 1.6, e);
	float rime_a = brass * passed * rime * clamp(0.2 + 0.55 * smoothstep(0.35, 0.75, rg) + grain * rg + edge * 0.3, 0.0, 0.9);
	// (twinkling here and there)
	float tw = step(0.93, hash(floor(p / 3.0) + 9.0)) * pow(max(sin(TIME * 2.0 + hash(floor(p / 3.0)) * 50.0), 0.0), 20.0);
	o = over(o, vec3(0.86, 0.94, 1.0), rime_a);
	o = over(o, vec3(1.0), tw * rime_a * 1.2);
	// the window's glass frosts white as the front passes, and clears again, from its middle out
	// (heavier at the window's edges, the stone's middle barely misted; it clears from the middle out)
	float rim_w = 1.0 - smoothstep(0.0, 150.0, -sw);
	// (a mist all over read grey: it is rime, in flowers and patches, and soon gone)
	float clear_at = 0.5 + 1.6 * rim_w + 0.6 * fbm(p / 40.0);
	float flowers = smoothstep(0.3, 0.8, fbm(p / 6.5)) * 0.75 + smoothstep(0.5, 0.9, fbm(p / 2.6 + 5.0)) * 0.45;
	float fog = glass * passed * (1.0 - smoothstep(clear_at - 0.3, clear_at, age)) * (0.02 + 0.3 * rim_w * rim_w) * flowers;
	o = over(o, vec3(0.88, 0.95, 1.0), clamp(fog, 0.0, 0.5));
	// the rime blooming round the frozen drops: feathery flowers, denser near the drop
	float fl2 = smoothstep(0.3, 0.75, fbm(p / 4.5 + 3.0)) * 0.7 + smoothstep(0.55, 0.85, fbm(p / 1.8)) * 0.5;
	o = over(o, vec3(0.9, 0.96, 1.0), clamp(bloom * fl2 * 0.5, 0.0, 0.5) * inside);
	// fine cracks just behind the front, gone as soon as it is past
	float ck = 1.0 - smoothstep(0.0, 0.035, cracks(p / 34.0 + dir * 0.3));
	float crack_a = ck * passed * clamp(1.0 - age / 0.18, 0.0, 1.0) * 0.3 * live;
	o = over(o, vec3(0.92, 0.97, 1.0), crack_a);
	// a burst of cold light behind the front
	float burst = passed * exp(-max(-front, 0.0) / 70.0) * live * 0.3;
	o = over(o, vec3(0.75, 0.9, 1.0), burst);
	// the front's own edge: white, crackling
	float line = exp(-abs(front) / 2.5) * live * (0.6 + 0.4 * noise(dir * 60.0 + snap_t * 9.0));
	o = over(o, vec3(0.95, 0.99, 1.0), clamp(line, 0.0, 1.0));
	COLOR = vec4(o.rgb, o.a * inside);
	}
}
