shader_type spatial;
render_mode unshaded, cull_back;
// (17.12) Pyrite's crystals (scripts/specimen/pyrite.gd): convex solids of flat faces, a brass mirror of the studio.
// Each face striated, its grooves perpendicular to its neighbours' (pyrite's own mark: on a cube's x face they run
// along z, on its y face along x, on its z face along y — the pyritohedron's faces are those grooves grown out), the
// grooves spread the reflection across them; tarnish in patches, a brown film darker where neighbours crowd it, with
// the film gene a rainbow; limonite rust from below. The sun's disc (kind 3): radiating fibres and growth rings.
// CUSTOM0: the point in the unit solid, w its kind (0 cube, 1 pyritohedron, 2 octahedron, 3 disc);
// CUSTOM1: the frame's rotation; COLOR: seed, kind / 8, dullness, exposure (contact shading); UV.y its size

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float film = 0.0;      // the iridescent tarnish (irid 0.6, aurora 1)
uniform float rust = 0.0;      // limonite
uniform float hue_shift = 0.0;
uniform vec3 brass = vec3(0.7, 0.54, 0.22);   // pyrite's reflectance (linear): pale brass, warm, not lemon

varying vec4 cell;
varying vec3 mp;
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
	mp = VERTEX;
}

float sq(float x) { return x * x; }
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

float window_light(vec3 dir, vec3 center, vec3 x_axis, vec2 extent, float softness) {
	vec2 st = abs(vec2(dot(dir, x_axis), dot(dir, cross(center, x_axis))));
	vec2 f = 1.0 - smoothstep(extent, extent + vec2(softness), st);
	return f.x * f.y * smoothstep(0.0, 0.38, dot(dir, center));
}

// the studio a metal face mirrors (view space): a dark room, a big warm softbox up left, a cool strip on the right,
// a thin top ring, a dim warm floor — a face turned to one of them flashes, one turned away goes near black
vec3 studio(vec3 r) {
	vec3 pc = normalize(vec3(-0.7, 0.55, 0.45));
	vec3 px = vec3(0.54, 0, 0.84);
	float panel = window_light(r, pc, px, vec2(0.22, 0.36), 0.06);
	// the softbox's frame and cross bars: a mirror face shows them sharp
	vec2 pst = vec2(dot(r, px), dot(r, cross(pc, px)));
	float bars = 1.0 - 0.75 * (1.0 - smoothstep(0.006, 0.016, abs(pst.x))) - 0.6 * (1.0 - smoothstep(0.006, 0.016, abs(pst.y - 0.08)));
	float strip = window_light(r, normalize(vec3(0.92, 0.1, 0.36)), vec3(0.36, 0, -0.93), vec2(0.035, 0.5), 0.02);
	float back = window_light(r, normalize(vec3(0.2, 0.35, -0.9)), vec3(0.98, 0, 0.2), vec2(0.3, 0.08), 0.05);
	float ring = smoothstep(0.8, 0.83, r.y) * (1.0 - smoothstep(0.9, 0.93, r.y));
	// small lamps: hard points a face catches as a glint
	float lamps = smoothstep(0.9985, 0.9995, dot(r, normalize(vec3(0.35, 0.8, 0.5)))) + smoothstep(0.9988, 0.9996, dot(r, normalize(vec3(-0.2, 0.4, 0.9))));
	// the room: a dark floor, a sharp horizon, a dim wall, a brighter ceiling — a face turned away a deep olive brass
	float horizon = smoothstep(-0.04, 0.02, r.y);
	// (a light tent above, as museum pyrites are shot: a face turned up or to the side burns pale brass)
	float room = mix(0.05, 0.28, horizon) + 0.55 * smoothstep(0.15, 0.9, r.y) - 0.12 * (1.0 - smoothstep(0.0, 0.1, abs(r.y - 0.08)));
	room *= 0.8 + 0.4 * smoothstep(-0.6, 0.6, r.x);
	return vec3(room) + vec3(0.95, 0.95, 1.0) * ring * 0.5
		+ vec3(1.05, 0.97, 0.88) * panel * bars * 3.2 + vec3(0.75, 0.88, 1.0) * strip * 2.6
		+ vec3(0.8, 0.8, 0.85) * back * 0.8 + vec3(1.0, 0.95, 0.85) * lamps * 4.0;
}

// tarnish as a film thickens on pyrite: brass, bronze, magenta, deep blue, a little teal at the thickest
vec3 film_col(float t) {
	t = clamp(t, 0.0, 1.0) * 4.0;
	vec3 c0 = vec3(1.0, 0.86, 0.55);
	vec3 c1 = vec3(0.95, 0.5, 0.22);
	vec3 c2 = vec3(0.78, 0.22, 0.62);
	vec3 c3 = vec3(0.22, 0.34, 1.0);
	vec3 c4 = vec3(0.25, 0.75, 0.75);
	return t < 1.0 ? mix(c0, c1, t) : t < 2.0 ? mix(c1, c2, t - 1.0) : t < 3.0 ? mix(c2, c3, t - 2.0) : mix(c3, c4, t - 3.0);
}

void fragment() {
	mat3 frame = mat3(east, up, north);
	vec3 normal = normalize(NORMAL);
	vec3 n = normalize(transpose(frame) * normal);
	float kind = cell.w;
	float seed = COLOR.r;
	float dull = COLOR.b;
	float ao = COLOR.a;
	float size = max(UV.y, 0.001);
	vec3 q = cell.xyz;
	vec3 an = abs(n);
	// the face's own axes: its dominant axis i, the grooves running along axis (i + 2) % 3
	vec3 run;
	if (an.x >= an.y && an.x >= an.z) run = vec3(0.0, 0.0, 1.0);
	else if (an.y >= an.z) run = vec3(1.0, 0.0, 0.0);
	else run = vec3(0.0, 1.0, 0.0);
	vec3 across = normalize(cross(n, run) + vec3(0.00001));
	vec2 fc = vec2(dot(q, across), dot(q, run));   // the face's coordinates
	vec3 vt = textureLod(veils, fc * 0.45 + seed * 3.1 + dot(n, vec3(0.3, 0.7, 0.1)), 1.5).rgb;
	vec3 vbig = textureLod(veils, fc * 0.08 + seed * 1.7 + dot(n, vec3(0.5, 0.2, 0.8)) * 0.4, 3.5).rgb;
	// the grooves: their count by the crystal's size (fine on a big one), wavering, some sharper ridges
	float dens = clamp(size, 0.02, 0.6) * 60.0 + 14.0;
	float x = fc.x * dens + (vt.r - 0.5) * 2.5 + fc.y * 0.4 * (vt.g - 0.5);
	float g1 = sin(x);
	float g2 = sin(x * 2.73 + 1.3 + vt.b * 3.0);
	float fw = fwidth(x);
	float fade = 1.0 - smoothstep(0.6, 2.2, fw);   // (finer than a pixel: no shimmer, the spread does it)
	float groove = (g1 * 0.7 + g2 * 0.3) * fade;
	float amp = kind < 0.5 ? 0.055 : kind < 1.5 ? 0.07 : kind < 2.5 ? 0.025 : 0.0;
	amp *= 0.65 + 0.7 * vbig.g;
	vec3 nl = n;
	// the sun: radiating fibres and its growth rings instead
	if (kind > 2.5) {
		float ang = atan(q.z, q.x);
		float rad = length(q.xz);
		vec3 tang = vec3(-sin(ang), 0.0, cos(ang));
		vec3 radial = vec3(cos(ang), 0.0, sin(ang));
		float fib = sin(ang * 120.0 + vt.r * 6.0 + rad * 3.0) * 0.6 + sin(ang * 47.0 + rad * 9.0) * 0.4;
		float rings = sin(rad * 70.0 + vt.g * 4.0);
		nl = normalize(n + tang * fib * 0.3 * (1.0 - smoothstep(0.7, 2.5, fwidth(ang * 120.0))) + radial * (rings * 0.05 + (rad - 0.5) * 0.25));
		across = tang;
	} else {
		// a face is never a perfect plane: a faint dome and the waves of its growth layers bend it, so the studio's
		// windows slide across it as the stone turns (a true plane mirrors one point of the room, one flat colour)
		vec2 wv = (vec2(vbig.r, vbig.b) - 0.5) * 0.22 + (vec2(vt.g, vt.r) - 0.5) * 0.06;
		float dome = kind < 1.5 ? 0.13 : 0.08;
		nl = normalize(n + across * (groove * amp + fc.x * dome + wv.x) + run * (fc.y * dome * 0.8 + wv.y));
	}
	vec3 nv = normalize(frame * nl);
	vec3 rr = reflect(-VIEW, nv);
	// the spread: a few samples across the grooves (an anisotropic blur) and a little all round where it is dull
	vec3 acr = normalize(frame * across);
	float spread = 0.03 + 0.07 * dull + 0.06 * (1.0 - ao);
	vec3 env = studio(rr) * 0.4 + studio(normalize(rr + acr * spread * 2.0)) * 0.2 + studio(normalize(rr - acr * spread * 2.0)) * 0.2
		+ studio(normalize(rr + cross(rr, acr) * spread)) * 0.1 + studio(normalize(rr - cross(rr, acr) * spread)) * 0.1;
	float cosv = clamp(dot(nv, VIEW), 0.0, 1.0);
	vec3 F = brass + (vec3(1.0) - brass) * pow(1.0 - cosv, 5.0);
	vec3 col = env * F;
	// a dim fill (a rough metal sees the room a little whatever its turn)
	col += brass * (0.03 + 0.05 * max(0.0, dot(nv, normalize(vec3(-0.4, 0.8, 0.45)))));
	// growth steps on a face: a sharp hairline where one rises off another (the hillock's square)
	// tarnish: patches of a brown film, more on a dull crystal and in the creases; with the film gene a rainbow
	float patch = smoothstep(0.55, 0.9, vbig.r * 0.6 + 0.6 * dull + 0.4 * (1.0 - ao));
	float thick = 0.15 + vbig.b * 0.9 + vt.g * 0.25 + (1.0 - cosv) * 0.3 + fract(seed * 3.3) * 0.3;
	vec3 brown = vec3(0.78, 0.62, 0.42);
	// (patches of it, the brass between: peacock pyrite, not a crystal dipped in oil) thicker in the creases and on the
	// dull crystals, its colours running gold → magenta → blue → green as the film thickens
	vec3 vf = textureLod(veils, fc * 0.1 + seed * 5.3 + dot(n, vec3(0.9, 0.3, 0.5)) * 0.6, 3.0).rgb;
	float fv = vf.r * 0.6 + vbig.g * 0.4 + 0.3 * (1.0 - ao) + 0.2 * dull;
	float lo = 0.8 - 0.26 * film;
	float irid = smoothstep(lo, lo + 0.28, fv) * film;
	thick = 0.2 + 0.75 * smoothstep(lo, lo + 0.45, fv) + (1.0 - cosv) * 0.12;
	vec3 tar = mix(vec3(1.0), brown, patch * 0.55);
	tar = mix(tar, film_col(thick) * 1.1, irid);
	col *= tar;
	// limonite: a rusty brown crust from below, matte, in streaks up the faces
	float stain = rust * smoothstep(0.5, 0.8, vt.b * 0.6 + vbig.r * 0.5 + (0.1 - mp.y) * 0.9 + (1.0 - ao) * 0.3);
	col = mix(col, vec3(0.16, 0.06, 0.018) * (0.6 + 0.6 * vt.g) * (0.5 + 0.5 * ao), stain * 0.85);
	// the sun: a bronze, thin-bladed thing, duller than a crystal's mirror, its fibres catching the light by turns
	if (kind > 2.5) {
		col *= vec3(0.84, 0.7, 0.48) * (0.6 + 0.4 * vt.g);
	}
	// the creases: where crystals grow into each other, the light does not reach
	col *= 0.25 + 0.75 * ao;
	if (hue_shift != 0.0) {
		float ha = hue_shift * 6.2831853;
		vec3 k = vec3(0.57735);
		col = max(vec3(0.0), col * cos(ha) + cross(k, col) * sin(ha) + k * dot(k, col) * (1.0 - cos(ha)));
	}
	ALBEDO = col;
}
