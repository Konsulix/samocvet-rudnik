// (9.12) What Yaga's gaze burnt on the panel (CardYaga), over its slate, under its words: where a word burnt away,
// a charred patch — black at its heart with a grain of soot, a brown singed rim, its edge ragged; embers smouldering
// in cracks across it, cooling; and the track its white-hot point burnt as it moved, a thin singed line.
shader_type canvas_item;
uniform vec2 area = vec2(300.0, 200.0);
uniform vec4 rects[8];        // the burnt words: xy, wh (the panel's points)
uniform vec2 rk[8];           // their char (0..1), their embers (0..1)
uniform int nr = 0;
uniform vec4 trail[96];       // the track: xy, its radius, its strength
uniform float th[96];         // and how hot it still is
uniform int nt = 0;
uniform vec4 cbox[12];        // (the track in runs of 8: the box each run can reach)
uniform float now = 0.0;
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.1);

float yh(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 65536);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 65535u) / 65535.0;
}
float yn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(yh(i), yh(i + vec2(1.0, 0.0)), f.x), mix(yh(i + vec2(0.0, 1.0)), yh(i + vec2(1.0, 1.0)), f.x), f.y);
}
float ybox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * area;
	// (9.12, lighter: most of the panel is far from anything burnt — there nothing is worked out but a distance or two.
	// Each skip is exact: `rag` moves an edge by at most 6 pt, so what is further than that gets nothing)
	float rag = 0.0;
	bool has_rag = false;
	float burn = 0.0;    // how charred (0 untouched .. 1 black)
	float glow = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= nr) break;
		vec2 c = rects[i].xy + rects[i].zw * 0.5;
		float d0 = ybox(p - c, rects[i].zw * 0.5 + vec2(5.0, 3.0), 6.0);
		if (d0 > 12.1) continue;
		if (!has_rag) {
			rag = (yn(p * 0.18) - 0.5) * 9.0 + (yn(p * 0.6) - 0.5) * 3.0;
			has_rag = true;
		}
		float d = d0 + rag;
		float b = (1.0 - smoothstep(-8.0, 6.0, d)) * rk[i].x;
		burn = max(burn, b);
		// embers in cracks across the char, cooling (only inside it, and only while it is hot)
		if (d < 0.0 && rk[i].y > 0.0) {
			float cr = abs(yn(p * 0.11 + float(i) * 3.1) - 0.5) + (yn(p * 0.5) - 0.5) * 0.05;
			float crack = 1.0 - smoothstep(0.0, 0.035, cr);
			float inner = 1.0 - smoothstep(-10.0, 0.0, d);
			// (while hot the char glows dull red through, the cracks bright)
			glow = max(glow, (crack * 0.9 + 0.25 * inner * (0.6 + 0.4 * yn(p * 0.25 + now * 0.7))) * inner * rk[i].y);
		}
	}
	// the track: one line through its points (a run of separate dots was a string of beads); a gap where it jumped
	for (int c = 0; c < 12; c++) {
		if (c * 8 >= nt) break;
		vec4 bx = cbox[c];
		if (p.x < bx.x || p.y < bx.y || p.x > bx.z || p.y > bx.w) continue;
		for (int k8 = 0; k8 < 8; k8++) {
		int i = c * 8 + k8;
		if (i >= nt) break;
		vec2 a = trail[i].xy;
		vec2 b = i + 1 < nt ? trail[i + 1].xy : a;
		if (distance(a, b) > 14.0) b = a;
		vec2 ab = b - a;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d0 = length(p - a - ab * h) - trail[i].z;
		if (d0 > 4.3) continue;
		if (!has_rag) {
			rag = (yn(p * 0.18) - 0.5) * 9.0 + (yn(p * 0.6) - 0.5) * 3.0;
			has_rag = true;
		}
		float s = mix(trail[i].w, i + 1 < nt ? trail[i + 1].w : trail[i].w, h);
		float hot = mix(th[i], i + 1 < nt ? th[i + 1] : th[i], h);
		float d = d0 + rag * 0.2;
		burn = max(burn, (1.0 - smoothstep(-1.5, 3.0, d)) * s * 0.8);
		glow = max(glow, (1.0 - smoothstep(-1.0, 1.5, d + trail[i].z * 0.45)) * hot);
	}
	}
	if (burn <= 0.0 && glow <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		float grain = yn(p * 1.7) * 0.6 + yn(p * 4.3) * 0.4;
		vec3 soot = mix(vec3(0.012, 0.008, 0.006), vec3(0.06, 0.04, 0.03), grain);
		vec3 singe = vec3(0.24, 0.12, 0.05) * (0.7 + 0.5 * grain);
		vec3 c = mix(singe, soot, smoothstep(0.25, 0.75, burn));
		float a = smoothstep(0.0, 0.35, burn) * 0.92;
		float f = 0.75 + 0.25 * sin(now * 11.0 + p.x * 0.3);
		c = mix(c, ember * 1.5 * f, glow * 0.9);
		a = max(a, glow * 0.9);
		COLOR = vec4(c, a);
	}
}
