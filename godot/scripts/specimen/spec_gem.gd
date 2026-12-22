class_name SpecGem
## A cut gem (16.12, branch `cutting`): the specimen given up to the lapidary's wheel. A round brilliant — table,
## 8 stars, 8 bezels, 16 upper girdles, the girdle, 16 lower girdles, 8 pavilion mains — each facet its own flat
## triangles (no shared vertices: one normal a facet). Every vertex carries in UV2 its stage of the cut (x: which of
## the STAGES polishes it) and its facet (y: 0..1, for the shader's own bounce of light inside). The shader
## (shaders/gem_cut.gdshader) shows a facet rough and frosted until its stage is done (`stage`), the one being cut
## lit at its edge, and the polished ones mirroring the studio and throwing its light back out through the crown —
## coloured by the stone, split into fire.
##   SpecGem.build(root, o, col, traits)   — the builder's cut branch
##   SpecGem.mat_of(root)                   — the gem's material, to drive while cutting

## the cut in stages: pavilion first, the table last (the gem lights up at the end)
const STAGES := ["mains A", "mains B", "lower girdles A", "lower girdles B", "girdle", "bezels A", "bezels B",
	"stars", "upper girdles A", "upper girdles B", "table"]
const N := 11

const CROWN := 0.32      # the girdle's radius is 1
const PAVILION := 0.86
const TABLE := 0.56
const STAR_R := 0.8
const STAR_Y := 0.22
const GIRDLE := 0.025
const MID_R := 0.55
const MID_Y := -0.5

static var _shader: Shader

## how well it was cut (0..1) shakes its facets: a poor cut is lopsided, its light scattered
static func mesh(q: float, seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var wob := (1.0 - clampf(q, 0.0, 1.0)) * 0.05
	var jit := func(p: Vector3) -> Vector3:
		return p + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1) * 0.5, rng.randf_range(-1, 1)) * wob
	var at := func(r: float, a: float, y: float) -> Vector3: return Vector3(cos(a) * r, y, sin(a) * r)
	var T := []; var S := []; var Gt := []; var Gb := []; var M := []
	for k in 8:
		var a := k * TAU / 8.0
		T.append(jit.call(at.call(TABLE, a, CROWN)))
		S.append(jit.call(at.call(STAR_R, a + TAU / 16.0, STAR_Y)))
		M.append(jit.call(at.call(MID_R, a + TAU / 16.0, MID_Y)))
	for k in 16:
		var a := k * TAU / 16.0
		var p: Vector3 = jit.call(at.call(1.0, a, 0.0))
		Gt.append(p + Vector3(0, GIRDLE, 0))
		Gb.append(p - Vector3(0, GIRDLE, 0))
	var culet := Vector3(0, -PAVILION, 0)
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var u2 := PackedVector2Array()
	var fid := [0]
	var face := func(pts: Array, stage: int) -> void:
		# a flat facet, its normal outward (from the gem's middle)
		var c := Vector3.ZERO
		for p in pts: c += p
		c /= pts.size()
		var n := (pts[1] - pts[0] as Vector3).cross(pts[2] - pts[0]).normalized()
		if n.dot(c - Vector3(0, -0.15, 0)) < 0: n = -n
		var f := float(fid[0]) / 57.0
		fid[0] += 1
		for i in range(1, pts.size() - 1):
			var tri := [pts[0], pts[i], pts[i + 1]]
			# (front faces wound clockwise for Godot: flip if the cross points inward)
			if (tri[1] - tri[0] as Vector3).cross(tri[2] - tri[0]).dot(n) > 0: tri = [tri[0], tri[2], tri[1]]
			for p in tri:
				v.append(p); nn.append(n); u2.append(Vector2(stage, f))
	# pavilion mains: kites girdle -> culet (two stages, every other one)
	for k in 8:
		face.call([M[(k + 7) % 8], Gb[2 * k], M[k], culet], 0 if k % 2 == 0 else 1)
	# lower girdles
	for k in 8:
		var st := 2 if k % 2 == 0 else 3
		face.call([Gb[2 * k], Gb[2 * k + 1], M[k]], st)
		face.call([Gb[2 * k + 1], Gb[(2 * k + 2) % 16], M[k]], st)
	# the girdle band
	for k in 16:
		face.call([Gt[k], Gt[(k + 1) % 16], Gb[(k + 1) % 16], Gb[k]], 4)
	# bezels (kites table -> girdle)
	for k in 8:
		face.call([T[k], S[(k + 7) % 8], Gt[2 * k], S[k]], 5 if k % 2 == 0 else 6)
	# stars
	for k in 8:
		face.call([T[k], T[(k + 1) % 8], S[k]], 7)
	# upper girdles
	for k in 8:
		var st2 := 8 if k % 2 == 0 else 9
		face.call([S[k], Gt[2 * k + 1], Gt[2 * k]], st2)
		face.call([S[k], Gt[(2 * k + 2) % 16], Gt[2 * k + 1]], st2)
	# the table
	face.call(T.duplicate(), 10)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func shader() -> Shader:
	if _shader == null: _shader = load("res://shaders/gem_cut.gdshader")
	return _shader

## the gem in place of the specimen: o.cut, o.cq (0..1, how well it was cut; a stone cut before the minigame — the
## old Cabochon / Faceted / Master — reads as fair, good, fine), the stone's colour and traits
static func build(root: Node3D, o: Dictionary, col: Color, traits: Array, seed_v: int) -> void:
	if o.has("facets"):
		_build_carved(root, o, col, traits, seed_v)
		return
	var q: float = float(o.get("cq", {"cab": 0.45, "facet": 0.6, "master": 0.85}.get(String(o.get("cut", "")), 0.7)))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(q, seed_v)
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("body", col)
	# (zoned: two colours across the gem, as an ametrine or a watermelon tourmaline cut)
	if "zoned" in traits:
		m.set_shader_parameter("body2", SpecMat.offset_hsl(col, 0.33, 0.0, 0.05))
		m.set_shader_parameter("zone_k", 1.0)
	m.set_shader_parameter("rutile_k", 1.0 if "rutile" in traits else 0.0)
	m.set_shader_parameter("glow_k", 0.35 if "anomaly" in traits else 0.0)
	m.set_shader_parameter("quality", q)
	m.set_shader_parameter("seed", float(seed_v % 997) * 0.37)
	m.set_shader_parameter("stage", float(o.get("cut_stage", N)))
	# (test key gemdbg=1|2|3: the way of light inside — the facet it leaves by, how long, where to)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gemdbg="): m.set_shader_parameter("debug", int(a.split("=")[1]))
	mi.material_override = m
	mi.set_meta("gem", true)
	# (the studio frames a find by its meshes' Geo — SpecUtil.box_of)
	var g := Geo.new()
	g.v = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	mi.set_meta("geo", g)
	root.add_child(mi)
	# a gem lies tilted to show its crown and turns on its own axis
	mi.rotation = Vector3(1.2, 0.0, 0.0)
	root.set_meta("gem_mat", m)

static func mat_of(root: Node3D) -> ShaderMaterial:
	return root.get_meta("gem_mat", null) if root else null

## (16.12) a gem cut at the lapidary's wheel: the very planes it got there (Lapidary saves them: its rough's faces
## where the wheel never reached, the facets a hair deep, the chips), drawn by the same shader as on the wheel
static func _build_carved(root: Node3D, o: Dictionary, col: Color, traits: Array, seed_v: int) -> void:
	if o.has("gem_col"):
		var gc: Array = o.gem_col
		col = Color(float(gc[0]), float(gc[1]), float(gc[2]))
	# (22.12, owner) the card's haze by the gem's own colour, not its species': a green demantoid stood on a garnet's red
	root.set_meta("glow", col)
	var pl: Array[Vector4] = []
	var kd := PackedFloat32Array()
	for p in Lapidary.rough_of(String(o.get("sid", "")), seed_v):
		pl.append(p)
		kd.append(0.0)
	for f in (o.facets as Array):
		pl.append(Vector4(float(f[0]), float(f[1]), float(f[2]), float(f[3])))
		kd.append(float(f[4]))
	var mi := MeshInstance3D.new()
	var fs := GemCuts.shave([], pl)
	mi.mesh = GemCuts.surface(fs, pl, kd)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/gem_carve.gdshader")
	m.set_shader_parameter("skin", preload("res://assets/lapidary/skin.png"))
	m.set_shader_parameter("body", col)
	# The studio may add a generated zone. New cuts store the bench's
	# zoning flag after RGB. Three-component colours are older saves.
	var paint: Array = o.get("gem_col", [])
	var zoned := bool(paint[3]) if paint.size() > 3 else ("zoned" in traits)
	if zoned:
		m.set_shader_parameter("body2", SpecMat.offset_hsl(col, 0.33, 0.0, 0.05))
		m.set_shader_parameter("zone_k", 1.0)
	m.set_shader_parameter("seed", float(seed_v % 997) * 0.37)
	mi.material_override = m
	mi.set_meta("gem", true)
	var g := Geo.new()
	g.v = GemCuts.points(fs)
	mi.set_meta("geo", g)
	root.add_child(mi)
	# (turned table up: the wheel may have laid the gem in the rough on its side — Lapidary, GemCuts.fit)
	var b := Basis.IDENTITY
	if o.has("cut_b"):
		var a: Array = o.cut_b
		b = Basis(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]))
	m.set_shader_parameter("crust", GemCuts.crust(fs, pl.size() - o.facets.size()))
	m.set_shader_parameter("display", 1.0)
	GemCuts.set_shell(m, fs, pl, kd)
	mi.basis = Basis(Vector3.RIGHT, 1.2) * b.inverse()
	root.set_meta("gem_mat", m)
	# (22.12) what the crystal kept inside: drawn behind the facets, named by the card (astra_genes, grown)
	if o.has("gem_in"):
		var inner: Dictionary = o.gem_in
		# (its size in the rough, as the wheel laid it: GemCuts.fit)
		var s := float(GemCuts.fit(GemCuts.make(String(o.cut)).planes, Lapidary.rough_of(String(o.get("sid", "")), seed_v), Lapidary.CENTRE).s)
		var sd := int(o.get("gem_seed", seed_v))
		var sid := String(o.get("sid", ""))
		GemInside.dress(m, inner, sd, b, s, Lapidary.CENTRE, sid, mi, String(o.cut))
		var at := GemInside.marks(inner, sd, b, s, Lapidary.CENTRE, sid)
		for k: String in inner:   # (a gene of the whole body, a colour: the table's far side)
			if not at.has(k): at[k] = [[Lapidary.CENTRE + b * Vector3(0.34, 0.5, 0.2) * s, b * Vector3.UP]]
		var grown := {}
		for k: String in at:
			grown[k] = (at[k] as Array).map(func(e: Array) -> Array: return [mi.transform * (e[0] as Vector3), mi.basis * (e[1] as Vector3)])
		root.set_meta("astra_genes", inner)
		root.set_meta("grown", grown)

const GemInside := preload("res://scripts/astra/gem_inside.gd")
