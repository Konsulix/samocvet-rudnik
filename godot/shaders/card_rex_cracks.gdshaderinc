// The cracks the tyrannosaur's bite sends out over the panel's slate (CardRex): its pieces come as straight runs
// (sa: a.xy, b.xy; sb: how much of the run the front has reached 0..1, its width, seconds since it was last hot), and
// here they are a break in stone — ragged edges, wider and narrower as they go, the lava in them white-hot down the
// middle and flowing, cooling through orange to a dull red; then a dark split with a shadowed lip, that closes.
// Two passes (as card_lava's): the crack itself, and its light, added.
uniform vec2 area = vec2(340.0, 200.0);
uniform int n = 0;
uniform vec4 sa[48];
uniform vec4 sb[48];
uniform float now = 0.0;
uniform float cool_k = 0.26;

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

vec3 heat_col(float t) {
	vec3 col = mix(vec3(0.2, 0.012, 0.004), vec3(0.75, 0.07, 0.008), smoothstep(0.0, 0.3, t));
	col = mix(col, vec3(1.0, 0.36, 0.03), smoothstep(0.28, 0.6, t));
	col = mix(col, vec3(1.0, 0.86, 0.5), smoothstep(0.68, 1.0, t));
	return col;
}

// x: signed distance to the nearest crack's edge (below 0 inside it), y: how far in (0 its edge .. 1 its middle),
// z: that crack's heat, w: seconds since it was hot; `glow`: the light of all of them here
vec4 cracks(vec2 p, out float glow) {
	// (the slate breaks unevenly: the edges wander, in big steps and small)
	vec2 q = p + (vec2(vn(p / 9.0), vn(p / 9.0 + 7.3)) - 0.5) * 5.0 + (vec2(vn(p / 2.6 + 3.1), vn(p / 2.6 + 11.7)) - 0.5) * 1.8;
	float best = 1e5;
	float in_k = 0.0;
	float heat = 0.0;
	float age = 99.0;
	glow = 0.0;
	for (int i = 0; i < 48; i++) {
		if (i >= n) break;
		float reach = sb[i].x;
		if (reach <= 0.0) continue;
		vec2 a = sa[i].xy;
		vec2 b = mix(a, sa[i].zw, reach);
		vec2 ab = b - a;
		float t = clamp(dot(q - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d = length(q - a - ab * t);
		// (wider and narrower along it)
		float w = sb[i].y * (0.7 + 0.6 * vn(vec2(float(i) * 3.7, t * 4.0)));
		float sd = d - w * 0.5;
		float h = exp(-sb[i].z * cool_k);
		glow += h * exp(-max(sd, 0.0) / 7.0);
		if (sd < best) {
			best = sd;
			in_k = clamp(1.0 - d / max(w * 0.5, 0.01), 0.0, 1.0);
			heat = h;
			age = sb[i].z;
		}
	}
	return vec4(best, in_k, heat, age);
}
