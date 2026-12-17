shader_type spatial;
render_mode unshaded, cull_back;
// (17.12) Calcite's crystals (scripts/specimen/calcite.gd): each a convex solid of flat faces whose planes this shader
// knows (calcite.gd unit_planes: 0 the dogtooth scalenohedron, 1 the cleavage rhomb, 2 the nailhead). Inside, the eye's
// ray is bent in and traced through that solid: growth zones parallel to the faces, a phantom, a milky foot under a
// clear tip, cleavage sheets catching a rainbow, veils; at the far faces the studio bent through them and the far
// edges — doubled, as calcite doubles everything seen through it (the two rays: o and e). Solid: what is behind is
// never seen sharp through it (a stone, not a bottle).
// CUSTOM0: the point in the unit solid, w its kind; CUSTOM1 the frame's rotation; COLOR: seed, kind/8, light
// (smaller paler), exposure (contact shading); UV.y its size

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 body = vec3(0.9, 0.5, 0.15);
uniform vec3 core = vec3(0.5, 0.15, 0.02);
uniform float clear = 0.0;    // Iceland spar: water-clear
uniform float milky = 0.2;    // how milky the whole stone
uniform float zoned = 0.0;
uniform float phantom = 0.0;
uniform float clouds = 0.0;
uniform float ink = 0.0;
uniform float chlorite = 0.0;
uniform float film = 0.0;     // a rainbow film on the faces (irid 0.55, aurora 1)
uniform float rust = 0.0;     // limonite at the foot
uniform float exposure = 0.95;

const float K_ALT = 0.8;
const float LOW = 0.55;
const float RH = 0.7027;
const float RC = 0.7115;
const float NAIL_TOP = 0.55;
const float NAIL_LOW = 1.4;
const float NAIL_T = 0.4942;

varying vec4 cell;
varying flat vec3 east;
varying flat vec3 up;
varying flat vec3 north;

vec3 turn(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }

void vertex() {
	mat3 m = mat3(MODELVIEW_MATRIX);
	east = normalize(m * turn(CUSTOM1, vec3(1,0,0)));
	up = normalize(m * turn(CUSTOM1, vec3(0,1,0)));
	north = normalize(m * turn(CUSTOM1, vec3(0,0,1)));
	cell = CUSTOM0;
}

float sq(float x) { return x * x; }
float vmax(vec3 p) { return max(max(p.x, p.y), p.z); }
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

int count_of(int k) { return k == 1 ? 6 : (k == 2 ? 10 : 12); }

// the solid's i-th plane: n with dot(p, n) = 1 on the face
vec3 plane_of(int k, int i) {
	if (k == 1) {
		float a = float(i / 2) * 2.0943951;
		vec3 n = vec3(RH * cos(a), RC, RH * sin(a));
		return (i % 2 == 0) ? n : -n;
	}
	if (k == 2) {
		if (i < 6) { float a = float(i) * 1.0471976; return vec3(cos(a), 0.0, sin(a)); }
		if (i == 6) return vec3(0.0, -1.0 / NAIL_LOW, 0.0);
		float b = 0.5235988 + float(i - 7) * 2.0943951;
		return vec3(NAIL_T * cos(b), 1.0, NAIL_T * sin(b)) / NAIL_TOP;
	}
	int j = i / 2;
	float a = float(j) * 1.0471976;
	if (i % 2 == 0) {
		float k1 = (j % 2 == 0) ? 1.0 : K_ALT;
		return vec3(k1 * cos(a), 1.0, k1 * sin(a));
	}
	float a2 = a + 0.5235988;
	float k2 = (j % 2 == 0) ? K_ALT : 1.0;
	return vec3(k2 * cos(a2), -1.0 / LOW, k2 * sin(a2));
}

// how deep in: 0 at the middle, 1 at the faces; and the two largest (an edge where they meet)
vec2 depth2(vec3 q, int k) {
	float m1 = -9.0;
	float m2 = -9.0;
	int n = count_of(k);
	for (int i = 0; i < 12; i++) {
		if (i >= n) break;
		float d = dot(q, plane_of(k, i));
		if (d > m1) { m2 = m1; m1 = d; } else if (d > m2) { m2 = d; }
	}
	return vec2(m1, m2);
}

float depth_of(vec3 q, int k) { return depth2(q, k).x; }

float leave(vec3 p, vec3 d, int k) {
	float t = 9.0;
	int n = count_of(k);
	for (int i = 0; i < 12; i++) {
		if (i >= n) break;
		vec3 pn = plane_of(k, i);
		float dn = dot(d, pn);
		if (dn > 0.0001) t = min(t, (0.985 - dot(p, pn)) / dn);
	}
	return max(t, 0.005);
}

vec3 out_normal(vec3 q, int k) {
	float m1 = -9.0;
	vec3 best = vec3(0.0, 1.0, 0.0);
	int n = count_of(k);
	for (int i = 0; i < 12; i++) {
		if (i >= n) break;
		vec3 pn = plane_of(k, i);
		float d = dot(q, pn);
		if (d > m1) { m1 = d; best = pn; }
	}
	return normalize(best);
}

float window_light(vec3 dir, vec3 center, vec3 x_axis, vec2 extent, float softness) {
	vec2 st = abs(vec2(dot(dir, x_axis), dot(dir, cross(center, x_axis))));
	vec2 f = 1.0 - smoothstep(extent, extent + vec2(softness), st);
	return f.x * f.y * smoothstep(0.0, 0.38, dot(dir, center));
}

vec3 soft_boxes(vec3 r) {
	float panel = window_light(r, vec3(-0.77,0.49,0.40), vec3(0.46,0,0.89), vec2(0.178,0.43), 0.085);
	float strip = window_light(r, vec3(0.94,0.04,0.34), vec3(0.34,0,-0.94), vec2(0.044,0.65), 0.055);
	float edge = smoothstep(0.70,0.82,r.y) * (1.0 - smoothstep(0.87,0.96,r.y));
	return vec3(0.86,0.86,0.92) * (0.05 + 0.13 * r.y + 2.45 * edge)
		+ vec3(1.05,0.94,0.86) * (8.6 * panel) + vec3(0.62,0.84,1.0) * (10.0 * strip);
}

vec3 rainbow(float h) { return 0.5 + 0.5 * cos(6.2831 * (h + vec3(0.0, 0.33, 0.67))); }

// the far edges seen from inside along a ray: how close its exit point lies to an edge
float edge_line(vec3 start, vec3 ray, int k) {
	float far = leave(start, ray, k);
	vec2 dd = depth2(start + ray * far, k);
	return sq(max(0.0, 1.0 - (dd.x - dd.y) * 14.0));
}

void fragment() {
	mat3 frame = mat3(east, up, north);
	vec3 normal = normalize(NORMAL);
	vec3 inc = normalize(transpose(frame) * -VIEW);
	vec3 n = normalize(transpose(frame) * normal);
	int kind = int(cell.w + 0.5);
	float seed = COLOR.r;
	float size = UV.y;
	float small = 1.0 - smoothstep(0.03, 0.12, size);
	// calcite's two rays: o (1.66) and e (1.49) — two bent rays, two of everything far
	vec3 ray = normalize(refract(inc, n, 0.603));
	vec3 ray2 = normalize(refract(inc, n, 0.672));
	vec3 start = cell.xyz * 0.985;
	float far = leave(start, ray, kind);
	float scale = clamp(size * 2.0, 0.2, 1.2) * (1.0 - 0.6 * clear);
	vec3 B = body;
	vec3 C = core;
	vec3 trans = vec3(1.0);
	vec3 glow = vec3(0.0);
	float veil_acc = 0.0;
	vec3 key = normalize(vec3(-0.45, 0.8, 0.4));
	float honey = smoothstep(0.2, 0.5, (B.r - B.b) / max(0.05, vmax(B)));
	// the cleavage: rhomb planes, two sheets inside, each its own offset
	vec3 cn1 = normalize(vec3(RH, RC, 0.0));
	vec3 cn2 = normalize(vec3(RH * cos(2.094), RC, RH * sin(2.094)));
	vec3 tiltv = vec3(fract(seed * 3.1) - 0.5, 0.6, fract(seed * 7.7) - 0.5);
	// the foot: where the crystal grew from, milky (its tip clear)
	float foot_lo = kind == 2 ? -1.1 : (kind == 1 ? -1.4 : -0.45);
	float foot_hi = kind == 2 ? -0.1 : (kind == 1 ? 0.3 : 0.45);
	const int STEPS = 14;
	float ds = far / float(STEPS);
	for (int i = 0; i < STEPS; i++) {
		vec3 q = start + ray * (ds * (float(i) + 0.5));
		float r = depth_of(q, kind);
		vec3 v = textureLod(veils, q.xz * 0.37 + q.y * 0.21 + seed, 2.0).rgb;
		vec3 vl = textureLod(veils, q.xy * 0.23 + q.z * 0.17 - seed * 1.7, 3.0).rgb;
		float rw = r + (vl.r - 0.5) * 0.12 + (v.g - 0.5) * 0.05 + dot(q, tiltv) * 0.06;
		// colour: the core deeper, out to a paler skin
		float coreness = 1.0 - smoothstep(0.2, 0.55, rw);
		vec3 c = mix(B, C, coreness * 0.6);
		// growth zones parallel to the faces: wavy, of their own thickness, broken off in places
		float f = rw * (5.0 + 3.0 * seed);
		float idx = floor(f);
		float fr = fract(f);
		float thick = 0.05 + 0.22 * hash(vec3(idx, seed, 1.0));
		float present = step(0.35, hash(vec3(idx, seed, 2.0))) * smoothstep(0.3, 0.6, vl.g + 0.3 * hash(vec3(idx, seed, 4.0)));
		float band = (smoothstep(0.0, 0.04, fr) - smoothstep(thick, thick + 0.06, fr)) * present * smoothstep(0.3, 0.6, r) * (1.0 - small);
		c = mix(c, C, band * 0.5 * (1.0 - clear));
		float z2 = step(0.5, fract(r * 3.0 + 0.15 * seed));
		c = mix(c, mix(C, mix(B, vec3(1.0), 0.35), z2), zoned * smoothstep(0.15, 0.3, r));
		float shell = 1.0 - smoothstep(0.0, 0.05, abs(r - 0.58 + (vl.g - 0.5) * 0.03));
		float dust = chlorite * (1.0 - smoothstep(0.0, 0.05, abs(rw - 0.5))) * smoothstep(0.45, 0.7, v.g);
		float foot = 1.0 - smoothstep(foot_lo, foot_hi, q.y + (v.b - 0.5) * 0.3);
		float dens = 1.0 * scale;
		vec3 sig = -log(clamp(mix(c, vec3(1.0), 0.3), vec3(0.002), vec3(0.98))) * dens * 0.55 + vec3(0.22 + 0.25 * milky) * dens;
		sig += ink * step(0.993, hash(floor(q * 14.0) + seed)) * 40.0;
		sig += dust * vec3(3.0, 0.4, 3.0) * 4.0;
		sig += rust * foot * vec3(0.3, 1.2, 3.0) * 2.0;
		float lit = 0.55 + 0.45 * dot(normalize(q + vec3(0.0001)), key);
		float mk = milky * 0.35 + 0.45 * foot * (0.4 + milky) + 0.06 * smoothstep(0.5, 0.8, v.b)
			+ 0.55 * clouds * smoothstep(0.55, 0.8, v.b) + 0.2 * small;
		mk *= 1.0 - 0.75 * clear;
		vec3 milkc = mix(c, vec3(1.0), 0.55);
		milkc = mix(milkc, vec3(0.5, 0.25, 0.08), rust * foot * 0.7);
		glow += trans * milkc * (mk * lit) * ds * 1.15;
		glow += trans * mix(C, vec3(1.0), 0.6) * shell * phantom * ds * 6.0;
		glow += trans * vec3(0.2, 0.5, 0.15) * dust * ds * 3.0;
		glow += trans * mix(C, vec3(1.0), 0.5) * band * ds * 0.6;
		glow += trans * (c / max(0.05, vmax(c))) * lit * ds * (0.08 + 0.3 * honey);
		veil_acc += trans.g * smoothstep(0.6, 0.8, v.r) * ds;
		trans *= exp(-sig * ds);
	}
	// the far faces: the studio bent out through them, one internal bounce; the far edges, twice
	vec3 back_pt = start + ray * far;
	vec3 out_n = out_normal(back_pt, kind);
	vec3 through = refract(ray, -out_n, 1.55);
	float tir = dot(through, through) < 0.01 ? 1.0 : 0.0;
	vec3 bounce = reflect(ray, out_n);
	float far2 = leave(back_pt - out_n * 0.01, bounce, kind);
	vec3 back2 = back_pt + bounce * far2;
	vec3 n2 = out_normal(back2, kind);
	vec3 through2 = refract(bounce, -n2, 1.55);
	vec3 trans2 = trans * exp(-(-log(clamp(B, vec3(0.002), vec3(0.98))) * 0.9 + 0.3) * 1.4 * scale * far2);
	// what is seen through: blurred, never the studio sharp (veils in the way)
	vec3 env1 = soft_boxes(frame * normalize(through + vec3(0.0001))) * (1.0 - tir);
	vec3 env2 = soft_boxes(frame * normalize(dot(through2, through2) < 0.01 ? reflect(bounce, n2) : through2));
	vec3 hue = B / max(0.05, vmax(B));
	float sat = clamp((vmax(B) - min(B.r, min(B.g, B.b))) / max(0.05, vmax(B)) * 1.4, 0.0, 1.0);
	vec3 wr = frame * bounce;
	float light = 0.2 + 0.5 * max(0.0, (frame * ray).y + 0.3);
	vec3 vt = texture(veils, back_pt.xz * 0.21 + back_pt.y * 0.13 - seed).rgb;
	float vary = 0.75 + 0.6 * (vt.r - 0.5) + 0.3 * vt.g;
	vec3 bodycol = glow;
	bodycol += trans * hue * light * vary * (0.14 + 0.5 * sat) * (1.0 + 0.8 * (1.0 - smoothstep(0.2, 1.4, far)));
	float seen = 0.24 + 0.3 * clear;
	bodycol += trans * env1 * seen * (0.8 + 0.4 * vt.b) + trans2 * env2 * 0.12;
	// the far edges: bright lines, doubled (o and e rays) — Iceland spar draws everything twice
	float e1 = edge_line(start, ray, kind);
	float e2 = edge_line(start, ray2, kind);
	float edges = (e1 + e2 * (0.4 + 0.6 * clear)) * (1.0 - small);
	bodycol += trans * mix(hue, vec3(1.0), 0.55) * edges * (0.35 + 0.9 * clear) * (0.6 + 1.2 * max(0.0, wr.y + 0.2));
	// cleavage sheets: two rhomb planes inside, where healed cracks catch a film of colour
	for (int s = 0; s < 2; s++) {
		vec3 sn = s == 0 ? cn1 : cn2;
		float so = (fract(seed * (13.1 + float(s) * 7.0)) - 0.5) * 0.9;
		float dd = dot(ray, sn);
		float sh = (so - dot(start, sn)) / (dd + (dd < 0.0 ? -0.0001 : 0.0001));
		if (sh > 0.0 && sh < far && size > 0.12) {
			vec3 hq = start + ray * sh;
			vec3 gv = texture(veils, vec2(dot(hq, vec3(0.7, 0.1, -0.7)), dot(hq, vec3(0.3, 0.9, 0.3))) * 0.45 + seed + float(s)).rgb;
			float mask = smoothstep(0.5, 0.72, gv.r) * smoothstep(0.05, 0.3, abs(dd)) * step(0.35, fract(seed * (5.3 + float(s))));
			float hh = fract(gv.g * 1.7 + seed + dot(frame * reflect(ray, sn), vec3(0.4, 0.6, 0.2)));
			bodycol += trans * mask * (rainbow(hh) * 0.16 + vec3(0.25, 0.25, 0.28) * gv.b * 0.5)
				* (0.4 + 0.6 * max(0.0, (frame * reflect(ray, sn)).y));
		}
	}
	bodycol += mix(B, vec3(1.0), 0.5) * veil_acc * 0.18;
	// clear spar: lit from within by what it gathers (else a clear stone reads as grey foil)
	bodycol += trans * mix(B, vec3(1.0), 0.6) * clear * (0.18 + 0.25 * max(0.0, (frame * ray).y + 0.2));
	// the face: growth striations (dogtooth: across, along the zigzag; rhomb: parallel to an edge; nailhead: rings)
	vec3 cq = cell.xyz;
	float sx = kind == 1 ? dot(cq, normalize(cross(n, vec3(0.0, 1.0, 0.0)) + vec3(0.0001))) : cq.y;
	float stria = smoothstep(0.7, 1.0, sin(sx * (kind == 2 ? 60.0 : 38.0) + seed * 20.0) * 0.5 + 0.5) * (1.0 - small);
	stria *= 0.5 + 0.5 * texture(veils, cq.xz * 0.6 + seed).r;
	float ang = abs(dot(normal, VIEW));
	float fr0 = sq(1.0 - ang);
	float fresnel = 0.05 + 0.8 * fr0 * fr0;
	vec3 rr = reflect(-VIEW, normal);
	vec3 spec = soft_boxes(rr) * fresnel * (0.7 + 0.45 * stria);
	spec += vec3(0.05, 0.06, 0.1) * fr0;
	// a rainbow film on the faces (irid, aurora): colour by angle and by the film's thickness
	if (film > 0.0) {
		vec3 tv = texture(veils, cq.xz * 0.35 + cq.y * 0.2 + seed * 3.0).rgb;
		float h = tv.r * 1.3 + ang * 1.4 + seed;
		bodycol += rainbow(h) * film * (0.1 + 0.55 * fr0 + 0.3 * smoothstep(0.35, 0.8, tv.g)) * (1.0 - small * 0.5);
		spec *= mix(vec3(1.0), rainbow(h + 0.2) * 1.4, film * 0.6);
	}
	vec3 wn = mat3(INV_VIEW_MATRIX) * normal;
	float form = 0.6 + 0.5 * max(0.0, dot(wn, normalize(vec3(-0.4, 0.8, 0.45)))) + 0.15 * max(0.0, dot(wn, normalize(vec3(0.9, 0.1, -0.3))));
	bodycol *= form * (1.0 - 0.05 * stria);
	float ao = COLOR.a;
	vec3 col = bodycol * (0.35 + 0.65 * ao) + spec * (0.35 + 0.65 * ao);
	ALBEDO = col * exposure;
}
