class_name RockKit
extends RefCounted
## Shapes the specimens are built from: crystals of each habit, chunky columns, soft lumps,
## host rock and cut stones. Ported from the prototype's specimen.js (crystalGeo, prismGeo, lumpGeo, makeRock, gemGeo).

static func rd(rng: Rng32) -> Vector3:
	return Vector3(rng.next() - 0.5, rng.next() - 0.5, rng.next() - 0.5).normalized()

static func _frac(x: float) -> float:
	return x - floor(x)

## wobble every vertex by a function of its position, so shared corners stay together
static func warp(g: Geo, rng: Rng32, amt: float, freq := 1.0) -> Geo:
	var ks := []
	for k in 5:
		ks.append([rd(rng) * (2.0 + rng.next() * 5.0) * freq, rng.next() * 6.3])
	for i in g.v.size():
		var p := g.v[i]
		var n := 0.0
		for kk in ks:
			n += sin(p.dot(kk[0]) + kk[1])
		g.v[i] = p * (1.0 + n * amt / 5.0)
	return g

## a truncated tetrahedron (sphalerite): the four big faces become hexagons, each corner a small triangle; f = how deep the cut
static func tetra(r: float, f: float) -> Geo:
	var c := [Vector3(1, 1, 1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1)]
	var cut := func(a: int, b: int) -> Vector3: return ((c[a] as Vector3).lerp(c[b], f)) * r * 0.58
	var g := Geo.new()
	var fan := func(pts: Array) -> void:
		for k in range(1, pts.size() - 1):
			g.v.append_array([pts[0], pts[k], pts[k + 1]])
	for skip in 4:
		var t := []
		for k in 4:
			if k != skip: t.append(k)
		fan.call([cut.call(t[0], t[1]), cut.call(t[1], t[0]), cut.call(t[1], t[2]), cut.call(t[2], t[1]), cut.call(t[2], t[0]), cut.call(t[0], t[2])])
	for a in 4:
		var t := []
		for k in 4:
			if k != a: t.append(cut.call(a, k))
		fan.call(t)
	return g.orient_out()

## galena: a cube with a few smaller cubes grown on its faces — the stepped terraces its crystals build; sunk a quarter in
static func cube_steps(rng: Rng32, s: float) -> Geo:
	var g := Geo.box(s, s * (0.92 + rng.next() * 0.16), s)
	var axes := [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.UP]
	for k in 1 + int(rng.next() * 3.0):
		var n: Vector3 = axes[int(rng.next() * axes.size())]
		var t := s * (0.4 + rng.next() * 0.35)
		var a := Vector3(n.y, n.z, n.x)
		var b := n.cross(a)
		var at := n * (s * 0.5 + t * (0.2 + rng.next() * 0.25) - t * 0.5)
		at += a * (s - t) * 0.5 * signf(rng.next() - 0.5) + b * (s - t) * 0.5 * (rng.next() * 2.0 - 1.0)
		var bx := Geo.box(t, t, t).translate(at.x, at.y, at.z)
		g.v.append_array(bx.v)
	return g.translate(0, s * 0.25, 0)

## wulfenite's tablet: a thin square plate, its rim bevelled to an edge all round (o.bevel, 0..0.5 of the half-width),
## the corners cut or not (o.cut 0..0.4), thin along z, in the xy plane about the origin; `w` the half-width, `th` half
## the thickness. Soup, wound outward
static func tablet(w: float, th: float, o := {}) -> Geo:
	var bev: float = o.get("bevel", 0.2)
	var cut: float = o.get("cut", 0.0)
	var ring := []
	for k in 4:
		var a := Vector2(1, 1).rotated(k * PI * 0.5)
		var b := Vector2(1, 1).rotated((k + 1) * PI * 0.5)
		if cut > 0.01:
			ring.append(a.lerp(b, cut * 0.5))
			ring.append(a.lerp(b, 1.0 - cut * 0.5))
		else:
			ring.append(a)
	var n := ring.size()
	var g := Geo.new()
	for side: float in [1.0, -1.0]:
		var c := Vector3(0, 0, th * side)
		for k in n:
			var p: Vector2 = ring[k]
			var q: Vector2 = ring[(k + 1) % n]
			var p1 := Vector3(p.x * w * (1.0 - bev), p.y * w * (1.0 - bev), th * side)
			var q1 := Vector3(q.x * w * (1.0 - bev), q.y * w * (1.0 - bev), th * side)
			var p0 := Vector3(p.x * w, p.y * w, 0)
			var q0 := Vector3(q.x * w, q.y * w, 0)
			g.v.append_array([c, p1, q1, p1, p0, q0, p1, q0, q1])
	return g.orient_out()

## alexandrite's cyclic twin (crystal "trilling"): a six-sided plate, `w` across the corners, `h` high, a V notch in the
## middle of every other side (the twin seams) and a shallower one in the rest, a low six-faced roof
static func trilling(w: float, h: float, rng: Rng32) -> Geo:
	var ring: Array = []
	for k in 6:
		var a := float(k) / 6.0 * TAU + PI / 6.0
		var b := float(k + 1) / 6.0 * TAU + PI / 6.0
		var p := Vector2(sin(a), cos(a)) * w
		var q := Vector2(sin(b), cos(b)) * w
		ring.append(p)
		var notch := (0.2 + rng.next() * 0.06) if k % 2 == 0 else (0.07 + rng.next() * 0.04)
		ring.append(p.lerp(q, 0.5) * (1.0 - notch))
	var n := ring.size()
	var y0 := -w * 0.25
	var ya := h + w * (0.1 + rng.next() * 0.06)
	var g := Geo.new()
	var top := Vector3(0, ya, 0)
	var bot := Vector3(0, y0, 0)
	for k in n:
		var p: Vector2 = ring[k]
		var q: Vector2 = ring[(k + 1) % n]
		# (the rim at the notches stands a touch lower: the twins' tops do not quite meet)
		var hp := h - (w * 0.05 if k % 2 == 1 else 0.0)
		var hq := h - (w * 0.05 if (k + 1) % 2 == 1 else 0.0)
		var p0 := Vector3(p.x, y0, p.y)
		var q0 := Vector3(q.x, y0, q.y)
		var p1 := Vector3(p.x, hp, p.y)
		var q1 := Vector3(q.x, hq, q.y)
		g.v.append_array([p0, q0, q1, p0, q1, p1, top, p1, q1, bot, q0, p0])
	g.orient_out(Vector3(0, h * 0.4, 0))
	# (stood up on an edge, its face tipped forward: seen from the side a twinned plate is a box, its star is on top —
	# so the face looks out, toward +z and up, and its lowest point is the foot)
	g.xform(Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3.ZERO))
	var lo := 1e9
	for p in g.v: lo = minf(lo, p.y)
	return g.translate(0, -lo - w * 0.2, 0)

## cfg: {h, tip, scepter, dt (both ends), cA, cB, zk (colour zoning)}
static func crystal(habit: String, rng: Rng32, cfg: Dictionary) -> Geo:
	var r := 0.32 * float(cfg.get("wk", 1.0))
	var h: float = float(cfg.get("h", 1.1)) * float(cfg.get("hk", 1.0))
	var tip: float = cfg.tip if cfg.get("tip") != null else 1.1 + rng.next() * 0.8
	# the beryls end flat
	if cfg.get("blunt", false) and habit == "prism": tip = 0.02
	var scep: bool = cfg.get("scepter", false)
	var dt: bool = cfg.get("dt", false)
	# (21.11, playtest: an emerald sceptre read as a hammer — a head twice the stem's width, flat-topped) the head a
	# third wider than the stem, flaring out over a short slope, and a blunt crystal's flat top bevelled
	var sc := 1.22 if scep else 1.0
	if scep and tip < 0.3: tip = 0.3
	var low := -r * tip if dt else 0.0
	var g: Geo
	if habit == "prism" or habit == "blade":
		g = Geo.lathe([Vector2(0, low), Vector2(r * 0.08 if dt else r, low if dt else 0.0), Vector2(r, 0), Vector2(r * (0.94 if scep else 1.0), h * 0.7),
			Vector2(r * sc, h * 0.78), Vector2(r * sc, h), Vector2(r * 0.08, h + r * tip), Vector2(0, h + r * tip)], 6)
	elif habit == "nailhead":
		# calcite's nailhead spar: a short six-sided prism under a low flat cap
		g = Geo.lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.45), Vector2(r * 0.1, h * 0.45 + r * 0.42), Vector2(0, h * 0.45 + r * 0.42)], 6)
	elif habit == "hexbevel":
		# apatite: a stubby six-sided prism, its flat end ringed with small sloping faces
		g = Geo.lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.72), Vector2(r * 0.66, h * 0.86), Vector2(0, h * 0.86)], 6)
	elif habit == "hexbarrel":
		# vanadinite: a short six-sided barrel, flat-ended, the end a little dished (its hollow "hopper" tops)
		var dish := r * (0.1 + rng.next() * 0.22) if rng.next() < 0.6 else r * 0.02
		g = Geo.lathe([Vector2(0, -r * 0.3), Vector2(r * 0.86, -r * 0.3), Vector2(r * 1.0, h * 0.25), Vector2(r * 1.03, h * 0.62), Vector2(r * 0.93, h),
			Vector2(r * 0.6, h - dish * 0.25), Vector2(0, h - dish)], 6)
	elif habit == "rhombcap":
		# dioptase: a stubby six-sided prism under three rhomb faces meeting in a blunt point — the prism's top corners
		# high and low by turns, each rhomb a kite from the apex down to a low corner
		var sl := 0.75 + rng.next() * 0.3
		var ya := h + r * sl
		var bot := []
		var top := []
		for k in 6:
			var a := float(k) / 6.0 * TAU
			bot.append(Vector3(sin(a) * r, -r * 0.3, cos(a) * r))
			top.append(Vector3(sin(a) * r, ya - sl * r * (1.0 if k % 2 == 0 else 0.5), cos(a) * r))
		var ap := Vector3(0, ya, 0)
		g = Geo.new()
		for k in 6:
			var j := (k + 1) % 6
			g.v.append_array([bot[k], bot[j], top[j], bot[k], top[j], top[k]])
			g.v.append_array([Vector3(0, -r * 0.3, 0), bot[j], bot[k]])
		for k: int in [0, 2, 4]:
			var i: int = (k + 5) % 6
			var j: int = (k + 1) % 6
			g.v.append_array([ap, top[i], top[k], ap, top[k], top[j]])
		g.orient_out(Vector3(0, h * 0.4, 0))
	elif habit == "tablet":
		# wulfenite: a square plate stood on its edge or a corner, its foot sunk in
		var tw := r * (1.1 + rng.next() * 0.5)
		g = tablet(tw, tw * (0.1 + rng.next() * 0.1), {bevel = 0.14 + rng.next() * 0.2, cut = 0.0 if rng.next() < 0.5 else 0.12 + rng.next() * 0.25})
		if rng.next() < 0.55:
			g.xform(Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3.ZERO))
			g.translate(0, tw * 1.0, 0)
		else:
			g.translate(0, tw * 0.72, 0)
	elif habit == "hopper":
		# bismuth, where a single crystal is asked for: a stepped skeletal cube
		g = Geo.hopper(0.3, 3, 0.3).translate(0, 0.3, 0)
	elif habit == "pyritohedron":
		# pyrite's pentagonal dodecahedron: twelve five-sided faces, each with one long edge
		g = Geo.dodeca(0.3).scale(1.0 + rng.next() * 0.12, 0.88, 1.08).translate(0, 0.27, 0)
	elif habit == "barrel":
		g = Geo.lathe([Vector2(0, 0), Vector2(r * 0.75, 0), Vector2(r * 1.05, h * 0.3), Vector2(r * 1.05, h * 0.7), Vector2(r * 0.8, h), Vector2(0, h)], 6)
	elif habit == "scaleno":
		g = Geo.octa(0.3).scale(1, 2.4, 1).translate(0, 0.65, 0)
	elif habit == "cube" and cfg.get("steps", false):
		g = cube_steps(rng, 0.36 + rng.next() * 0.08)
	elif habit == "cube":
		var s := 0.32 + rng.next() * 0.1
		g = Geo.box(s, s * (0.9 + rng.next() * 0.3), s).translate(0, s * 0.5, 0)
	elif habit == "octa":
		g = Geo.octa(0.32).translate(0, 0.3, 0)
	elif habit == "dipyr":
		# sulphur's rhombic bipyramid: four-sided, sharp at both ends, a rhombus across, its foot sunk in
		# its edges softened, as Sicily's sulphur grows: the bipyramid pulled a third of the way to an ellipsoid
		var sx := 0.85 * float(cfg.get("wk", 1.0))
		var sy := 1.35 * float(cfg.get("hk", 1.0))
		var sz := 1.15 * float(cfg.get("wk", 1.0))
		g = Geo.octa(0.3).subdivide(2)
		for i in g.v.size():
			var p := g.v[i]
			var l1 := absf(p.x) + absf(p.y) + absf(p.z)
			g.v[i] = p.lerp(p.normalized() * 0.3 * (l1 / 0.3) * 0.82, 0.32)
		g.scale(sx, sy, sz).translate(0, 0.3 * float(cfg.get("hk", 1.0)), 0)
	elif habit == "rhomb":
		# a rhombohedron (siderite, rhodochrosite): a cube drawn out along its body diagonal and stood on that axis;
		# siderite's faces bow into a saddle (cfg saddle), the way its curved brown rhombs grow
		var s := 0.3 + rng.next() * 0.06
		g = Geo.box(s, s, s)
		var sad: float = cfg.get("saddle", 0.0)
		if sad > 0.0: g.subdivide(2)
		var n := Vector3(1, 1, 1).normalized()
		var b := Basis(n.cross(Vector3.UP).normalized(), n.angle_to(Vector3.UP))
		var rh: float = cfg.get("rh", 0.3)
		for i in g.v.size():
			var p := g.v[i]
			p = b * (p + n * p.dot(n) * rh)
			# the saddle: the whole rhomb bowed over and its faces cupped, as siderite's crystals curve
			p.x += sad * (p.y * p.y * 2.2 - 0.04)
			p += p.normalized() * sad * (0.5 * p.length() - absf(p.x) - absf(p.z)) * 0.18
			g.v[i] = p
		g.scale(float(cfg.get("wk", 1.0)), float(cfg.get("hk", 1.0)), float(cfg.get("wk", 1.0))).translate(0, s * 0.55, 0)
	elif habit == "grain":
		# a rounded grain (olivine in basalt): a lump with soft facets
		g = Geo.icosa(0.26, 1).scale(1.0, 0.85, 0.95).translate(0, 0.2, 0)
	elif habit == "dodeca":
		g = Geo.dodeca(0.3).translate(0, 0.28, 0)
	elif habit == "tetra":
		# sphalerite: a tetrahedron with its corners cut off, stood on a corner a little askew
		g = tetra(0.34, 0.16 + rng.next() * 0.14)
		g.xform(Transform3D(Basis.from_euler(Vector3(rng.next(), rng.next(), rng.next()) * TAU), Vector3.ZERO))
		g.translate(0, 0.22, 0)
	elif habit == "trilling":
		# alexandrite (chrysoberyl): three tabular crystals grown through each other at 120° — a thick six-sided
		# plate whose sides meet in re-entrant notches where one crystal gives way to the next, its top a low roof of
		# six faces from the middle (each face striated its own way: the feathered "chevron" seen down the axis)
		g = trilling(r * 1.35, h, rng)
	else:
		g = Geo.sphere(0.2, 20, 14).translate(0, 0.15, 0)
	if habit == "blade":
		g.scale(1.3, 1, 0.38)
	# bent crystals (stibnite's swords, vivianite's flexible blades): each bowed its own way, more towards the tip
	var bend: float = cfg.get("bend", 0.0)
	if bend > 0.0:
		var bk := bend * (rng.next() * 2.0 - 1.0)
		var bz := bend * (rng.next() * 2.0 - 1.0) * 0.4
		var hh := maxf(0.2, h)
		for i in g.v.size():
			var t := maxf(0.0, g.v[i].y) / hh
			g.v[i] += Vector3(bk * t * t * hh * 0.3, 0, bz * t * t * hh * 0.3)
	g.to_soup()
	# small irregularities and a few knocked-off corners near the tips
	var top := h * 0.82
	var y0 := 1e9
	var y1 := -1e9
	for i in g.v.size():
		var p := g.v[i]
		var n := sin(p.x * 37.0 + p.y * 13.0) * sin(p.z * 29.0 - p.y * 7.0)
		var chip := 1.0
		if (p.y > top or (dt and p.y < low * 0.6)) and _frac(sin(p.x * 127.1 + p.y * 311.7 + p.z * 74.7) * 43758.5453) > 0.72:
			chip = 0.78
		var sy := signf(p.y) if p.y != 0.0 else 1.0
		g.v[i] = Vector3(p.x * (1.0 + n * 0.05) * chip, p.y - (0.03 * sy if chip < 1.0 else 0.0), p.z * (1.0 + n * 0.05) * chip)
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	# hand-made glass: faces that are not quite flat, so what shows through them ripples
	g.mark_edges()
	var det: int = cfg.get("detail", 0)
	var ero: float = cfg.get("erode", 0.0)
	var dm: Dictionary = cfg.get("dmg", {})
	var det0 := det
	if ero > 0.0 or dm.size(): det = maxi(det, 3)
	# (18.11) the damage's detail by budget, not always three splits: a shape that is fine already (a sulphur bipyramid,
	# 128 triangles) split three times was 8 000 triangles a crystal, and a damaged druse took 12 times as long to
	# build as a whole one. A plain prism keeps its three
	while det > det0 and g.tri_count() * pow(4.0, det) > DMG_TRIS: det -= 1
	if det > 0:
		# (a seed off the damage's own stream when only the damage asked for the detail: the stone's layout stays)
		g.subdivide(det).jitter(0.009 * (0.4 if ero > 0.0 or dm.size() else 1.0), 6.0, int((rng if det0 > 0 else dm.rng as Rng32).next() * 100000))
	# colour along the length: plain, smoky base, coloured tip or two-tone
	var cA: Color = cfg.get("cA", Color(1, 1, 1))
	var cB: Color = cfg.get("cB", cA)
	var zk: float = cfg.get("zk", 0.0)
	g.col.resize(g.v.size())
	for i in g.v.size():
		var t := (g.v[i].y - y0) / maxf(0.001, y1 - y0)
		var c := cA.lerp(cB, zk * (t * t * (3.0 - 2.0 * t)))
		c.a = 1.0
		g.col[i] = c
	if ero > 0.0:
		g.erode(ero, int(rng.next() * 100000))
	damage(g, dm)
	return g

## most triangles a crystal is split to for its damage (pits, gnawed edges): a prism (84) still splits three times
## (5 376), a sulphur bipyramid (128 — 8 192) twice
const DMG_TRIS := 6000.0

## a crystal hurt by a careless dig (SpecimenBuilder: dmg = {k 0..1, rng - its own stream}): its faces pitted
## and its edges gnawed (deeper and over more of it the worse it is), its tip knocked off - or, badly hurt, the
## whole crystal snapped near its foot to a stump; each break a fresh frosted fracture
static func damage(g: Geo, dm: Dictionary) -> void:
	var k: float = dm.get("k", 0.0)
	if k <= 0.0: return
	var dr: Rng32 = dm.rng
	# (badly hurt — below Chipped — it gets much worse at once: deeper pits over more of it, lower breaks, chunks gone)
	var bad := maxf(0.0, k - 0.55)
	# (a thin plate — dm.flat — is pitted shallow and over less of it: its pits, sized to its width, went through
	# its thickness and left it a spiky star)
	var fl: bool = dm.get("flat", false)
	if fl: g.erode(0.06 + k * 0.18, int(dr.next() * 100000), 0.15 + k * 0.3)
	# (a light touch — Fine, k < 0.2 — a few small shallow nicks, mostly on the edges: the share of the surface
	# pitted falls with it too — only the depth fell at first, and a Fine cube still wore dark holes on every face)
	else:
		var lt := minf(1.0, k / 0.2)
		g.erode((0.15 + k * 0.85 + bad * 1.6) * lt, int(dr.next() * 100000), (0.25 + k * 0.75 + bad * 0.6) * lt * lt)
	var first: bool = int(dm.get("n", 0)) == 0
	dm.n = int(dm.get("n", 0)) + 1
	var bb := g.aabb()
	var ln := bb.size.y
	var side := Vector3(dr.next() - 0.5, 0, dr.next() - 0.5).normalized()
	var roll := dr.next()
	var lift := dr.next()
	var tilt := dr.next()
	# (flat: a plate — hematite's — has no tip to knock off: only pitted, its rim gnawed)
	var flat := fl
	if flat: pass
	elif roll < maxf(0.0, k - 0.4) * 0.9 and bool(dm.get("stumps", true)) and not first:
		g.snap(Vector3(0, bb.position.y + ln * (0.2 + lift * 0.25), 0), (Vector3.UP + side * (0.3 + tilt * 0.5)).normalized(), ln * 0.025, Vector3.UP)
	elif k >= 0.15 and roll < minf(1.0, k * 1.6):   # (Fine keeps its tip)
		g.snap(Vector3(0, bb.end.y - ln * (0.1 + lift * (0.25 + bad * 0.8)), 0), (Vector3.UP + side * (0.2 + tilt * 0.7)).normalized(), ln * 0.018, Vector3.UP)
	# a chunk knocked off its side: a slab of it gone down part of its length (a lone crystal too)
	# (its draws only when badly hurt: what breaks on a lightly hurt stone does not move)
	# (not a plate: a slab gone off a thin plate's rim left it a spiky star)
	if not flat and dr.next() < bad * 2.2:
		var ch_y := dr.next()
		var ch_d := dr.next()
		var s2 := Vector3(-side.z, 0, side.x) if dr.next() < 0.5 else -side
		var half := minf(bb.size.x, bb.size.z) * 0.5
		var at := Vector3(s2.x * half * (0.25 + ch_d * 0.3), bb.position.y + ln * (0.35 + ch_y * 0.45), s2.z * half * (0.25 + ch_d * 0.3))
		g.snap(at, (s2 + Vector3.UP * 0.55).normalized(), half * 0.08, s2)

## a lump knocked about (16.11; now malachite's own lopsided, dented surface, SpecimenBuilder._lumpy): pieces knocked off it — flat fresh breaks across the side the viewer sees and the top,
## more and deeper the worse it is — and its skin pitted. On the damage's own stream (dm.rng): the lump is the same lump
static func chip(g: Geo, dm: Dictionary, view := Vector3(-0.5646, 0.0, 0.8253)) -> void:
	var k: float = dm.get("k", 0.0)
	if k <= 0.0 or g.v.is_empty(): return
	var dr: Rng32 = dm.rng
	var bad := maxf(0.0, k - 0.55)
	# (the mesh stays as it is, welded: only its points move — cut into triangles of its own, a smooth bubbly lump
	# went flat-shaded, crumpled foil)
	if g.col.size() != g.v.size(): g.fill_color(Color(1, 1, 1))
	var bb := g.aabb()
	var c := bb.get_center()
	var sz := (bb.size.x + bb.size.y + bb.size.z) / 3.0
	for i in 1 + int(k * 2.5 + bad * 4.0 + dr.next() * 0.8):
		var dir := Vector3.UP
		for t in 12:
			dir = Vector3(dr.next() - 0.5, dr.next() - 0.35, dr.next() - 0.5).normalized()
			if dir.dot(view) > 0.15 or dir.y > 0.55: break
		# the break: a slice off the lump's far side that way, pressed flat with shallow conchoidal scoops, fresh —
		# lighter than the weathered skin round it
		var far := -INF
		for p in g.v:
			far = maxf(far, (p - c).dot(dir))
		var at := c + dir * (far - sz * (0.05 + k * 0.1 + dr.next() * 0.07 + bad * 0.12))
		var rough := sz * 0.012
		for j in g.v.size():
			var d := (g.v[j] - at).dot(dir)
			if d <= 0.0: continue
			var p := g.v[j] - dir * d
			var w := sin(p.x * 41.0 + p.z * 17.0) * sin(p.y * 37.0 - p.x * 23.0) * 0.5 + 0.5
			g.v[j] = p - dir * rough * w
			var cc := g.col[j]
			g.col[j] = Color(minf(1.0, cc.r * 0.6 + 0.45), minf(1.0, cc.g * 0.6 + 0.45), minf(1.0, cc.b * 0.6 + 0.45), cc.a)
	# pits knocked into the skin: little dents, more and deeper the worse it is, darker in the bottom
	var cell := FastNoiseLite.new()
	cell.seed = int(dr.next() * 100000)
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	cell.frequency = 5.0 / maxf(0.02, sz)
	var nr := g.normals()
	# (one normal per place: a sphere's seam has two points there, each its own normal — dented apart they tore it open)
	var by_place := {}
	for j in g.v.size():
		var pk := Vector3i(roundi(g.v[j].x * 50000.0), roundi(g.v[j].y * 50000.0), roundi(g.v[j].z * 50000.0))
		by_place[pk] = (by_place.get(pk, Vector3.ZERO) as Vector3) + nr[j]
	for j in g.v.size():
		var pk := Vector3i(roundi(g.v[j].x * 50000.0), roundi(g.v[j].y * 50000.0), roundi(g.v[j].z * 50000.0))
		nr[j] = (by_place[pk] as Vector3).normalized()
	var thr := 0.08 + k * 0.22 + bad * 0.2
	for j in g.v.size():
		var e := (cell.get_noise_3dv(g.v[j]) + 1.0) * 0.5
		if e >= thr: continue
		var pit := sqrt(1.0 - e / thr)
		# (into the stone, always: where a chip had pressed points flat onto its plane, a crushed triangle's normal could
		# face inwards — a dent along it pushed the point out, a spike)
		var into := -nr[j]
		var to_c := c - g.v[j]
		if into.dot(to_c) <= 0.0 and to_c.length_squared() > 1e-12: into = to_c.normalized()
		g.v[j] += into * pit * sz * (0.025 + k * 0.03)
		g.col[j] = g.col[j] * Color(1.0 - pit * 0.4, 1.0 - pit * 0.4, 1.0 - pit * 0.4, 1.0)
	_despike(g)

## points standing out of the ring of their neighbours by more than the ring's own size — a thin fin of skin left
## between two chips pressed flat close by stood up as a spike (16.11, on a pristine sawn malachite) — set down into
## the middle of their ring; twice, so a fin's two rows both go. Points on one place move together
static func _despike(g: Geo) -> void:
	if not g.indexed(): return
	var key := func(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x * 50000.0), roundi(p.y * 50000.0), roundi(p.z * 50000.0))
	for pass_i in 2:
		var ring := {}
		var at := {}
		for t in range(0, g.idx.size(), 3):
			for c in 3:
				var a := g.idx[t + c]
				var ka: Vector3i = key.call(g.v[a])
				at[ka] = g.v[a]
				if not ring.has(ka): ring[ka] = {}
				for o in 3:
					if o == c: continue
					var b := g.idx[t + o]
					(ring[ka] as Dictionary)[key.call(g.v[b])] = g.v[b]
		var move := {}
		for ka in ring:
			var nb: Dictionary = ring[ka]
			if nb.size() < 3: continue
			var p: Vector3 = at[ka]
			var cen := Vector3.ZERO
			var el := 0.0
			for q: Vector3 in nb.values():
				cen += q
				el += p.distance_to(q)
			cen /= nb.size()
			el /= nb.size()
			if el > 1e-5 and p.distance_to(cen) > el * 0.8: move[ka] = cen
		if move.is_empty(): return
		for vi in g.v.size():
			var kv: Vector3i = key.call(g.v[vi])
			if move.has(kv): g.v[vi] = move[kv]

## a chunky column: uneven polygon section, slanted broken top or a point, foot sunk into the rock
## o: {sides, w, d, h, point, slope, taper, y0}; zc: colour zoning as in crystal()
static func prism(rng: Rng32, o: Dictionary, zc: Dictionary) -> Geo:
	var n: int = o.sides
	var w: float = float(o.w) * float(zc.get("wk", 1.0))
	var d: float = float(o.d) * float(zc.get("wk", 1.0))
	var h: float = float(o.h) * float(zc.get("hk", 1.0))
	var a0 := 0.785 + (rng.next() - 0.5) * 0.2 if n == 4 else rng.next() * 6.28
	var ring := []
	for k in n:
		var a := a0 + float(k) / n * 6.2832 + (rng.next() - 0.5) * (0.12 if n == 4 else 0.3)
		var rr := 1.0 + (rng.next() - 0.5) * 0.3
		ring.append(Vector2(cos(a) * w * rr, sin(a) * d * rr))
	var b := rng.next() * 6.28
	var slope: float = o.get("slope", 0.0)
	var sx := cos(b) * slope
	var sz := sin(b) * slope
	var tp: float = o.taper if o.get("taper") != null else 0.9 + rng.next() * 0.12
	var y0: float = o.get("y0", -0.3)
	var point: bool = o.get("point", false) and not zc.get("blunt", false)
	var bot := []
	var top := []
	for q: Vector2 in ring:
		bot.append(Vector3(q.x, y0, q.y))
		top.append(Vector3(q.x * tp, h if point else h + sx * q.x * tp + sz * q.y * tp, q.y * tp))
	var tris := []
	for k in n:
		var j := (k + 1) % n
		tris.append([bot[k], bot[j], top[j]])
		tris.append([bot[k], top[j], top[k]])
	if point:
		var ap := Vector3((rng.next() - 0.5) * w * 0.3, h + maxf(w, d) * (1.1 + rng.next() * 0.9), (rng.next() - 0.5) * d * 0.3)
		for k in n:
			tris.append([top[k], top[(k + 1) % n], ap])
	else:
		var c := Vector3.ZERO
		for p: Vector3 in top:
			c += p / n
		for k in n:
			tris.append([top[k], top[(k + 1) % n], c])
	var cb := Vector3(0, y0, 0)
	for k in n:
		tris.append([bot[k], bot[(k + 1) % n], cb])
	# wind every face outward, so double-sided shading knows which side is the front
	var ctr := Vector3.ZERO
	for t in tris:
		ctr += (t[0] + t[1] + t[2]) / (3.0 * tris.size())
	var g := Geo.new()
	for t in tris:
		var A: Vector3 = t[0]
		var B: Vector3 = t[1]
		var C: Vector3 = t[2]
		var N := (B - A).cross(C - A)
		if N.dot((A + B + C) / 3.0 - ctr) < 0.0:
			g.v.append_array([A, C, B])
		else:
			g.v.append_array([A, B, C])
	g.mark_edges()
	var det: int = o.get("detail", 0)
	var ero: float = o.get("erode", 0.0)
	var dm: Dictionary = zc.get("dmg", {})
	var det0 := det
	if ero > 0.0 or dm.size(): det = maxi(det, 3)
	if det > 0:
		g.subdivide(det).jitter(minf(w, d) * (0.012 if ero > 0.0 or dm.size() else 0.035), 2.5 / maxf(0.05, w), int((rng if det0 > 0 else dm.rng as Rng32).next() * 100000))
	var cA: Color = zc.get("cA", Color(1, 1, 1))
	var cB: Color = zc.get("cB", cA)
	var zk: float = zc.get("zk", 0.0)
	var h_tot := h + w * 2.0 - y0
	g.col.resize(g.v.size())
	for i in g.v.size():
		var t := clampf((g.v[i].y - y0) / h_tot, 0.0, 1.0)
		var c := cA.lerp(cB, zk * t * t * (3.0 - 2.0 * t))
		c.a = 1.0
		g.col[i] = c
	if ero > 0.0:
		g.erode(ero, int(rng.next() * 100000))
	damage(g, dm)
	return g

## random points on a mesh's surface in its parent's space, with outward normals
## (or in `top`'s space, for a mesh nested deeper, like the crystals inside a geode's shell)
static func surf_pts(node: Node3D, n: int, rng: Rng32, keep := Callable(), top: Node3D = null) -> Array:
	var g: Geo = node.get_meta("geo")
	var tris := g.tri_count()
	var out := []
	var guard := 0
	var xf := SpecUtil.rel_xform(node, top) if top else node.transform
	while out.size() < n and guard < n * 30:
		guard += 1
		var t := g.tri(int(floor(rng.next() * tris)))
		var u := rng.next()
		var w := rng.next()
		if u + w > 1.0:
			u = 1.0 - u
			w = 1.0 - w
		var pt: Vector3 = xf * (t[0] + (t[1] - t[0]) * u + (t[2] - t[0]) * w)
		var nw: Vector3 = (xf.basis * (t[1] - t[0]).cross(t[2] - t[0])).normalized()
		if keep.is_valid() and not keep.call(pt, nw):
			continue
		out.append([pt, nw])
	return out

static func gem(cut: String) -> Geo:
	if cut == "cab":
		return Geo.lathe([Vector2(0, 0), Vector2(0.6, 0), Vector2(0.56, 0.16), Vector2(0.38, 0.34), Vector2(0, 0.4)], 40)
	var n := 16 if cut == "master" else 8
	return Geo.lathe([Vector2(0, 0), Vector2(0.58, 0.46), Vector2(0.62, 0.5), Vector2(0.44, 0.66), Vector2(0, 0.7)], n)

# ---------------------------------------------------------------- host rock

const ROCKS := {
	"basalt": {h = [0.07, 0.05], s = [0.06, 0.08], l = [0.08, 0.06], crust = [0.1, 0.12, 0.55], rust = 0x7a4a2a},
	"quartzite": {h = [0.1, 0.03], s = [0.03, 0.04], l = [0.6, 0.1], crust = [0.1, 0.05, 0.85], rust = 0x9a7a5a},
	"ironstone": {h = [0.03, 0.02], s = [0.4, 0.15], l = [0.22, 0.06], crust = [0.09, 0.5, 0.45], rust = 0x4a2010},
	"limestone": {h = [0.1, 0.03], s = [0.15, 0.08], l = [0.5, 0.08], crust = [0.12, 0.1, 0.82], rust = 0xa07a40},
	# (16.12) the grey mudstone a carbon film of a fossil leaf lies on
	"shale": {h = [0.1, 0.04], s = [0.04, 0.03], l = [0.3, 0.05], crust = [0.1, 0.04, 0.5], rust = 0x5a4a3a},
	"black_shale": {h = [0.1, 0.04], s = [0.04, 0.03], l = [0.09, 0.03], crust = [0.1, 0.04, 0.4], rust = 0x3a3028},
	"siltstone": {h = [0.09, 0.03], s = [0.18, 0.06], l = [0.45, 0.06], crust = [0.1, 0.1, 0.7], rust = 0x8a6a40},
	"concretion": {h = [0.07, 0.02], s = [0.3, 0.08], l = [0.32, 0.05], crust = [0.08, 0.45, 0.4], rust = 0x4a2010},
	"marl": {h = [0.11, 0.03], s = [0.2, 0.06], l = [0.72, 0.06], crust = [0.12, 0.1, 0.85], rust = 0xa08a60},
	"slate": {h = [0.56, 0.08], s = [0.06, 0.08], l = [0.07, 0.05], crust = [0.6, 0.05, 0.4], rust = 0x3a3028},
	# Sicily's sulphur country: the white gypsum and limestone the sulphur grew in; Etna's grey vesicular lava
	"gypsum": {h = [0.58, 0.04], s = [0.06, 0.04], l = [0.8, 0.06], crust = [0.12, 0.05, 0.88], rust = 0xb09a6a},
	"lava": {h = [0.6, 0.06], s = [0.02, 0.02], l = [0.42, 0.06], crust = [0.08, 0.05, 0.45], rust = 0x6a4a3a},
}
const ROCK_SHAPES := {slab = [1.35, 0.42, 1.05], chunk = [1.05, 0.72, 0.95], long = [1.55, 0.5, 0.75], small = [0.8, 0.55, 0.75]}

## o: {r, sx, sy, sz, wave, bumps:[[n, size, h]], pits:[n, size, depth], seg, k}; returns [geo, cav]
static func lump(rng: Rng32, o: Dictionary) -> Array:
	var seg: int = o.get("seg", 96)
	var g := Geo.sphere(1.0, seg, roundi(seg * 0.66))
	var cav := PackedFloat32Array()
	cav.resize(g.v.size())
	var kk: float = o.get("k", 60.0)
	var bumps := []
	for bb in o.get("bumps", []):
		for i in int(bb[0]):
			var ar := minf(1.5, float(bb[1]) * (0.55 + rng.next() * 0.9))
			bumps.append([rd(rng), ar, float(bb[2]) * (0.5 + rng.next() * 0.9), cos(ar)])
	var pits := []
	if o.has("pits"):
		for i in int(o.pits[0]):
			var ar := float(o.pits[1]) * (0.5 + rng.next())
			pits.append([rd(rng), ar, float(o.pits[2]) * (0.5 + rng.next()), cos(ar)])
	var ks := []
	for k in 5:
		ks.append([rd(rng) * ((1.5 + rng.next() * 2.0) * (1.0 + k * 0.9)), rng.next() * 6.3, float(o.get("wave", 0.0)) / (1.0 + k * 1.1)])
	var hmax := 0.001
	for b in bumps:
		hmax = maxf(hmax, b[2])
	var r: float = o.r
	var sv := Vector3(o.get("sx", 1.0), o.get("sy", 1.0), o.get("sz", 1.0))
	for i in g.v.size():
		var p := g.v[i].normalized()
		# smooth maximum of the caps, so neighbouring grapes melt into each other
		var b := 0.0
		var sum := 0.0
		for bp in bumps:
			var dd: float = p.dot(bp[0])
			if dd <= bp[3]:
				continue
			var t := minf(1.0, acos(minf(1.0, dd)) / bp[1])
			var hh: float = bp[2] * sqrt(1.0 - t * t)
			sum += exp(hh * kk)
			b = maxf(b, hh)
		if sum > 0.0:
			b = log(sum) / kk
		var pit := 0.0
		for pp in pits:
			var dd: float = p.dot(pp[0])
			if dd <= pp[3]:
				continue
			var a := acos(minf(1.0, dd))
			if a < pp[1]:
				pit = maxf(pit, pp[2] * (1.0 - (a / pp[1]) * (a / pp[1])))
		var n := 0.0
		for kq in ks:
			n += sin(p.dot(kq[0]) + kq[1]) * kq[2]
		cav[i] = clampf((1.0 - b / hmax if bumps.size() else 0.0) * 0.6 + pit * 8.0 + maxf(0.0, -n) * 2.0, 0.0, 1.0)
		g.v[i] = p * (r * (1.0 + n + b - pit)) * sv
	return [g, cav]

static func tint_cav(g: Geo, cav: PackedFloat32Array, k: float, base := Color(1, 1, 1)) -> Geo:
	g.col.resize(g.v.size())
	for i in cav.size():
		var f := 1.0 - cav[i] * k
		g.col[i] = Color(base.r * f, base.g * f, base.b * f)
	return g

static var _sphere_cache := {}
static var _disp := {}

## which photo scan dresses which rock
const SCAN_OF := {limestone = 0, ironstone = 1, basalt = 2, slate = 3, shale = 6, black_shale = 6, siltstone = 6, marl = 7, concretion = 6, quartzite = 3, gypsum = 4, lava = 5}

## height map of a scan, for pressing its relief into the geometry
static func disp_img(i: int) -> Image:
	if not _disp.has(i):
		# (imported as an Image, already 256 px: a texture's get_image() on the build thread waits for the renderer —
		# seconds on a phone, the first time a find stands on that rock. The file is the 1k scan resized as before.)
		var nm: String = SpecMat.SCANS[i]
		_disp[i] = load("res://assets/textures/%s/%s_disp_256.png" % [nm, nm]) as Image
	return _disp[i]

static func disp_at(img: Image, uv: Vector2) -> float:
	var S := img.get_width()
	return img.get_pixel(posmod(int(uv.x * S), S), posmod(int(uv.y * S), S)).r

## a smooth, finely divided ball to carve rocks from (cached; callers get a copy)
static func ball(detail: int) -> Geo:
	if not _sphere_cache.has(detail):
		_sphere_cache[detail] = Geo.icosa(1.0, detail).weld()
	var src: Geo = _sphere_cache[detail]
	var g := Geo.new()
	g.v = src.v.duplicate()
	g.idx = src.idx.duplicate()
	return g

## host rock: a weathered chunk, eaten into by pores and pockets, ridged, darker in every hollow.
## Returns {geo, top, scale, base, rough}
## loose > 0: a crumbling, spongy rock riddled with deep pockets (an optional gene)
static func rock(rng: Rng32, type: String, shape: String, detail := 32, loose := 0.0) -> Dictionary:
	var R: Dictionary = ROCKS[type]
	var S: Array = ROCK_SHAPES[shape]
	var g := ball(detail)
	var sd := int(rng.next() * 1000000)
	var form := FastNoiseLite.new()
	form.seed = sd
	form.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	form.frequency = 0.9
	form.fractal_octaves = 4
	var ridge := FastNoiseLite.new()
	ridge.seed = sd + 1
	ridge.frequency = 2.4
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
	var pores := FastNoiseLite.new()
	pores.seed = sd + 2
	pores.noise_type = FastNoiseLite.TYPE_CELLULAR
	pores.frequency = (4.6 if type != "quartzite" else 3.0) * (1.0 + loose * 0.25)
	pores.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	pores.cellular_jitter = 1.0
	var fine := FastNoiseLite.new()
	fine.seed = sd + 3
	fine.noise_type = FastNoiseLite.TYPE_CELLULAR
	fine.frequency = 9.0
	fine.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var where := FastNoiseLite.new()
	where.seed = sd + 4
	where.frequency = 1.3
	var spongy := 0.85 if type == "lava" else 0.6 if type == "basalt" else 0.75 if type == "ironstone" else 0.35 if type == "limestone" else 0.2
	var cav := PackedFloat32Array()
	cav.resize(g.v.size())
	var crest := PackedFloat32Array()
	crest.resize(g.v.size())
	for i in g.v.size():
		var u := g.v[i]
		var p := u * 0.62
		var f := form.get_noise_3dv(p) * 0.22
		var rd2 := ridge.get_noise_3dv(p) * 0.05
		# pockets cluster in eroded zones; tiny pores everywhere
		var zone := clampf(where.get_noise_3dv(p) * 1.4 + spongy + loose * 0.8, 0.0, 1.0)
		var cd := (pores.get_noise_3dv(p) + 1.0) * 0.5
		var thr := 0.44 + loose * 0.12
		var pit := pow(clampf((thr - cd) / thr, 0.0, 1.0), 1.3 - loose * 0.5) * 0.24 * (1.0 + loose * 1.4) * zone
		var fd := (fine.get_noise_3dv(p) + 1.0) * 0.5
		var pit2 := clampf((0.3 - fd) / 0.3, 0.0, 1.0) * 0.045 * (0.3 + zone) * (1.0 + loose)
		g.v[i] = u * 0.62 * (1.0 + f + rd2 - pit - pit2)
		crest[i] = clampf(rd2 / 0.05 * 0.5 + 0.5, 0.0, 1.0)
		cav[i] = clampf(pit * 5.0 + pit2 * 12.0 + maxf(0.0, -f) * 1.6 - maxf(0.0, rd2) * 4.0, 0.0, 1.0)
	g.scale(S[0], S[1], S[2])
	# the scanned rock's own relief, pressed in from three sides like the texture laid on it
	var dimg := disp_img(SCAN_OF[type])
	var sc := 1.3
	for i in g.v.size():
		var p := g.v[i]
		var no := p.normalized()
		var w := Vector3(pow(absf(no.x), 4.0), pow(absf(no.y), 4.0), pow(absf(no.z), 4.0))
		w /= (w.x + w.y + w.z)
		var q := p * sc
		var h := disp_at(dimg, Vector2(q.z, q.y)) * w.x + disp_at(dimg, Vector2(q.x, q.z)) * w.y + disp_at(dimg, Vector2(q.x, q.y)) * w.z
		g.v[i] = p + no * (h - 0.5) * 0.07
		cav[i] = clampf(cav[i] + (0.5 - h) * 0.9, 0.0, 1.0)
	var base := SpecMat.hsl(R.h[0] + rng.next() * R.h[1], R.s[0] + rng.next() * R.s[1], R.l[0] + rng.next() * R.l[1]).srgb_to_linear()
	g.col.resize(g.v.size())
	for i in g.v.size():
		var k := clampf(1.0 - cav[i], 0.06, 1.0)
		# red: shading of pits and ridges; green: how high a ridge stands (where silver rims run)
		g.col[i] = Color(k, crest[i], k)
	var top := []
	var ymax: float = S[1] * 0.62
	for i in g.v.size():
		if g.v[i].y > ymax * 0.25:
			top.append(g.v[i])
	# hollows: the pits and pockets facing outwards, where moss and lichen like to settle
	var hollows := []
	var nr := g.normals()
	for i in g.v.size():
		if cav[i] > 0.42 and g.v[i].y > -ymax * 0.2 and i % 2 == 0:
			hollows.append([g.v[i], nr[i]])
	return {geo = g, top = top, hollows = hollows, scale = Vector3(S[0], S[1], S[2]), base = base, rough = 0.7 if type == "quartzite" else 0.96}

## a spongy, crumbling lump of native metal: frothy ridges, bubbles and deep pockets.
## Vertex colour carries the shading of the hollows.
## detail: how finely the ball is cut (16: ~5800 triangles — for a crumb a few pixels across on a phone, 6–8 do)
## (crumbs come by the hundred and carving each from noise was a skull's slowest part: a crumb is one of
## CRUMB_KINDS shapes for its stretch and fineness, carved once and kept at size 1 — the same draw from rng, so
## nothing after it changes; small, turned every way and scattered, they never read as repeats)
const CRUMB_KINDS := 12
static var _crumbs := {}
static var _crumb_lock := Mutex.new()
static func crumble(rng: Rng32, r: float, sc := Vector3.ONE, detail := 16) -> Geo:
	var src := crumb_shape(rng, sc, detail)
	var g := Geo.new()
	g.v = src.v.duplicate()
	for i in g.v.size():
		g.v[i] *= r
	g.idx = src.idx.duplicate()
	g.col = src.col.duplicate()
	return g

## the kept crumb itself (size 1, its normals in own_n): read it, never change it
static func crumb_shape(rng: Rng32, sc := Vector3.ONE, detail := 16) -> Geo:
	var sd := int(rng.next() * 1000000) % CRUMB_KINDS
	var key := "%d %d %.4f %.4f %.4f" % [sd, detail, sc.x, sc.y, sc.z]
	_crumb_lock.lock()
	var src: Geo = _crumbs.get(key)
	_crumb_lock.unlock()
	if src == null:
		src = _crumble(sd, sc, detail)
		src.own_n = src.normals()
		_crumb_lock.lock()
		_crumbs[key] = src
		_crumb_lock.unlock()
	return src

static func _crumble(sd: int, sc: Vector3, detail: int) -> Geo:
	var g := ball(detail)
	var r := 1.0
	var form := FastNoiseLite.new()
	form.seed = sd
	form.frequency = 1.2
	form.fractal_octaves = 3
	var ridge := FastNoiseLite.new()
	ridge.seed = sd + 1
	ridge.frequency = 3.5
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
	var froth := FastNoiseLite.new()
	froth.seed = sd + 2
	froth.noise_type = FastNoiseLite.TYPE_CELLULAR
	froth.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	froth.frequency = 6.0
	var cav := PackedFloat32Array()
	cav.resize(g.v.size())
	for i in g.v.size():
		var u := g.v[i]
		var f := form.get_noise_3dv(u) * 0.35
		var rd2 := ridge.get_noise_3dv(u) * 0.22
		var cd := (froth.get_noise_3dv(u) + 1.0) * 0.5
		var bub := sqrt(clampf((0.35 - cd) / 0.35, 0.0, 1.0)) * 0.12
		var pit := pow(clampf((cd - 0.55) / 0.45, 0.0, 1.0), 1.5) * 0.3
		g.v[i] = u * r * (1.0 + f + rd2 + bub - pit) * sc
		cav[i] = clampf(pit * 4.0 + maxf(0.0, -f) * 1.2 - rd2 * 1.5, 0.0, 1.0)
	g.col.resize(g.v.size())
	for i in g.v.size():
		var k := clampf(1.0 - cav[i] * 0.85, 0.12, 1.0)
		# Metal uses RGB as a tint, unlike the host rock's encoded ridge data.
		g.col[i] = Color(k, k, k)
	return g

static func rock_nrm(sc: Vector3, w: Vector3) -> Vector3:
	return Vector3(w.x / (sc.x * sc.x), w.y / (sc.y * sc.y), w.z / (sc.z * sc.z)).normalized()
