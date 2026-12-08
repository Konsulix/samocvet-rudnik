// The triceratops's head of resin (SpecBeastFx._resin_head, Thaw, 8.12): the amber it shakes off its skull gathers
// over the bone into the living head — clear amber lit from inside, pale gold at its thin rim, deep cognac where it is
// thick, the bone dark in it — roars on the call (thrust forward, swelling, trembling) and slumps off it: sags from the
// top down, runs out in strings and is gone. All of it a number of the thaw's clock: run back, it gathers again out of
// its runs and flies apart into the spray.
//   form 0 → 1: its points fly in from round it, each in its own time (in blobs), and its skin closes
//   roar 0..1, melt 0 → 1
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_front, shadows_disabled;

uniform float form = 0.0;
uniform float roar = 0.0;
uniform float melt = 0.0;
uniform float t = 0.0;
uniform vec3 c = vec3(0.0);           // the skull's middle
uniform float size = 1.0;
uniform vec3 axis = vec3(0.0, 0.0, 1.0);   // back of the head to the nose
uniform vec3 down = vec3(0.0, -1.0, 0.0);
uniform float seed = 0.0;
// (dark in number: amber that stays amber under the studio's tone curve)
uniform vec3 deep = vec3(0.16, 0.034, 0.002);
uniform vec3 pale = vec3(0.66, 0.24, 0.018);

varying float v_k;       // how far it has come in (0..1)
varying float v_run;     // how far it has run down off the head
varying vec3 v_p;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 p = VERTEX;
	vec3 q = (p - c) / size;
	vec3 up = -down;
	// gathering: in blobs (the noise of where it is, coarse), each blob in its own time
	float blob = vn(q * 3.1 + seed);
	float a = blob * 0.55;
	float k = smoothstep(a, a + 0.45, form);
	float ke = k * k * (3.0 - 2.0 * k);
	vec3 from = c + (p - c) * 1.85 + (vec3(vn(q * 2.3 + 7.0), vn(q * 2.3 + 13.0), vn(q * 2.3 + 19.0)) - 0.5) * size * 0.9;
	p = mix(from, p, ke);
	// it breathes while it stands; the roar thrusts it forward, up, swollen, trembling
	float stand = k * (1.0 - melt);
	p = c + (p - c) * (1.0 + 0.025 * sin(t * 3.1) * stand + 0.08 * roar);
	p += axis * size * 0.12 * roar + up * size * 0.05 * roar;
	p += (vec3(sin(t * 47.0 + q.y * 9.0), sin(t * 53.0 + q.z * 7.0), sin(t * 41.0 + q.x * 8.0))) * size * 0.006 * roar;
	// the slump: the top sinks first, every part of it runs down by its own way; strings hang out of it below
	float hgt = clamp(dot(q, up) * 0.9 + 0.5, 0.0, 1.0);
	float lane = vn(vec3(q.x * 6.0, 0.0, q.z * 6.0) + seed * 1.3);
	float m = clamp(melt * (1.2 + 0.4 * lane) - (1.0 - hgt) * 0.35, 0.0, 1.0);
	float string = pow(lane, 3.0);
	float run = m * m * (0.3 + 0.45 * hgt + 0.8 * string);
	p += down * size * run;
	// (it thins as it runs: drawn in to its lane)
	vec3 hz = (p - c) - up * dot(p - c, up);
	p -= hz * 0.35 * m * (0.4 + string);
	v_k = k;
	v_run = run;
	v_p = q;
	VERTEX = p;
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	// (the skull's winding is the other way round: the side drawn is the one turned to the eye — its normal too)
	if (dot(nv, VIEW) < 0.0) nv = -nv;
	vec3 vw = normalize(VIEW);
	float nd = clamp(dot(nv, vw), 0.0, 1.0);
	float rim = 1.0 - nd;
	// its skin closing: where it has not yet come in, it is not there (by a finer noise, a bright wet edge on it)
	float edge_n = vn(v_p * 9.0 + seed) * 0.5 + vn(v_p * 21.0) * 0.5;
	float there = smoothstep(edge_n * 0.6 + 0.2, edge_n * 0.6 + 0.35, v_k);
	float fringe = there * (1.0 - smoothstep(edge_n * 0.6 + 0.35, edge_n * 0.6 + 0.6, v_k));
	// and gone as it runs off: the long runs break into beads, then nothing
	float gone = smoothstep(0.15, 0.7, v_run + edge_n * 0.35);
	gone = max(gone, smoothstep(0.8, 1.0, melt));
	float vis = there * (1.0 - gone);
	if (vis < 0.01) discard;
	// amber by its depth: through the middle of the head thick (cognac), at its rim thin (pale gold); lit from inside
	float thick = mix(1.0, 0.2, pow(rim, 0.8));
	vec3 body = mix(pale, deep, smoothstep(0.15, 0.95, thick));
	// it runs: streaks going down its skin, and fine bubbles held in it
	float flow = vn(vec3(v_p.x * 7.0, v_p.y * 2.0 + t * 0.9, v_p.z * 7.0) + seed);
	float bub = smoothstep(0.86, 0.9, vn(v_p * 38.0 + seed * 2.0));
	float glow = 0.9 + 0.25 * flow + 0.6 * roar;
	// (unshaded, as its spray: lit by the studio it took the sky and went to cream) its own light, from the upper
	// left: the form in it — lit faces pale gold, turned ones deep cognac, its rim lit through from behind
	vec3 L = normalize(vec3(-0.45, 0.75, 0.5));
	float lam = max(dot(nv, L), 0.0);
	float shade = 0.12 + 0.88 * lam;
	vec3 col = mix(deep, pale, clamp(shade * (0.75 + 0.35 * flow), 0.0, 1.0)) * glow;
	col += pale * pow(rim, 3.0) * 0.55;
	col += pale * fringe * 0.7 + pale * bub * 0.35 * nd;
	float spec = pow(max(dot(reflect(-vw, nv), L), 0.0), 60.0);
	col += vec3(1.0, 0.85, 0.55) * spec * 1.3;
	ALBEDO = col;
	// see-through in its middle (the bone dark in it), dense at its rim
	ALPHA = clamp((0.4 + 0.5 * pow(rim, 1.4) + 0.15 * roar) * vis + fringe * 0.25 + spec * 0.5, 0.0, 1.0);
}
