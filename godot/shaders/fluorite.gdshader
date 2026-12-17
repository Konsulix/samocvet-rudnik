shader_type spatial;
render_mode unshaded, cull_back;
// (17.12) Fluorite's crystals (scripts/specimen/fluorite.gd): each a convex solid of flat faces; inside, the eye's ray
// is bent in and traced through the cube (or octahedron) it belongs to — colour zones by depth to the faces, the core,
// a phantom, thin growth bands parallel to the faces, a healed cleavage sheet along the octahedron, veils. Solid: what
// is behind is never seen through it (a stone, not a bottle); its colour deepens with the path through it.
// CUSTOM0: the point in the unit solid (half sizes 1), w its kind (0 cube, 1 octahedron, 2 hopper, 3 quartz point);
// CUSTOM1: the frame's rotation; COLOR: seed, kind / 8, light (smaller paler), exposure (contact shading); UV.y its size

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 body = vec3(0.3, 0.1, 0.5);   // the stone's colour (linear)
uniform vec3 core = vec3(0.1, 0.02, 0.3);  // its core's
uniform float zoned = 0.0;
uniform float phantom = 0.0;
uniform float clouds = 0.0;
uniform float ink = 0.0;
uniform float chlorite = 0.0;
uniform float hue_shift = 0.0;
uniform float exposure = 0.95;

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

// how deep in: 0 at the middle, 1 at the faces (a cube's, or an octahedron's)
float depth_of(vec3 q, float kind) {
	vec3 a = abs(q);
	return kind > 0.5 && kind < 1.5 ? (a.x + a.y + a.z) : vmax(a);
}

// the way out of the unit solid from p along d
float leave(vec3 p, vec3 d, float kind) {
	if (kind > 0.5 && kind < 1.5) {
		float t = 9.0;
		for (int i = 0; i < 8; i++) {
			vec3 s = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)) * 2.0 - 1.0;
			float dn = dot(d, s);
			if (dn > 0.0001) t = min(t, (0.98 - dot(p, s)) / dn);
		}
		return max(t, 0.005);
	}
	vec3 t = (sign(d) * 0.98 - p) * sign(d) / max(abs(d), vec3(0.0001));
	return max(min(t.x, min(t.y, t.z)), 0.005);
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
	return vec3(0.84,0.86,1.0) * (0.05 + 0.13 * r.y + 2.45 * edge)
		+ vec3(1.05,0.92,0.86) * (8.6 * panel) + vec3(0.57,0.86,1.0) * (10.5 * strip);
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void fragment() {
	mat3 frame = mat3(east, up, north);
	vec3 normal = normalize(NORMAL);
	vec3 inc = normalize(transpose(frame) * -VIEW);
	vec3 n = normalize(transpose(frame) * normal);
	float kind = cell.w;
	float seed = COLOR.r;
	float size = UV.y;
	float small = 1.0 - smoothstep(0.03, 0.12, size);
	vec3 ray = normalize(refract(inc, n, 0.70));
	vec3 start = cell.xyz * 0.985;
	float far = leave(start, ray, kind);
	// the path's length in the stone's own units: a big cube's colour deeper than a small one's
	float scale = clamp(size * 2.0, 0.2, 1.2) * (1.0 - 0.3 * zoned);
	// the colours: the body's, a richer edge, the core's; a quartz point milky white
	vec3 B = body;
	vec3 C = core;
	if (kind > 2.5) { B = vec3(0.82, 0.84, 0.9); C = B; }
	vec3 edgec = B * B * 1.4 + C * 0.25;
	vec3 trans = vec3(1.0);
	vec3 glow = vec3(0.0);
	float veil_acc = 0.0;
	vec3 key = normalize(vec3(-0.45, 0.8, 0.4));
	float rimk = 0.45 + 0.55 * fract(seed * 5.7);
	// (a honey stone, yellow under a purple core, went brown as a wooden box: its zones in its own warm tones instead)
	float honey = smoothstep(0.2, 0.5, (B.r - B.b) / max(0.05, vmax(B))) * smoothstep(0.35, 0.6, B.g / max(0.05, vmax(B)));
	// (Rainbow in a Cube names the colours: a yellow reads yellow, not amber; a pink pale, not crimson)
	B.g = max(B.g, B.r * 0.97 * honey);
	float pale = clamp(min(B.r, min(B.g, B.b)) / max(0.05, vmax(B)), 0.0, 1.0);
	B = mix(B, vec3(vmax(B)), smoothstep(0.15, 0.4, pale) * 0.4);
	vec3 Cz = mix(C, B * vec3(1.0, 0.9, 0.45), 0.85 * honey);
	float soft = max(honey, smoothstep(0.1, 0.3, pale));
	Cz = mix(Cz, B, 0.5 * soft);
	// the zones lean a little, each stone its own way
	vec3 tiltv = vec3(fract(seed * 3.1) - 0.5, 0.6, fract(seed * 7.7) - 0.5);
	const int STEPS = 14;
	float ds = far / float(STEPS);
	float jit = 0.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 q = start + ray * (ds * (float(i) + 0.5 + 0.35 * jit));
		vec3 v = textureLod(veils, q.xz * 0.37 + q.y * 0.21 + seed, 2.0).rgb;
		vec3 vl = textureLod(veils, q.xy * 0.23 + q.z * 0.17 - seed * 1.7, 3.0).rgb;
		vec3 vk = textureLod(veils, q.zy * 0.19 - q.x * 0.13 + seed * 2.3, 3.0).rgb;
		// the depth to the faces warped: the layers run with the faces only on the whole, each face's own swell
		vec3 qw = q * (1.0 + 0.22 * (vec3(vl.r, vk.g, vl.b) - 0.5)) + 0.06 * (vk - 0.5);
		float r = depth_of(q, kind);
		float rz = depth_of(qw, kind);
		r += (v.r - 0.5) * 0.04;
		// zones: a paler core, the body, a rim in the core's colour (green fluorite with purple edges, Weardale's);
		// growth layers parallel to the faces but not ruled: wavy, of their own thickness and strength, broken off in
		// places, leaning (17.12 playtest: nested squares read as drawn frames)
		float rw = rz + (vl.r - 0.5) * 0.1 + (v.g - 0.5) * 0.06 + dot(q, tiltv) * 0.07;
		float coreness = 1.0 - smoothstep(0.24, 0.46, rw);
		vec3 c = mix(B, mix(B, vec3(1.0), 0.35), coreness);
		float rim = smoothstep(0.74, 0.97, rw + (vk.b - 0.5) * 0.12) * rimk * (0.55 + 0.45 * vl.g);
		c = mix(c, Cz, rim * (1.0 - 0.7 * soft));
		float f = rw * (5.0 + 3.0 * seed) + (vk.r - 0.5) * 1.3;   // (not evenly spaced)
		float idx = floor(f);
		float fr = fract(f);
		float thick = (0.05 + 0.24 * hash(vec3(idx, seed, 1.0))) * (0.5 + v.r);   // (its edge ragged)
		float present = step(0.3, hash(vec3(idx, seed, 2.0))) * smoothstep(0.3, 0.6, vl.g + 0.3 * hash(vec3(idx, seed, 4.0)));
		float bright = 0.3 + 0.7 * hash(vec3(idx, seed, 3.0));
		float band = (smoothstep(0.0, 0.09, fr) - smoothstep(thick, thick + 0.12, fr)) * present * bright * smoothstep(0.35, 0.6, r) * (1.0 - small);
		c = mix(c, Cz, band * 0.6 * (1.0 - 0.6 * soft));
		// the zoned gene: broad bands of its two colours, sharp-edged, the whole way out
		float z2 = step(0.5, fract(r * 3.2 + 0.15 * seed));
		c = mix(c, mix(mix(C, B, 0.3), mix(B, vec3(1.0), 0.15), z2), zoned * smoothstep(0.18, 0.3, r));
		// a phantom: an earlier cube's skin inside, a bright thin shell
		float shell = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.56));
		// chlorite: a green dust on that earlier face
		float dust = chlorite * (1.0 - smoothstep(0.0, 0.05, abs(r - 0.5))) * smoothstep(0.45, 0.7, v.g);
		// (a pale colour stays pale through the stone: yellow went amber, pink crimson — Rainbow in a Cube names them)
		float dens = 1.05 * scale * mix(1.0, 0.42, smoothstep(0.3, 0.6, dot(B, vec3(0.3, 0.55, 0.15))));
		vec3 sig = -log(clamp(c, vec3(0.002), vec3(0.98))) * dens * 0.55 * (1.0 - 0.5 * soft) + vec3(0.13) * dens;
		sig += ink * step(0.993, hash(floor(q * 14.0) + seed)) * 40.0;
		sig += dust * vec3(3.0, 0.4, 3.0) * 4.0;
		float lit = 0.55 + 0.45 * dot(normalize(q + vec3(0.0001)), key) * smoothstep(0.1, 0.7, r);
		float milk = 0.05 + 0.08 * smoothstep(0.5, 0.8, v.b) + 0.55 * clouds * smoothstep(0.55, 0.8, v.b) + 0.2 * small;
		glow += trans * c * (milk * lit) * ds * 2.0;
		glow += trans * mix(C, vec3(1.0, 0.9, 1.0), 0.35) * shell * phantom * ds * 9.0;
		glow += trans * vec3(0.2, 0.5, 0.15) * dust * ds * 3.0;
		glow += trans * mix(Cz, vec3(1.0), 0.5) * band * ds * 0.9;
		// light inside: the stone glows a little in its own colour (more for a warm one)
		glow += trans * (c / max(0.05, vmax(c))) * lit * ds * (0.1 + 0.3 * honey);
		veil_acc += trans.g * smoothstep(0.62, 0.82, v.r) * ds;
		trans *= exp(-sig * ds);
	}
	// what comes back off the far faces: the studio seen through them (bent out), one internal reflection and the
	// studio through that, bright lines along the far edges (the lines a cube of fluorite is drawn with from inside)
	vec3 back_pt = start + ray * far;
	vec3 ab = abs(back_pt);
	bool oct = kind > 0.5 && kind < 1.5;
	vec3 out_n = oct ? normalize(sign(back_pt)) : normalize(step(vec3(vmax(ab) - 0.0001), ab) * sign(back_pt));
	vec3 through = refract(ray, -out_n, 1.43);
	float tir = dot(through, through) < 0.01 ? 1.0 : 0.0;
	vec3 bounce = reflect(ray, out_n);
	float far2 = leave(back_pt - out_n * 0.01, bounce, kind);
	vec3 back2 = back_pt + bounce * far2;
	vec3 ab2 = abs(back2);
	vec3 n2 = oct ? normalize(sign(back2)) : normalize(step(vec3(vmax(ab2) - 0.0001), ab2) * sign(back2));
	vec3 through2 = refract(bounce, -n2, 1.43);
	vec3 trans2 = trans * exp(-(-log(clamp(B, vec3(0.002), vec3(0.98))) * 0.9 + 0.35) * 1.6 * scale * far2);
	vec3 env1 = soft_boxes(frame * normalize(through + vec3(0.0001))) * (1.0 - tir);
	vec3 env2 = soft_boxes(frame * normalize(dot(through2, through2) < 0.01 ? reflect(bounce, n2) : through2));
	float second = ab.x + ab.y + ab.z - vmax(ab) - min(ab.x, min(ab.y, ab.z));
	float gap = oct ? 1.0 : 1.0 - second;
	float caustic = sq(max(0.0, 1.0 - gap * 9.0));
	vec3 hue = B / max(0.05, vmax(B));   // the colour at full strength
	float sat = clamp((vmax(B) - min(B.r, min(B.g, B.b))) / max(0.05, vmax(B)) * 1.4, 0.0, 1.0);
	vec3 wr = frame * bounce;
	float light = 0.2 + 0.5 * max(0.0, (frame * ray).y + 0.3) ;
	vec3 vt = texture(veils, back_pt.xz * 0.21 + back_pt.y * 0.13 - seed).rgb;
	float vary = 0.75 + 0.6 * (vt.r - 0.5) + 0.3 * vt.g;
	vec3 bodycol = glow * (1.0 + 1.6 * soft);   // (a pale or warm stone lit from within: dark, yellow read brown)
	bodycol += trans * hue * light * vary * (0.16 + 0.5 * sat) * (1.0 + 0.6 * soft) * (1.0 + 0.8 * (1.0 - smoothstep(0.2, 1.4, far)));
	bodycol += trans * env1 * 0.16 + trans2 * env2 * 0.12;
	bodycol += trans * mix(hue, vec3(1.0), 0.45) * caustic * (0.6 + 1.6 * max(0.0, wr.y + 0.2)) * (1.0 - small);
	// a healed cleavage sheet along an octahedron's plane, catching the light like a film
	vec3 sn = normalize(vec3(seed < 0.5 ? 1.0 : -1.0, 1.0, fract(seed * 7.3) < 0.5 ? 1.0 : -1.0));
	float sc = (fract(seed * 13.1) - 0.5) * 0.9;
	float dd = dot(ray, sn);
	float sh = (sc - dot(start, sn)) / (dd + (dd < 0.0 ? -0.0001 : 0.0001));
	if (sh > 0.0 && sh < far && size > 0.2) {
		vec3 hq = start + ray * sh;
		vec3 gv = texture(veils, vec2(dot(hq, vec3(0.7, 0.1, -0.7)), dot(hq, vec3(0.3, 0.9, 0.3))) * 0.45 + seed).rgb;
		float mask = smoothstep(0.45, 0.7, gv.r) * smoothstep(0.05, 0.3, abs(dd));
		float hue = fract(gv.g * 1.7 + seed + dot(frame * reflect(ray, sn), vec3(0.4, 0.6, 0.2)));
		vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (hue + vec3(0.0, 0.33, 0.67)));
		bodycol += mask * (rainbow * 0.06 + vec3(0.2, 0.2, 0.24) * gv.b * 0.6) * (0.4 + 0.6 * max(0.0, (frame * reflect(ray, sn)).y));
	}
	bodycol += B * veil_acc * 0.18;
	// the face: fresnel reflection of the studio, square growth hillocks on a cube's faces
	vec3 a = abs(cell.xyz);
	float mx = vmax(a);
	vec2 inface = mx == a.x ? cell.yz : (mx == a.y ? cell.xz : cell.xy);
	float hill = max(abs(inface.x - 0.1 * seed), abs(inface.y + 0.07 * seed));
	float stria = smoothstep(0.75, 1.0, sin(hill * 46.0) * 0.5 + 0.5) * (1.0 - small) * 0.5;
	if (kind > 0.5) stria *= 0.3;
	float ang = abs(dot(normal, VIEW));
	float f = sq(1.0 - ang);
	float fresnel = 0.04 + 0.6 * f * f;
	vec3 rr = reflect(-VIEW, normal);
	vec3 spec = soft_boxes(rr) * fresnel * (0.75 + 0.35 * stria);
	// a bevel or a corner face (not one of the six) a brighter glint
	float bevel = 1.0 - smoothstep(0.92, 0.99, vmax(abs(n)));
	if (kind < 0.5 || kind > 1.5) spec *= 1.0 + 0.6 * bevel;
	spec += vec3(0.05, 0.06, 0.1) * f;
	vec3 wn = mat3(INV_VIEW_MATRIX) * normal;
	float form = 0.62 + 0.5 * max(0.0, dot(wn, normalize(vec3(-0.4, 0.8, 0.45)))) + 0.15 * max(0.0, dot(wn, normalize(vec3(0.9, 0.1, -0.3))));
	bodycol *= form;
	float ao = COLOR.a;
	vec3 col = bodycol * (0.35 + 0.65 * ao) * (1.0 - 0.06 * stria) + spec * (0.35 + 0.65 * ao);
	// the named colour kept: a pale or warm stone's light turned back to its own hue, its brightness kept
	vec3 lw = vec3(0.3, 0.55, 0.15);
	vec3 named = hue * dot(col, lw) / max(0.05, dot(hue, lw)) * 1.15;
	col = mix(col, named, 0.6 * soft * (1.0 - small * 0.5));
	col *= exposure;
	if (hue_shift != 0.0) {
		float ha = hue_shift * 6.2831853;
		vec3 k = vec3(0.57735);
		col = max(vec3(0.0), col * cos(ha) + cross(k, col) * sin(ha) + k * dot(k, col) * (1.0 - cos(ha)));
	}
	ALBEDO = col;
}
