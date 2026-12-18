## (17.12) The builder's one hook for rock crystal as a museum specimen (scripts/specimen/quartz_body.gd): which quartz
## finds take the new body, and the body set into the find — its rock the ground our genes' life grows on, its leader
## the main crystal what lives "in the main crystal" hangs on. Kept apart from specimen_builder.gd (merge-friendly).
extends RefCounted

const QB := preload("res://scripts/specimen/quartz_body.gd")
const VIEW_DIR := Vector3(-0.5646, 0.0, 0.8253)

## what the new body shows of our genes itself
const SHOWN := ["twin", "scepter", "atypical", "druzy", "phantom", "chlorite", "clouds", "inkspots", "rutile", "zoned",
	"irid", "aurora", "anomaly", "limonite"]
## the legends that live round the find, not in its glass: they keep the new body
const FX_OK := ["jellyfish", "fireflies", "flutter", "borealis", "frost", "lava"]
## test: every quartz takes the old body
static var off := false
## the genome's rock (SpecGenome rock, its chip and Glass Half Full's own:quartz) to the stone's palette
const ROCK_KIND := {quartzite = 0, limestone = 1, ironstone = 2, basalt = 3, slate = 4}
## test: every quartz takes this look (QB.Look), -1 its own
static var pin_look := -1

static func wants(sid: String, layout: String, tr: Array, gene: Dictionary) -> bool:
	if off or sid != "quartz": return false
	if layout in ["geode", "skull", "floater"] or "enhydro" in tr: return false
	# (a dark, oily quartz — hematite-coated — is our glass's own: it keeps the old body)
	if String(gene.get("lustre", "glass")) != "glass": return false
	return SpecLegend.both(gene).all(func(f: String) -> bool: return f in FX_OK)

static func build(b, tr: Array, gs: float, seed_v: int, st: Dictionary, gene: Dictionary, layout: String, col: Color) -> MeshInstance3D:
	var Q = QB.new()
	var K := 0.5 * gs
	var side := Vector3.UP.cross(VIEW_DIR).normalized()
	var xf := Transform3D(Basis(side, Vector3.UP, VIEW_DIR).scaled(Vector3(K, K, K)), Vector3.ZERO)
	var tint := Color(0.93, 0.95, 1.0)
	if "anomaly" in tr:
		var hi := maxf(col.r, maxf(col.g, col.b))
		tint = Color(0.35, 0.35, 0.35).lerp(Color(col.r / hi, col.g / hi, col.b / hi), 0.9)
	var opts := {form = layout, twin = "twin" in tr, scepter = "scepter" in tr, atypical = "atypical" in tr, druzy = "druzy" in tr,
		phantom = 1.0 if "phantom" in tr else 0.0, chlorite = 1.0 if "chlorite" in tr else 0.0, clouds = 1.0 if "clouds" in tr else 0.0,
		ink = 1.0 if "inkspots" in tr else 0.0, rutile = 1.0 if "rutile" in tr else 0.0, zoned = 1.0 if "zoned" in tr else 0.0,
		rock_kind = ROCK_KIND.get(String(gene.get("rock", "quartzite")), 0), silver = 1.0 if "silver" in tr else 0.0,
		film = 1.2 if "aurora" in tr else 0.6 if "irid" in tr else 0.0, rust = 1.0 if "limonite" in tr else 0.0, tint = tint}
	if pin_look >= 0: opts.look = pin_look
	Q.make(b.root, seed_v, xf, opts)
	b.root.set_meta("qz_look", QB.LOOK_N[Q.look])
	b.root.set_meta("grow_cap", float(Q.caps[0][2]) * K * 0.4)
	Q.stone_mi.set_meta("geo", QB.geo_of(Q.stone_pos))
	Q.solid_mi.set_meta("geo", QB.geo_of(Q.solid.positions))
	for mi: MeshInstance3D in [Q.stone_mi, Q.solid_mi]:
		mi.set_meta("astra", true)
	Q.solid_mi.set_meta("col", true)
	Q.stone_mi.set_meta("base", Color(0.35, 0.33, 0.3))
	for id: String in Q.marks:
		if id in tr:
			var m: Array = Q.marks[id]
			b._mark(id, xf * (m[0] as Vector3), (xf.basis * (m[1] as Vector3)).normalized())
	var stone = Q.stone
	if "silver" in tr:
		for a in [0.6, 2.2, 4.1]:
			var sp: Vector3 = stone.surface(a, 0.85)
			b._mark("silver", xf * sp, Vector3.UP)
	if "limonite" in tr:
		b._mark("limonite", xf * (stone.surface(PI * 0.5, 0.9) as Vector3), Vector3.UP)
	# the rock for our genes' life: the stone's top
	var nrm_her := func(p: Vector3) -> Vector3:
		var e := 0.01
		var hx: float = (stone.point(p.x + e, p.z) as Vector3).y - (stone.point(p.x - e, p.z) as Vector3).y
		var hz: float = (stone.point(p.x, p.z + e) as Vector3).y - (stone.point(p.x, p.z - e) as Vector3).y
		return Vector3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)).normalized()
	var inv := xf.affine_inverse()
	var rng: Rng32 = b.rng
	st.rocky = true
	st.rock = Q.stone_mi
	var rg := Geo.new()
	for v: Vector3 in stone.crown_faces: rg.v.append(xf * v)
	st.rock_geo = rg
	st.pick = func() -> Vector3: return xf * (stone.surface(rng.next() * TAU, sqrt(rng.next()) * 0.95) as Vector3)
	st.nrm = func(w: Vector3) -> Vector3: return (xf.basis * (nrm_her.call(inv * w) as Vector3)).normalized()
	var hol := []
	for i in 60:
		var p: Vector3 = stone.surface(rng.next() * TAU, 0.4 + rng.next() * 0.55)
		if Q.exposure(p, Vector3.UP) < 0.7: hol.append([xf * p, (xf.basis * (nrm_her.call(p) as Vector3)).normalized()])
	st.hollows = hol
	# what our life grows round: each crystal a string of balls along its axis
	for c: Array in Q.caps:
		var r: float = c[3]
		if r < 0.03: continue
		var f: Vector3 = c[0]
		var ax: Vector3 = c[1]
		var L: float = c[2]
		var n := maxi(2, int(L / r))
		for k in n + 1:
			b.keep_out.append([xf * (f + ax * L * (float(k) / n)), r * K * 1.2])
	var mi := MeshInstance3D.new()
	mi.mesh = Q.leader_mesh()
	mi.transparency = 1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xf * Q.lead_frame
	mi.set_meta("geo", QB.geo_of(Q.lead_pos))
	mi.set_meta("col", true)
	mi.set_meta("astra", true)
	b.root.add_child(mi)
	return mi
