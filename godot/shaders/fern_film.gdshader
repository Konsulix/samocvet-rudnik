shader_type spatial;
// The film of a fossil leaf on its split slab (SpecFern): a frond of pinnules, ginkgo fans, dawn-redwood sprigs, a
// horsetail, a palm fan, Annularia's star whorls or a strip of scale-tree bark — and now and then a dragonfly or a little
// fish beside them — laid flat a hair above the stone. Flat in the mesh, in RELIEF here: every part has its own height
// (a domed pinnule with its veins pressed in, a creased palm segment, the cushions of the bark), and the normal follows
// it, so as the slab rocks the light rakes across the leaf and it comes up off the stone. The counterpart is the same
// relief turned inside out.
// UV.x runs along a blade from its base to its tip, UV.y across it (-1..1); UV2.x is how far along the whole plant (0 at
// its base), for the legendary wave; COLOR.r 1 = stem, COLOR.g a random per blade, COLOR.b the part (x10):
// 0 blade, 6 a plant from a scan (UV its picture), 3 palm segment, 4 insect body, 5 fan (ginkgo, a fin, the tail), 7 bark (UV in cushion units), 8 wing, 9 fish.
// film: 0 carbon (glossy black on grey mudstone), 1 pyrite (gold, glittering), 2 silver (pale pyrophyllite on black
// shale), 3 iron (rusty orange on buff stone), 4 cast (the stone itself, only the relief), 5 kaolinite (chalk-white on a
// rusty nodule), 6 brown (Green River: dark brown on cream limestone), 7 nacre (the leaf turned to ammolite: plates of
// thin-film fire on a dark film), 8 opal (the leaf replaced by precious opal, its play of colour sliding as it turns).
render_mode cull_disabled;

uniform vec3 film_col : source_color = vec3(0.1, 0.09, 0.08);
uniform vec3 stone_col : source_color = vec3(0.55, 0.52, 0.48);
uniform int film = 0;
uniform float mould = 0.0;
uniform float spring = 0.0;
uniform float life = 1.0;      // (15.12) the card's spring (CardSpring): 1 alive and green, 0 back to its carbon film    // the legendary "spring": light runs up the veins and the leaf greens as if alive
uniform float seed = 0.0;
uniform float relief = 1.0;
uniform float fire_h = 0.3;     // nacre and opal: the main colour of the fire (0 red .. 1 violet)
// ON A ROCK (rocky 1): the film is not a sheet on the stone but a stain and a print IN it. The fragment is the rock
// itself, worked out exactly as the generator's rock shader does (the same photo scan in the same rock coordinates —
// CUSTOM0 holds each point's place in the rock's frame before it was held up to the viewer, lean_a — the same colour,
// normal map and roughness), then darkened, rusted or whitened where the leaf lay, the leaf's lines pressed in. Towards
// its edges and where it flaked off (peel) the leaf fades into plain rock, so there is no edge to it at all.
uniform float rocky = 0.0;
uniform float scan_grey = 0.0;   // as the rock's: its photo taken grey
uniform sampler2D scan_diff : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D scan_nrm : filter_linear_mipmap, repeat_enable;
uniform sampler2D scan_rough : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 rock_col = vec3(0.3);   // the rock's own colour (linear), as its shader has it
uniform float lean_a = 0.9;
uniform float ao_k = 1.12;           // the rock's vertex shading, on average, up on its top
uniform mat3 to_film = mat3(1.0);    // a direction in the rock's frame -> in the film's
uniform float peel = 0.0;
// (16.12) a plant from a scan (part 6): R where the plant is (soft at its edge), G its relief (0.5 flat), B its own lines
uniform sampler2D print_tex : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float print_lines = 0.4;
// (16.12, playtest: «too perfect») how much of a scanned plant was lost: patches gone, the film worn down to a bare
// impression in places; COLOR.a of its sheet is how far inside the slab (it stops raggedly at the broken edge)
uniform float frag = 0.3;   // a scanned plant: how strongly its own lines (veins, ribs, cushions) show in the film

varying vec3 v_op;
varying vec3 v_cam;
varying vec3 v_wp;
varying vec3 v_rp;

#include "res://shaders/opal.gdshaderinc"

// the distance to the nearest cell wall of a jittered grid (a wing's net of veins)
float cells(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + vec2(h3(vec3(i + o, 3.1)), h3(vec3(i + o, 7.7))) * 0.8 + 0.1;
			float d = length(c - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}
float line(float x, float w) { return 1.0 - smoothstep(0.0, w, abs(fract(x) - 0.5) * 2.0); }

void vertex() {
	v_op = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// (the rock's coordinates are taken after it is held up to the viewer: turned about x by lean_a)
	float ca = cos(lean_a);
	float sa = sin(lean_a);
	v_rp = vec3(CUSTOM0.x, CUSTOM0.y * ca - CUSTOM0.z * sa, CUSTOM0.y * sa + CUSTOM0.z * ca);
}

void fragment() {
	// the film is flat: its normal is the leaf's own up, turned to face the eye. Not trusted to the face's winding — the
	// counterpart is mirrored, and on iPhone (Metal) one of the two halves came out back-facing, lit from below, black.
	// (the film lies over the rock's relief: its normal is the rock's there, from the mesh, turned to the eye whichever way
	// the face winds — the counterpart is mirrored)
	vec3 n = normalize(dot(NORMAL, VIEW) < 0.0 ? -NORMAL : NORMAL);
	vec3 n0 = n;
	float stem = step(0.5, COLOR.r);
	int part = int(COLOR.b * 10.0 + 0.5);
	float ay = abs(UV.y);
	float rnd = COLOR.g;
	// --- the relief: h the height (0..~1), marks the dark lines and spots drawn into the film, amp its height in model units
	float h = 0.0;
	float marks = 0.0;
	float amp = 0.004;
	float edge = 0.0;
	float wing = 0.0;
	float pcv = 1.0;
	float pmb = 0.5;   // a scanned plant's own lines, 0.5 none, above lighter, below darker     // how much of a scanned plant is here
	if (stem > 0.5) {
		// a stem: round, with fine ribs along it (a horsetail's broad stem shows them well)
		h = sqrt(max(0.0, 1.0 - ay * ay)) * 0.85 + 0.08 * cos(UV.y * 9.0);
		marks = 0.15 * line(UV.y * 2.0 + 0.5, 0.25);
		amp = 0.005;
	} else if (part == 2) {
		// a whole pinna (Mazon Creek style): one ribbon, its margin cut into rounded lobes — the pinnules grown together —
		// each lobe domed with its own little midvein, the pinna's midrib pressed in down the middle
		float nl = max(COLOR.a * 64.0, 1.0);
		float lob = fract(UV.x * nl);
		float prof = 0.5 + 0.5 * pow(max(sin(3.14159 * lob), 0.0), 0.6);
		if (ay > prof) discard;
		float yl = ay / prof;
		float mid = 1.0 - smoothstep(0.0, 0.1, ay);
		float lv = (1.0 - smoothstep(0.0, 0.06, abs(lob - 0.5 - 0.15 * yl))) * smoothstep(0.1, 0.25, ay) * (1.0 - smoothstep(0.8, 1.0, yl));
		float sinus = 1.0 - smoothstep(0.0, 0.08, min(lob, 1.0 - lob));
		h = sqrt(max(0.0, 1.0 - yl * yl)) * (0.55 + 0.25 * sin(3.14159 * lob)) - 0.35 * mid - 0.15 * sinus * yl;
		marks = max(mid * 0.9, max(lv * 0.6, sinus * smoothstep(0.3, 0.6, yl) * 0.5));
		edge = smoothstep(0.82, 1.0, yl) * 0.5;
		amp = 0.0035;
	} else if (part == 3) {
		// a palm segment: folded along its middle like a pleat, finely striate, the edges thin
		h = (1.0 - ay) * 0.9;
		marks = 0.3 * line(UV.y * 1.5 + 0.5, 0.15) + 0.25 * (1.0 - smoothstep(0.0, 0.06, ay));
		edge = smoothstep(0.85, 1.0, ay);
		amp = 0.005;
	} else if (part == 4) {
		// an insect's body: rounded, in rings
		h = sqrt(max(0.0, 1.0 - ay * ay)) * (0.7 + 0.3 * abs(sin(UV.x * 3.14159 * 9.0)));
		marks = 0.6 * (1.0 - smoothstep(0.0, 0.25, abs(sin(UV.x * 3.14159 * 9.0))));
		edge = smoothstep(0.7, 1.0, ay);
		amp = 0.005;
	} else if (part == 5) {
		// a fan (ginkgo, a fin, a fish's tail): its veins fork out from the stalk as fine ridges, the blade rising from it
		float fv = line(UV.y * (9.0 + UV.x * 9.0) + rnd, 0.3);
		h = 0.45 * smoothstep(0.0, 0.3, UV.x) + 0.3 * fv * smoothstep(0.05, 0.25, UV.x);
		marks = 0.6 * fv * smoothstep(0.08, 0.25, UV.x);
		edge = smoothstep(0.85, 1.0, UV.x) + smoothstep(0.92, 1.0, ay);
		amp = 0.0035;
	} else if (part == 7) {
		// scale-tree bark: spiral rows of diamond leaf-cushions, each domed and keeled, its leaf scar a little above the
		// middle, the grooves between them narrow, every cushion a little different
		vec2 p = UV;
		vec2 ab = vec2(p.x * 0.5 + p.y * 0.5, p.x * 0.5 - p.y * 0.5);
		vec2 f = fract(ab);
		vec2 id = floor(ab);
		float hc = h3(vec3(id, 1.0 + seed));
		vec2 q = abs(f - 0.5) * 2.0;
		float d = max(q.x, q.y) * (0.92 + 0.12 * hc);
		float keel = (1.0 - smoothstep(0.0, 0.05, abs(f.x - f.y))) * (1.0 - smoothstep(0.55, 0.85, d));
		vec2 sc = (f - vec2(0.62, 0.62));
		float sd = length(vec2(sc.x + sc.y, (sc.x - sc.y) * 1.8));
		float scar = 1.0 - smoothstep(0.1, 0.15, sd);
		h = (1.0 - pow(max(min(d, 1.0), 0.0), 2.5)) * (0.7 + 0.35 * hc) + scar * 0.2 + keel * 0.12;
		marks = 0.9 * smoothstep(0.86, 0.98, d) + 0.6 * scar * (1.0 - smoothstep(0.04, 0.08, sd)) + 0.25 * keel;
		// the broken edge of the bark: thin and darker
		edge = smoothstep(0.82, 1.0, abs(UV2.x - 0.5) * 2.0) * 0.5;
		amp = 0.012;
	} else if (part == 8) {
		// a wing: a fine net of veins, the long veins along it, a dark stigma near the tip of the leading edge
		float net = 1.0 - smoothstep(0.0, 0.09, cells(vec2(UV.x * 20.0, UV.y * 5.0) + rnd * 7.0));
		float longv = line(UV.y * 2.5 + 0.25, 0.12) * smoothstep(0.0, 0.1, UV.x);
		// (the leading edge is UV.y -1, or +1 when the blade was laid the other way round: COLOR.a 0)
		float yl = COLOR.a > 0.5 ? UV.y : -UV.y;
		float stig = (1.0 - smoothstep(0.0, 0.05, abs(UV.x - 0.82))) * smoothstep(0.55, 0.75, -yl);
		h = 0.25 + 0.5 * max(net, longv) + 0.4 * smoothstep(0.75, 1.0, ay);
		marks = 0.55 * max(net, longv) + 0.9 * stig;
		edge = smoothstep(0.85, 1.0, ay) + smoothstep(0.93, 1.0, UV.x);
		wing = 1.0 - max(net, longv);
		amp = 0.0018;
	} else if (part == 9) {
		// a little fish on its side: a domed body, the backbone, ribs sweeping back, a head with its eye and gill cover
		float body = sqrt(max(0.0, 1.0 - ay * ay));
		float spine = (1.0 - smoothstep(0.0, 0.07, abs(UV.y + 0.05))) * smoothstep(0.2, 0.25, UV.x) * (1.0 - smoothstep(0.9, 0.98, UV.x));
		float ribs = line(UV.x * 26.0 + ay * 1.2, 0.3) * smoothstep(0.24, 0.3, UV.x) * (1.0 - smoothstep(0.62, 0.7, UV.x)) * smoothstep(0.1, 0.25, ay) * (1.0 - smoothstep(0.75, 0.9, ay));
		float vert = line(UV.x * 40.0, 0.4) * spine;
		float eye = length(vec2((UV.x - 0.075) * 5.0, UV.y + 0.1));
		float ring = 1.0 - smoothstep(0.0, 0.08, abs(eye - 0.22));
		float gill = 1.0 - smoothstep(0.0, 0.025, abs(UV.x - 0.2 - 0.04 * UV.y * UV.y));
		float scales = line(UV.x * 34.0 + ay * 2.0, 0.2) * line(UV.x * 34.0 - ay * 2.0, 0.2) * 0.4;
		h = body * 0.7 + 0.35 * spine + 0.18 * ribs + 0.2 * ring - 0.2 * step(eye, 0.16);
		marks = 0.7 * spine + 0.5 * ribs + 0.4 * vert + 0.8 * ring + 0.5 * gill + 0.2 * scales;
		edge = smoothstep(0.75, 1.0, ay);
		amp = 0.006;
	} else if (part == 10) {
		// a concretion's rind: rust soaking in from the rim, in bands, patchy
		float tr = UV.x;
		pcv = smoothstep(0.66, 0.92, tr) * (0.7 + 0.3 * vn(v_rp * 7.0 + seed)) + 0.35 * (1.0 - smoothstep(0.0, 0.05, abs(tr - 0.6 - 0.04 * vn(v_rp * 3.0))));
		h = 0.0;
		marks = 0.0;
		edge = 0.0;
		amp = 0.0;
	} else if (part == 6) {
		// a plant from a scan of a real slab: its shape, its relief, its own fine lines (veins, ribs, leaf scars)
		vec3 pm = texture(print_tex, UV).rgb;
		pcv = pm.r;
		pmb = pm.b;
		if (pcv < 0.03) discard;
		h = clamp(0.2 + (pm.g - 0.5) * 2.6, 0.0, 1.0);
		marks = clamp((pm.b - 0.5) * 1.8, 0.0, 1.0);
		edge = (1.0 - smoothstep(0.15, 0.75, pcv)) * 0.3;
		amp = 0.004;
	} else {
		// a pinnule, a needle, a horsetail leaf: domed, the midrib and the side veins pressed into it
		float mid = 1.0 - smoothstep(0.0, 0.12, ay);
		float side = (1.0 - smoothstep(0.0, 0.18, abs(fract(UV.x * 7.0 - ay * 1.6 + rnd * 3.0) - 0.5) * 2.0)) * smoothstep(0.08, 0.2, ay);
		h = sqrt(max(0.0, 1.0 - ay * ay)) * 0.75 - 0.4 * mid - 0.2 * side;
		marks = max(mid, side * 0.7);
		edge = smoothstep(0.82, 1.0, ay) * 0.5;
		amp = 0.004;
	}
	// a cast is nothing but its relief: give it more
	if (film == 4) amp *= 1.6;
	// the rock under it, as its own shader makes it
	vec3 rk = vec3(0.0);
	float s_rough = 0.8;
	float cover = 1.0;
	if (rocky > 0.5) {
		vec2 sp = v_rp.xz * 1.3;
		vec3 sd = texture(scan_diff, sp).rgb;
		sd = mix(sd, vec3(dot(sd, vec3(0.3, 0.5, 0.2))), scan_grey);
		rk = pow(max(mix(sd * 0.8, sd * rock_col / 0.3, 0.75), vec3(0.0)), vec3(1.15)) * ao_k;
		s_rough = texture(scan_rough, sp).r;
		vec3 ty = texture(scan_nrm, sp).xyz * 2.0 - 1.0;
		vec3 ns = normalize(vec3(ty.x, abs(ty.z), ty.y));
		vec3 s_nv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(to_film * ns, 0.0)).xyz);
		if (dot(s_nv, VIEW) < 0.0) s_nv = -s_nv;
		n = s_nv;
		// the leaf fades into the rock at its edges and where it flaked away in little islands
		float fk = vn(v_rp * 26.0 + seed) * 0.6 + vn(v_rp * 80.0 + seed) * 0.4;
		cover = (1.0 - 0.75 * clamp(edge, 0.0, 1.0)) * smoothstep(0.0, 0.12, fk - peel * 0.3);
		if (part == 10) cover = clamp(pcv, 0.0, 1.0);
		if (part == 6) {
			cover = smoothstep(0.04, 0.75, pcv) * smoothstep(0.0, 0.12, fk - peel * 0.15);
			// stopped by the slab's broken edge, raggedly
			float ea = COLOR.a + (vn(v_rp * 30.0 + seed) - 0.5) * 0.5;
			if (ea < 0.25) discard;
			cover *= smoothstep(0.25, 0.7, ea);
			// whole patches of it gone with the stone that split off, their edges ragged
			float lost = fbm(v_rp * 2.4 + seed * 0.37) + (vn(v_rp * 18.0 + seed) - 0.5) * 0.12;
			cover *= smoothstep(frag * 0.6 - 0.03, frag * 0.6 + 0.03, lost);
			// where nothing of it is left the stone below shows itself (the sheet's copy of the rock missed the face's
			// own shading — a nodule's darker rings — and showed as pale patches)
			if (cover < 0.015) discard;
		}
		amp *= film == 4 ? 1.8 : 0.6;
		// a mineral film (pyrite, ammolite, opal) is smooth over the rock's grain: glossy on the scan's rough normals it
		// glittered in white specks
		if (film == 1 || film == 7 || film == 8) n = normalize(mix(n, n0, 0.85 * cover));
	} else if (peel > 0.0) {
		// the film flaked off in little islands, more of it towards its thin edges: the rock shows through
		float fk = vn(v_wp * 26.0 + seed) * 0.6 + vn(v_wp * 80.0 + seed) * 0.4;
		if (fk < peel * (0.28 + 0.45 * clamp(edge, 0.0, 1.0)) - 0.05 * stem) discard;
	}
	// off the rock a scanned plant has a hard edge where its picture says (soft only where it lies in the rock)
	if (rocky < 0.5 && part == 6 && pcv < 0.45 + 0.15 * vn(v_op * 160.0 + seed)) discard;
	// the counterpart is the other side of the same print: what stood up is pressed in
	if (mould > 0.5) h = 1.0 - h;
	float hw = h * amp * relief * length(MODEL_MATRIX[1].xyz);
	// bump: tilt the normal by the height's slope on screen
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float dhx = dFdx(hw);
	float dhy = dFdy(hw);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	if (abs(det) > 1e-12) {
		vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
		vec3 nb = abs(det) * n - grad;
		if (dot(nb, nb) > 1e-20) n = normalize(nb);
	}
	NORMAL = n;

	// (fine mottling fades where it is finer than a pixel)
	float mpx = length(fwidth(v_op)) * 90.0;
	float mott = mix(vn(v_op * 90.0 + seed), 0.5, smoothstep(0.3, 0.6, mpx)) * 0.6 + vn(v_op * 23.0 + seed) * 0.4;
	// hollows hold shadow, the high places catch light
	float cav = 0.84 + 0.16 * clamp(h, 0.0, 1.0);
	// bark is mostly carbon-darkened stone, its cushions deep
	if (part == 7) {
		cav = 0.55 + 0.45 * clamp(h, 0.0, 1.0);
		marks *= 1.3;
	}
	vec3 c = film_col;
	float metal = 0.0;
	float rough = 0.35;
	float spec = 0.5;
	float glit = 0.0;      // how much it sparkles, grain by grain
	// a grain of the film: its own little facet, tilted at random — when one turns to the eye it flashes
	vec3 cell = floor(v_op * 380.0) + seed;
	vec3 t1 = normalize(dpx - n * dot(dpx, n));
	vec3 t2 = cross(n, t1);
	vec3 fn = normalize(n + t1 * (h3(cell) - 0.5) * 0.9 + t2 * (h3(cell + 9.1) - 0.5) * 0.9);
	float flash = smoothstep(0.965, 0.995, dot(fn, VIEW));
	// (16.12, «pyrite shimmers»: the grains are finer than a pixel on a card and flashed on and off frame by frame as it
	// rocked — like the pyritized trilobite's before) a grain smaller than ~2 pixels fades to its average instead
	float gpx = length(fwidth(v_op)) * 380.0;
	flash *= 1.0 - smoothstep(0.3, 0.6, gpx);
	if (film == 0) {
		// carbon: glossy jet-black with a brown-bronze sheen, the veins a shade browner, the edges thickest and darkest
		c = film_col * (0.8 + 0.5 * mott) + vec3(0.06, 0.04, 0.02) * marks;
		rough = 0.42 + 0.2 * mott;
		spec = 0.4;
	} else if (film == 1) {
		// pyrite: brassy gold in tiny crystals that flash as the slab turns, darker veins, a rainbow tarnish here and there
		c = film_col * (0.75 + 0.4 * mott) * (1.0 - 0.3 * marks);
		// rusted to limonite in brown blotches here and there
		c = mix(c, vec3(0.2, 0.09, 0.03) * (0.7 + 0.6 * mott), 0.45 * smoothstep(0.62, 0.8, vn(v_op * 6.0 + seed + 11.0)));
		float tar = smoothstep(0.55, 0.8, vn(v_op * 14.0 + seed + 3.0));
		c = mix(c, c * vec3(0.7, 0.8, 1.25), tar * 0.5);
		metal = 0.9;
		rough = 0.3;
		glit = 1.0;
		// (a dark studio leaves bare metal dull: the gold glows a little on its own)
		EMISSION = film_col * 0.07 * cav;
	} else if (film == 2) {
		// silver: pale, pearly, with a soft sheen across it, the veins whiter, a faint glitter of mica
		c = film_col * (0.82 + 0.25 * mott) + vec3(0.12) * marks;
		metal = 0.45;
		rough = 0.3;
		spec = 0.8;
		glit = 0.35;
	} else if (film == 3) {
		// iron: rusty orange to brown, darker veins, matte
		c = film_col * (0.7 + 0.5 * mott) * (1.0 - 0.35 * marks);
		rough = 0.75;
		spec = 0.3;
	} else if (film == 4) {
		// a cast: the stone itself, a shade warmer where the leaf lay, the lines of it drawn in shadow
		c = stone_col * (0.86 + 0.12 * mott) * vec3(1.02, 0.97, 0.9) * (1.0 - 0.25 * marks);
		if (part == 7) c *= vec3(0.62, 0.58, 0.54);
		rough = 0.7;
		spec = 0.4;
	} else if (film == 5) {
		// kaolinite: chalky white, faintly glittering, a little rust soaked into it
		c = film_col * (0.85 + 0.2 * mott) * (1.0 - 0.18 * marks);
		c = mix(c, vec3(0.75, 0.45, 0.22), 0.25 * smoothstep(0.5, 0.85, vn(v_op * 9.0 + seed)));
		rough = 0.6;
		spec = 0.45;
		glit = 0.25;
	} else if (film == 7) {
		// nacre: the leaf turned to ammolite. (16.12, playtest: a solid acid blot read as a bug) Not a sheet of fire: a
		// dark film whose plates catch fire only along the plant's own pattern (its veins, ribs, cushions) and in
		// patches; the fire's colours softened, sliding with the angle
		// (the pattern read off the picture's coarser levels: its fine grain made the fire speckle like glitter)
		vec3 pz = textureLod(print_tex, UV, 1.5).rgb;
		float pat = part == 6 ? clamp(0.3 + 3.2 * (pz.b - 0.5) + 1.4 * (pz.g - 0.5), 0.0, 1.0) : 1.0;
		float patch = smoothstep(0.4, 0.62, vn(v_op * 5.0 + seed));
		float fk = pat * (0.3 + 0.7 * patch);
		// (broad plates, their colours close: a mosaic of tiny cells read as glitter)
		vec3 pl = vor2(v_op.xz * 5.0 + seed);
		float crack = 1.0 - smoothstep(0.0, 0.025, pl.y);
		float th = fire_h + (pl.z - 0.5) * 0.16 + (fbm(v_op * 2.0 + seed) - 0.5) * 0.22 + (1.0 - abs(dot(n, VIEW))) * 0.45 + TIME * 0.015;
		vec3 fire = lin(spectral(th));
		fire = mix(vec3(dot(fire, vec3(0.3, 0.55, 0.15))), fire, 0.7);
		vec3 dark = vec3(0.03, 0.025, 0.02) * (0.85 + 0.3 * vn(v_op * 12.0 + seed));
		c = mix(dark, fire * 0.8, fk * 0.85) * (1.0 - 0.6 * crack * fk) * (1.0 - 0.3 * marks);
		metal = 0.45 * fk;
		rough = mix(0.4, 0.18, fk);
		spec = 0.6;
		EMISSION = fire * 0.06 * fk * (1.0 - crack);
	} else if (film == 8) {
		// opal: the leaf's shape in precious opal — a dark body, its fire following the plant's pattern, in clouds and
		// flakes that slide as it turns; elsewhere the plain dark potch
		vec3 pz = textureLod(print_tex, UV, 1.5).rgb;
		float pat = part == 6 ? clamp(0.35 + 3.0 * (pz.b - 0.5) + 1.2 * (pz.g - 0.5), 0.0, 1.0) : 1.0;
		float fk = pat * (0.35 + 0.65 * smoothstep(0.38, 0.62, vn(v_op * 4.0 + seed + 7.0)));
		vec3 v = normalize(v_cam - v_op);
		float gl;
		vec3 fire = opal_play(v_op * 3.0, v, vec3(0.0, 1.0, 0.0), fire_h, 0.3, seed, TIME * 0.2, 1.6, 0.6, 1.0, gl);
		c = opal_body_col(0, v_op, seed) * (1.0 - 0.3 * marks) + fire * 0.4 * fk;
		rough = 0.12;
		spec = 0.6;
		EMISSION = fire * 0.18 * fk;
	} else {
		// Green River brown: a thin dark-brown film, thinner and warmer at its edges, the veins darker
		c = film_col * (0.75 + 0.45 * mott) * (1.0 - 0.3 * marks);
		c = mix(c, film_col * 1.9, 0.35 * edge);
		rough = 0.62;
		spec = 0.35;
	}
	c *= cav;
	if (film != 4) c *= 1.0 - edge * (film == 2 || film == 5 ? 0.45 : 0.4);
	if (film >= 7) EMISSION *= 1.0 - edge * 0.6;
	// a wing's membrane: a faint rainbow that shifts as it turns
	if (wing > 0.0) {
		float k = dot(n, VIEW) * 3.0 + UV.x * 2.0 + rnd * 4.0;
		vec3 rb = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + k));
		c = mix(c, c * 0.6 + rb * 0.35 * (0.3 + 0.7 * max(max(c.r, c.g), c.b) + 0.3), 0.45 * wing);
		EMISSION += rb * 0.025 * wing;
	}
	if (mould > 0.5) {
		// the counterpart: what the leaf left on the other half — a duller, thinner print
		c = mix(c, c * 0.6 + stone_col * 0.25, 0.6);
		metal *= 0.5;
		rough = mix(rough, 0.6, 0.6);
		glit *= 0.4;
	}
	if (rocky > 0.5) {
		// IN the rock: its own colour and grain, stained where the leaf lay
		float k = cover * (mould > 0.5 ? 0.85 : 1.0);
		// (a scanned plant) the film worn off in places down to the bare impression it left: the stone, its lines pressed in
		float worn = 0.0;
		if (part == 6) worn = (1.0 - smoothstep(0.38, 0.6, fbm(v_rp * 5.0 + seed * 1.3 + 4.0))) * clamp(frag * 1.4, 0.1, 0.5);
		float lum = dot(rk, vec3(0.3, 0.55, 0.15));
		vec3 st = rk;
		float sr = s_rough;
		if (film == 0) {
			// carbon: the rock blackened, the veins a little less so, a dull sheen
			st = rk * vec3(0.06, 0.052, 0.046) * (1.0 + 0.9 * marks) + vec3(0.006, 0.005, 0.004);
			sr = 0.3;
		} else if (film == 3) {
			// iron: soaked rusty orange-brown, darker along the veins
			st = rk * vec3(0.56, 0.32, 0.18) * (0.75 + 0.5 * mott) * (1.0 - 0.35 * marks);
			if (part == 10) st *= vec3(0.62, 0.55, 0.5);   // a concretion's rind: deep iron, darker than the stone
			sr = s_rough;
		} else if (film == 6) {
			// Green River brown: a warm brown stain, veins darker
			st = rk * vec3(0.5, 0.3, 0.17) * (1.0 - 0.3 * marks);
			sr = mix(s_rough, 0.55, 0.5);
		} else if (film == 4) {
			// a cast: the rock itself, only its print — a shade darker where it lay, the lines darker still
			st = rk * vec3(0.52, 0.48, 0.43) * (1.0 - 0.5 * marks);
		} else if (film == 2) {
			// silver: pale pyrophyllite over the dark rock, the grain still in it
			st = mix(rk, vec3(0.5, 0.52, 0.54) * (0.6 + 0.8 * lum / max(0.05, dot(rock_col, vec3(0.33)) * 1.4)), 0.75) + vec3(0.06) * marks;
			sr = 0.35;
			metal = 0.35 * k;
		} else if (film == 5) {
			// kaolinite: chalky white soaked into the rock
			st = mix(rk, vec3(0.78, 0.76, 0.72) * (0.7 + 0.6 * lum / max(0.05, dot(rock_col, vec3(0.33)) * 1.4)), 0.62) * (1.0 - 0.2 * marks);
			sr = 0.7;
		} else {
			// minerals that replaced the leaf (pyrite, ammolite, opal): themselves, the rock's grain only faintly through
			st = c * mix(vec3(1.0), rk / max(vec3(0.02), vec3(dot(rock_col, vec3(0.33)) * 1.3)), 0.15);
			sr = rough;
		}
		st *= mix(1.0, cav, 0.8);
		// pyrite grew in clumps and grains, not a sheet of gold: between them the bare impression
		// (the plant's own lines and ribs keep their gold: the gaps open between them)
		if (film == 1 && part == 6) worn = max(worn, (1.0 - smoothstep(0.22, 0.45, vn(v_rp * 22.0 + seed) * 0.7 + mix(vn(v_rp * 60.0 + seed), 0.5, smoothstep(0.3, 0.6, length(fwidth(v_rp)) * 60.0)) * 0.3)) * (1.0 - clamp(3.0 * (pmb - 0.5), 0.0, 1.0)));
		// the bare impression: the stone pressed and darkened where the leaf lay, its lines darker still
		vec3 imp = rk * mix(1.0, cav, 0.9) * (1.0 - 0.5 * marks) * (film == 4 ? 0.85 : 0.72);
		st = mix(st, imp, worn);
		// a scanned plant's own lines, drawn halfway back to the stone: they show whatever the film
		if (part == 6) st = mix(st, mix(st, rk, 0.55), clamp(print_lines * (0.12 + 3.0 * (pmb - 0.5)), 0.0, 1.0));
		c = mix(rk, st, k);
		rough = mix(s_rough, sr, k);
		metal *= k * (1.0 - worn);
		spec = mix(0.5, spec, k);
		EMISSION *= k;
		glit *= k * (1.0 - worn);
		EMISSION *= 1.0 - worn;
	}
	if (glit > 0.0) {
		vec3 gc = film == 1 ? vec3(1.0, 0.85, 0.5) : vec3(0.95, 0.95, 1.0);
		EMISSION += gc * flash * glit * 1.4;
		rough = mix(rough, 0.08, flash * glit);
	}
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (spring > 0.0) {
		// light running up the plant from its base, again and again, through the veins; the film greens under it
		float w = fract(UV2.x * 1.3 - TIME * 0.22);
		float pulse = smoothstep(0.0, 0.08, w) * (1.0 - smoothstep(0.08, 0.35, w));
		float alive = 0.5 + 0.5 * sin(TIME * 0.6 + UV2.x * 3.0);
		// (only on the plant itself: a picture's sheet is bare stone round it)
		float sk = rocky > 0.5 ? cover : 1.0;
		// (a picture keeps its own pattern under the green: veins and cushions greener, the rest less)
		if (part == 6) sk *= clamp(0.45 + 2.2 * (pmb - 0.5), 0.15, 1.0);
		ALBEDO = mix(ALBEDO, vec3(0.1, 0.3, 0.06), (0.3 * alive + 0.5) * life * sk);
		EMISSION += vec3(0.45, 1.3, 0.35) * (pulse * (0.35 + 1.4 * marks + stem) + 0.06 * alive) * spring * (0.15 + 0.85 * life) * sk;
	}
}
