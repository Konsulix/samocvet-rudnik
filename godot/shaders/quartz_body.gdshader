shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always;
// (17.12) Rock crystal (scripts/specimen/quartz_body.gd): each crystal a convex solid of flat faces (a hexagonal
// prism, its r and z cap). Inside, the eye's ray is bent in and traced through the prism: a milky foot clearing to a
// water-clear tip (as quartz grows: the first of it cloudy), veils of fine inclusions, a healed crack catching a
// rainbow, growth phantoms (earlier crystals' skins), golden rutile. What is behind is read off the screen bent hard
// by the far faces and blurred by the milk — ice, not a bottle; the bright lines a quartz point is drawn with come
// from the light bouncing off its far faces inside.
// CUSTOM0: the point in the unit prism (apothem 1, foot at y 0), w its shoulder height; CUSTOM1: the frame's rotation;
// COLOR: seed, kind / 8, light (smaller paler), exposure; UV: x the tip's height, y its radius (her units)

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(0.93, 0.95, 1.0);
uniform float phantom = 0.0;
uniform float chlorite = 0.0;
uniform float clouds = 0.0;
uniform float ink = 0.0;
uniform float rutile = 0.0;
uniform float zoned = 0.0;
uniform float film = 0.0;
uniform float smoky = 0.0;
uniform float rust = 0.0;
uniform float hue_shift = 0.0;
uniform float milk_k = 1.0;
uniform float see = 0.62;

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
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

const float CN = 0.618;
const float CS = 0.786;

// the shape's distance: 1 on the faces, smaller inside — homogeneous about the foot, so a value is an earlier crystal
float shape(vec3 p, float ys) {
	float h = 0.0;
	float c = 0.0;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0471976;
		vec2 d = vec2(cos(a), sin(a));
		h = max(h, dot(p.xz, d));
		c = max(c, (CS * dot(p.xz, d) + CN * p.y) / (CS + CN * ys));
	}
	return max(h, c);
}

// the way out of the unit prism from p along d; its face's normal in n
float leave(vec3 p, vec3 d, float ys, out vec3 n) {
	float t = 99.0;
	n = vec3(0.0, 1.0, 0.0);
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0471976;
		vec3 pn = vec3(cos(a), 0.0, sin(a));
		float dn = dot(d, pn);
		if (dn > 0.0001) { float tt = (0.99 - dot(p, pn)) / dn; if (tt < t) { t = tt; n = pn; } }
		vec3 cn = vec3(CS * cos(a), CN, CS * sin(a));
		float dc = dot(d, cn);
		if (dc > 0.0001) { float tt = ((CS + CN * ys) * 0.995 - dot(p, cn)) / dc; if (tt < t) { t = tt; n = cn; } }
	}
	if (d.y < -0.0001) { float tt = (-0.3 - p.y) / d.y; if (tt < t) { t = tt; n = vec3(0.0, -1.0, 0.0); } }
	return max(t, 0.01);
}

float window_light(vec3 dir, vec3 center, vec3 x_axis, vec2 extent, float softness) {
	vec2 st = abs(vec2(dot(dir, x_axis), dot(dir, cross(center, x_axis))));
	vec2 f = 1.0 - smoothstep(extent, extent + vec2(softness), st);
	return f.x * f.y * smoothstep(0.0, 0.38, dot(dir, center));
}

// the studio's soft boxes (view space), as the fluorite has them
vec3 soft_boxes(vec3 r) {
	float panel = window_light(r, vec3(-0.77,0.49,0.40), vec3(0.46,0,0.89), vec2(0.178,0.43), 0.085);
	float strip = window_light(r, vec3(0.94,0.04,0.34), vec3(0.34,0,-0.94), vec2(0.044,0.65), 0.055);
	float edge = smoothstep(0.70,0.82,r.y) * (1.0 - smoothstep(0.87,0.96,r.y));
	return vec3(0.84,0.86,1.0) * (0.05 + 0.13 * r.y + 2.45 * edge)
		+ vec3(1.05,0.92,0.86) * (8.6 * panel) + vec3(0.57,0.86,1.0) * (10.5 * strip);
}

void fragment() {
	mat3 frame = mat3(east, up, north);
	vec3 normal = normalize(NORMAL);
	vec3 inc = normalize(transpose(frame) * -VIEW);
	vec3 n = normalize(transpose(frame) * normal);
	float seed = COLOR.r;
	float kind = floor(COLOR.g * 8.0 + 0.5);   // 1: a clear crystal (a sceptre's head, the sugar): no milky foot
	float ys = cell.w;
	float tip = max(UV.x, 0.5);
	float size = UV.y;
	float small = 1.0 - smoothstep(0.015, 0.06, size);
	bool prism_face = abs(n.y) < 0.2;
	// the prism's faces are striated across (quartz's own): a fine ridged wave down them, the normal rocked by it
	float yy = cell.y;
	float sv = textureLod(veils, vec2(yy * 0.05 + seed, dot(cell.xz, vec2(0.21, 0.13)) + seed * 0.3), 0.0).r;
	float patch = smoothstep(0.35, 0.65, sv);
	float stri = sin(yy * (11.0 + 6.0 * seed) + sv * 1.5) * patch;
	if (prism_face && small < 0.5) {
		n = normalize(n + vec3(0.0, stri * 0.035, 0.0));
		normal = normalize(frame * n);
	}
	vec3 ray = normalize(refract(inc, n, 0.65));
	vec3 start = cell.xyz;
	vec3 out_n;
	float far = leave(start, ray, ys, out_n);
	far = min(far, tip * 1.4 + 2.0);
	// what the light meets inside, along the ray
	vec3 trans = vec3(1.0);
	vec3 glow = vec3(0.0);
	float milk_acc = 0.0;
	float blur = 0.0;
	vec3 B = tint;
	vec3 smoke = mix(vec3(1.0), vec3(0.55, 0.42, 0.3), smoky);
	const int STEPS = 12;
	float ds = far / float(STEPS);
	float jit = hash(vec3(FRAGCOORD.xy, seed)) - 0.5;
	// a healed crack: a plane through the crystal, its own per crystal
	vec3 sn = normalize(vec3(fract(seed * 7.3) - 0.5, 0.6 * (fract(seed * 3.1) - 0.5), fract(seed * 11.7) - 0.5));
	float sc = (fract(seed * 13.1) - 0.5) * 0.8 + 0.15 * tip * (fract(seed * 5.9) - 0.5) * sn.y;
	for (int i = 0; i < STEPS; i++) {
		vec3 q = start + ray * (ds * (float(i) + 0.5 + 0.2 * jit));
		float h = clamp(q.y / tip, 0.0, 1.0);
		float sd = shape(q, ys);
		vec3 v = textureLod(veils, vec2(q.x * 0.31 + q.z * 0.17, q.y * 0.09) + seed, 1.0).rgb;
		vec3 v2 = textureLod(veils, vec2(q.z * 0.43 - q.x * 0.11, q.y * 0.21) - seed * 1.7, 1.0).rgb;
		// the milky foot: thick at the root, thinning up the crystal unevenly, cleared at the tip
		float foot = 1.0 - smoothstep(0.0, 0.16 + 0.22 * fract(seed * 4.3) + 0.18 * (v.g - 0.5), h);
		float milk = foot * (0.4 + 0.6 * v.b) * milk_k * (kind == 1.0 ? 0.08 : 1.0);
		// veils: drifting sheets of fine bubbles, here and there, densest low
		float veil = smoothstep(0.66, 0.8, v2.r) * smoothstep(0.55, 0.75, v2.b + 0.3 * (1.0 - h)) * (0.5 + 1.4 * clouds);
		milk += veil * 0.9 + clouds * smoothstep(0.55, 0.78, v.r) * 0.8;
		milk *= 1.0 - small * 0.7;
		// growth phantoms: earlier crystals' skins, thin pale shells parallel to the faces
		float shells = sin(sd * (9.0 + 5.0 * seed) * 6.2831 + seed * 3.0) * 0.5 + 0.5;
		float band = smoothstep(0.93, 0.995, shells) * smoothstep(0.25, 0.55, sd) * 0.35;
		float ph = (1.0 - smoothstep(0.0, 0.03, abs(sd - 0.62))) * phantom * (0.55 + 0.45 * v2.b);
		float dust = chlorite * (1.0 - smoothstep(0.0, 0.05, abs(sd - 0.55))) * smoothstep(0.3, 0.6, v2.g);
		float hair = 0.0;
		float zone = zoned * smoothstep(0.5, 0.58, h) * smoothstep(0.2, 0.4, sd);
		vec3 sig = vec3(0.02) + vec3(milk * 0.9) + (vec3(1.0) - B) * 0.6 + (vec3(1.0) - smoke) * 1.4 * (0.3 + h);
		sig += zone * vec3(0.5, 0.75, 1.3) * 1.2;   // (a smoky-violet upper zone: the colour grew in late)
		sig += vec3(ph * 2.5) + dust * vec3(3.0, 1.2, 3.4) * 4.0 + hair * vec3(0.3, 1.2, 3.0) * 1.5;
		if (ink > 0.0) {
			// dark inclusions: small round specks here and there
			vec3 ic = floor(q * 2.2);
			vec3 ip = ic + vec3(hash(ic + seed), hash(ic + seed + 1.7), hash(ic + seed + 3.1));
			float spk = step(0.78, hash(ic + seed + 9.0)) * (1.0 - smoothstep(0.035, 0.075, length(q * 2.2 - ip)));
			sig += ink * spk * 60.0;
		}
		float lit = 0.75 + 0.35 * h;
		glow += trans * vec3(0.92, 0.94, 0.98) * milk * lit * ds * 0.24;
		glow += trans * vec3(0.95, 0.97, 1.0) * (band * 0.25 + ph * 6.0) * ds;
		glow += trans * vec3(0.06, 0.13, 0.04) * dust * ds * 2.5;
		glow += trans * vec3(1.4, 0.95, 0.35) * hair * ds * 1.6;
		glow += trans * vec3(0.55, 0.3, 0.14) * rust * foot * smoothstep(0.6, 0.8, v.g) * ds * 0.6;
		blur += milk * ds;
		trans *= exp(-sig * ds);
	}
	// the far face: what is behind, bent out through it (a thick crystal turns the world over) and blurred by the milk;
	// what bounces back off it, the studio's lamps seen inside as the bright lines of a point
	vec3 back_pt = start + ray * far;
	vec3 through = refract(ray, -out_n, 1.0 / 0.65);
	float tir = dot(through, through) < 0.01 ? 1.0 : 0.0;
	vec3 bounce = reflect(ray, out_n);
	vec3 n2;
	float far2 = leave(back_pt - out_n * 0.01, bounce, ys, n2);
	far2 = min(far2, tip * 1.4 + 2.0);
	vec3 through2 = refract(bounce, -n2, 1.0 / 0.65);
	if (dot(through2, through2) < 0.01) through2 = reflect(bounce, n2);
	vec3 vt = frame * normalize(through + vec3(0.0001));
	vec2 bend = (vt.xy - (-VIEW).xy) * (0.07 + 0.025 * min(far, 3.0));
	float lod = clamp(1.2 + blur * 2.2 + 1.5 * small, 0.0, 5.0);
	vec2 uv = clamp(SCREEN_UV + bend * vec2(1.0, -1.0), vec2(0.0), vec2(1.0));
	vec3 seen = vec3(textureLod(screen_tex, uv + bend * 0.04, lod).r, textureLod(screen_tex, uv, lod).g, textureLod(screen_tex, uv - bend * 0.04, lod).b);
	vec3 env1 = soft_boxes(vt) * (1.0 - tir);
	vec3 env2 = soft_boxes(frame * normalize(through2));
	vec3 trans2 = trans * exp(-0.35 * far2);
	// rutile: golden needles crossing the crystal, each a segment met analytically by the eye's ray
	vec3 needles = vec3(0.0);
	if (rutile > 0.0 && small < 0.5) {
		for (int k = 0; k < 9; k++) {
			float fk = float(k) + seed * 17.0;
			vec3 c = vec3(hash(vec3(fk, 1.0, 2.0)) * 1.4 - 0.7, (0.15 + 0.7 * hash(vec3(fk, 3.0, 1.0))) * tip, hash(vec3(fk, 5.0, 7.0)) * 1.4 - 0.7);
			vec3 dn = normalize(vec3(hash(vec3(fk, 9.0, 1.0)) - 0.5, (hash(vec3(fk, 2.0, 8.0)) - 0.5) * 2.0, hash(vec3(fk, 4.0, 4.0)) - 0.5));
			float hl = 0.6 + 1.2 * hash(vec3(fk, 6.0, 3.0));
			// closest approach between the ray (start + ray t) and the needle (c + dn s)
			vec3 w0 = start - c;
			float b = dot(ray, dn);
			float dd = dot(ray, w0);
			float e = dot(dn, w0);
			float den = max(1.0 - b * b, 0.0001);
			float t = clamp((b * e - dd) / den, 0.0, far);
			float sp = clamp(e + b * t, -hl, hl);
			float dist = length(start + ray * t - (c + dn * sp));
			float line = 1.0 - smoothstep(0.016, 0.042, dist);
			float glint = 0.5 + 0.8 * pow(abs(dot(cross(dn, ray), normalize(vec3(-0.4, 0.8, 0.4)))), 3.0);
			needles += vec3(1.0, 0.55, 0.12) * line * glint * pow(clamp(trans.g, 0.0, 1.0), t / far * 0.6 + 0.2);
		}
		needles *= rutile * 1.1;
	}
	// the far face's edges, the bright lines a quartz point is drawn with from inside
	float m1 = 0.0; float m2 = 0.0;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0471976;
		float dv = dot(back_pt.xz, vec2(cos(a), sin(a)));
		if (dv > m1) { m2 = m1; m1 = dv; } else if (dv > m2) { m2 = dv; }
	}
	float shoulder = abs(back_pt.y - ys - (1.0 - m1) * CS / CN);
	float edge_line = max(1.0 - smoothstep(0.0, 0.07, m1 - m2), (1.0 - smoothstep(0.0, 0.1, shoulder)) * step(0.85, m1));
	vec3 bodycol = glow;
	seen *= 1.0 - small;
	bodycol += needles;
	bodycol += trans * (vec3(0.035, 0.04, 0.05) + vec3(0.5, 0.55, 0.6) * edge_line * (1.0 - small) * (0.35 + 0.65 * max(0.0, (frame * bounce).y + 0.3)));
	bodycol += trans * mix(seen, vec3(dot(seen, vec3(0.3, 0.5, 0.2))), 0.25) * see * B * smoke * (0.45 + 0.55 * smoothstep(0.0, 0.5, abs(vt.x - (-VIEW).x) + abs(vt.y - (-VIEW).y)));
	bodycol += trans * env1 * 0.22 * (1.0 - tir) + trans2 * env2 * (0.22 + 0.15 * tir) * B * smoke;
	// the healed crack: a film catching a rainbow where the light comes off it
	float dd = dot(ray, sn);
	float sh = (sc - dot(start, sn)) / (dd + (dd < 0.0 ? -0.0001 : 0.0001));
	if (sh > 0.0 && sh < far && size > 0.12) {
		vec3 hq = start + ray * sh;
		vec3 gv = texture(veils, vec2(dot(hq, vec3(0.7, 0.1, -0.7)), dot(hq, vec3(0.3, 0.9, 0.3)) * 0.4) * 0.45 + seed).rgb;
		float mask = smoothstep(0.5, 0.72, gv.r) * smoothstep(0.05, 0.3, abs(dd)) * (1.0 - smoothstep(0.92, 1.0, shape(hq, ys)));
		vec3 rr = frame * reflect(ray, sn);
		float hue = fract(gv.g * 1.9 + seed + dot(rr, vec3(0.5, 0.7, 0.2)));
		vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (hue + vec3(0.0, 0.33, 0.67)));
		bodycol += trans * mask * (rainbow * 0.22 + vec3(0.35) * gv.b) * (0.3 + 0.9 * max(0.0, rr.y + 0.2));
	}
	// the face: its fresnel reflection of the studio, the striations' ridges glinting
	float ang = abs(dot(normal, VIEW));
	float f = sq(1.0 - ang);
	float fresnel = 0.045 + 0.7 * f * f;
	vec3 rr = reflect(-VIEW, normal);
	float ridge = prism_face ? smoothstep(0.55, 1.0, stri) * 0.35 : 0.0;
	vec3 spec = soft_boxes(rr) * fresnel * (0.85 + ridge);
	spec += vec3(0.06, 0.07, 0.09) * f;
	if (film > 0.0) {
		// a thin film on the faces (an aura): its colours in what the faces reflect, a breath of them on the body
		float hh = fract(f * 1.3 + dot(cell.xyz, vec3(0.09, 0.05, 0.08)) + seed + ang * 0.6);
		vec3 rb = 0.5 + 0.5 * cos(6.2831 * (hh + vec3(0.0, 0.33, 0.67)));
		spec = mix(spec, spec * rb * 1.8, clamp(film, 0.0, 1.0));
		spec += rb * film * 0.035 * (0.4 + f);
		bodycol *= mix(vec3(1.0), 0.75 + 0.5 * rb, 0.25 * clamp(film, 0.0, 1.0));
	}
	float ao = COLOR.a;
	vec3 col = bodycol * (0.4 + 0.6 * ao) + spec * (0.35 + 0.65 * ao);
	if (hue_shift != 0.0) {
		float ha = hue_shift * 6.2831853;
		vec3 k = vec3(0.57735);
		col = max(vec3(0.0), col * cos(ha) + cross(k, col) * sin(ha) + k * dot(k, col) * (1.0 - cos(ha)));
		col += vec3(0.02) * abs(sin(ha));
	}
	ALBEDO = col;
	ALPHA = 1.0;
}
