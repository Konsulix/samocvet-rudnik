// (9.12) The fireflies' night on the card (CardFlies, the swarm's): the lights that are lit now — the ones out on the
// card and the brightest of the skull's own — each a point, a reach and a strength (all in the card's points)
uniform vec4 lights[16];       // xy, its reach (pt; < 0: the skull's own — no lantern drawn, it has its own), how lit (0..)
uniform int nl = 0;
uniform vec3 ff_col : source_color = vec3(0.72, 1.0, 0.3);

// how much of the fireflies' light falls on a card point (0..)
float ff_lit(vec2 p) {
	float l = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= nl) break;
		vec4 q = lights[i];
		if (q.w <= 0.001) continue;
		vec2 d = (p - q.xy) / abs(q.z);
		float dd = dot(d, d);
		if (dd > 9.0) continue;
		// a hot little core and a wide soft spill
		l += q.w * (exp(-dd * 2.2) + 0.35 * exp(-dd * 0.45));
	}
	return l;
}

// the lanterns themselves, of the ones out on the card: a small hot core, a halo and a wide faint bloom (their own halo is light
// added in their 3D layer — a clear layer drops it)
float ff_lamp(vec2 p) {
	float l = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= nl) break;
		vec4 q = lights[i];
		if (q.z <= 0.0 || q.w <= 0.001) continue;
		float dd = dot(p - q.xy, p - q.xy);
		if (dd > 1600.0) continue;
		// (10.12: a hard bright point and a tight halo read as a ball on its tail — the light spreads now, as it
		// would in night air: a small hot core, a wider halo, a faint wide bloom)
		l += q.w * (exp(-dd / 4.0) * 0.9 + exp(-dd / 45.0) * 0.6 + exp(-dd / 260.0) * 0.32);
	}
	return l;
}
