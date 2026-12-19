## adapter probe (not Astra's): our life layer and our weight on Astra's stones.
##   -- reveal=106 astra=fluorite astra_life=moss,fern,flowers,fungi,flies,lichen [astra_life_raw]
##   -- astra_weigh                       prints her stones' mass against ours, then quits
## Our life normally takes its places from our rock (st.pick/nrm/hollows, keep_out) and its size from the find's
## scale (gene.scale). Here they come from her root's meta "life_spots" ([pos, normal] in root space) and her span.
## Two ways, to compare: `astra_life_raw` — her spots as they are, our scale 1 (what the hook gives today);
## without it — the adapter's fix: a dense pool of her rock's own up-facing triangles round her spots, clear of
## her crystals and her companion slot, and the scale brought to her stone's size.
extends RefCounted

static var kinds: Array = []      # what to grow (main.gd: astra_life=)
static var raw := false           # astra_life_raw
static var report := []           # one line per grown stone (printed by main)

## rock meshes by name, as she names them (she tags none: no meta "base", no material meta "rock")
const ROCK_NAMES := ["Lode", "Schist", "Marble", "Seam", "Matrix", "Bed", "Rock", "Slab"]
## our finds' span on the card (SpecimenBuilder.mass_of span, the mean over our fluorites and garnets — astra_weigh)
const OUR_SPAN := 1.72   # (astra_weigh 19.12: our fluorites 1.41..2.00, garnets 1.33..1.99)
const OUR_GS := 1.1      # the middle of our gene.scale 0.8..1.4

static func rock_meshes(root: Node3D) -> Array:
	var out := []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) in ROCK_NAMES or n.has_meta("base"): out.append(n)
	return out

static func span_of(root: Node3D) -> float:
	return float(SpecimenBuilder.mass_of(root).span)

## her crystals as one triangle soup in root space (everything that is no rock and no growth of ours)
## her thin carpets on the rock (a druse of grains, mica flakes, silver lace): not crystals a plant grows into,
## but a coat it would stand on or through
const CARPET_NAMES := ["Druse", "Druzy", "Mica", "Silver"]

static func crystal_soup(root: Node3D, rocks: Array, only := "all") -> TriangleMesh:
	var faces := PackedVector3Array()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n in rocks: continue
		if only == "big" and String(n.name) in CARPET_NAMES: continue
		if only == "carpet" and not String(n.name) in CARPET_NAMES: continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.has_meta("our_life"): continue
		var t := SpecUtil.rel_xform(mi, root)
		for f in mi.mesh.get_faces(): faces.append(t * f)
	if faces.is_empty(): return null
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	return tm

## something of her crystals right above p (within 1.2): a plant there grows into them
static func under_crystal(tm: TriangleMesh, p: Vector3, h := 1.2) -> bool:
	if tm == null: return false
	return not tm.intersect_segment(p + Vector3.UP * 0.004, p + Vector3.UP * h).is_empty()

## a dense pool of her rock's own surface: up-facing triangle centres within `reach` of one of her spots
static func dense_pool(root: Node3D, rocks: Array, spots: Array, reach: float, tm: TriangleMesh, slot: Dictionary) -> Array:
	var pool := []
	var big := crystal_soup(root, rocks, "big")
	var view := (SpecimenBuilder.VIEW_DIR + Vector3.UP * 0.35).normalized()
	for rk: MeshInstance3D in rocks:
		if rk.mesh == null: continue
		var t := SpecUtil.rel_xform(rk, root)
		var f := rk.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := t * f[i]
			var b := t * f[i + 1]
			var c := t * f[i + 2]
			var nn := (b - a).cross(c - a)
			if nn.length() < 1e-9: continue
			nn = nn.normalized()
			if nn.y < 0: nn = -nn   # (her winding: up is up)
			if nn.y < 0.35: continue
			var p := (a + b + c) / 3.0
			var near := false
			for q: Array in spots:
				if (q[0] as Vector3).distance_to(p) < reach:
					near = true
					break
			if not near: continue
			if not slot.is_empty() and Vector2(p.x - slot.pos.x, p.z - slot.pos.z).length() < float(slot.size) + 0.03: continue
			if under_crystal(tm, p): continue
			# (not behind her crystals from the viewer: through clear fluorite a plant there reads as grown inside it,
			# behind a garnet it is simply lost — astra_spots: a quarter of her fluorite spots, half of her garnet's)
			if big and not big.intersect_segment(p + nn * 0.01, p + view * 4.0).is_empty(): continue
			pool.append([p, nn])
	return pool

## grow `kinds` of our life on her stone, through our own builder's code (SpecimenBuilder._accents, _growths)
static func grow(root: Node3D, sd: int) -> void:
	if kinds.is_empty() or root == null: return
	var spots: Array = root.get_meta("life_spots", [])
	var slot: Dictionary = root.get_meta("companion_slot", {})
	var rocks := rock_meshes(root)
	var tm := crystal_soup(root, rocks)
	var span := span_of(root)
	var gs := 1.0 if raw else OUR_GS * span / OUR_SPAN
	var pool: Array = spots.duplicate()
	if not raw and rocks.size():
		pool = dense_pool(root, rocks, spots, 0.16, tm, slot)
		if pool.size() < spots.size(): pool = spots.duplicate()
	var line := "OURLIFE seed %d span %.2f gs %.2f rocks %s spots %d pool %d" % [sd, span, gs, rocks.map(func(r: Node) -> String: return String(r.name)), spots.size(), pool.size()]
	var under := 0
	for q: Array in spots:
		if under_crystal(tm, q[0]): under += 1
	line += " spots-under-crystal %d" % under
	if pool.is_empty():
		report.append(line + " NO SPOTS")
		return
	var b := SpecimenBuilder.new()
	b.root = root
	b.rng = Rng32.new(sd * 7 + 3)
	b.seed0 = sd
	b.boxes = []
	b.keep_out = []
	if not slot.is_empty(): b.keep_out.append([slot.pos, float(slot.size)])
	var nmap := {}
	for q: Array in pool: nmap[q[0]] = q[1]
	var prng := Rng32.new(sd * 31 + 11)
	var pick := func() -> Vector3: return pool[int(prng.next() * pool.size())][0]
	var nrm := func(v: Vector3) -> Vector3:
		if nmap.has(v): return nmap[v]
		var best := Vector3.UP
		var bd := INF
		for q: Array in pool:
			var d := (q[0] as Vector3).distance_squared_to(v)
			if d < bd:
				bd = d
				best = q[1]
		return best
	var st := {rocky = true, rock = rocks[0] if rocks.size() else root, pick = pick, nrm = nrm, pick_any = pick, hollows = [], hollows_all = [], irk = 0.0}
	var acc := []
	var tr := []
	var fly := []
	for k: String in kinds:
		match k:
			"moss": tr.append("moss")
			"fern": acc.append("fronds")
			"flowers": acc.append("flowers")
			"fungi": acc.append("mushrooms")
			"lichen": acc.append("lichen")
			"flies":
				fly = [["monarch", "apollo", "peacock", "swallowtail", "chestnut"][sd % 5]]
				acc.append("flies")   # (_accents returns at once on an empty list; an unknown accent grows nothing)
			_: acc.append(k)   # straw, pompom, needles, crust, dust...
	var gene := {accents = acc, palette = {pompom = 0, straw = 0, lichen = sd % 5, frond = sd % 3, moss = sd % 5, clouds = 0},
		scale = gs, nest = "", form = "", shroom_seed = sd, flora = sd % 8, shroom = sd % 8, fly_kinds = fly, fx = "",
		lustre = "glass"}
	b.gene_m = gene
	b.dt = {local = true, h = -100.0}
	var had := root.get_child_count()
	b._growths(null, null, Color.WHITE, tr, "single", "fluorite", st, false)
	b._accents(null, null, gene, st, "single")
	# how much of what grew stands under (or in) her crystals: instance origins with crystal right above
	var big := crystal_soup(root, rocks, "big")
	var carpet := crystal_soup(root, rocks, "carpet")
	var n_in := 0
	var n_cp := 0
	var n_all := 0
	for i in range(had, root.get_child_count()):
		var c := root.get_child(i)
		c.set_meta("our_life", true)
		for m in [c] + c.find_children("*", "", true, false):
			m.set_meta("our_life", true)
			if m is MultiMeshInstance3D and (m as MultiMeshInstance3D).multimesh:
				var mm := (m as MultiMeshInstance3D).multimesh
				var t := SpecUtil.rel_xform(m as Node3D, root)
				for j in range(0, mm.instance_count, maxi(1, mm.instance_count / 60)):
					var it := mm.get_instance_transform(j)
					if absf(it.basis.determinant()) < 1e-12: continue   # (an unused instance, collapsed)
					n_all += 1
					var o := t * it.origin
					if under_crystal(big, o, 0.8): n_in += 1
					elif under_crystal(carpet, o, 0.06): n_cp += 1
	line += " grew %s nodes %d under-crystal %d under-carpet %d of %d" % [b.grown.keys(), root.get_child_count() - had, n_in, n_cp, n_all]
	report.append(line)
	print(line)

## weight: her stones and ours, side by side (as Stones.settle weighs: vary 1, dl 1)
static func weigh_line(tag: String, root: Node3D, sid: String) -> String:
	var m := SpecimenBuilder.mass_of(root)
	var d := float(Stones.DENSITY.get(sid, 2.7))
	var g := Stones.MASS_K * (float(m.rock) * Stones.ROCK_D + float(m.min) * d) / pow(float(m.span), 3.0) * (1.0 + Stones.DEPTH_G)
	return "WEIGH %-22s span %.2f rock %.3f min %.3f -> %5d g" % [tag, float(m.span), float(m.rock), float(m.min), roundi(g)]

## the same, her rock tagged as rock (meta "base") and each of her crystal meshes counted by its triangles' volume
## of boxes as they are (one batched mesh = one box over all the crystals: the overcount stays — shown apart)
static func weigh_tagged(tag: String, root: Node3D, sid: String) -> String:
	for r: Node in rock_meshes(root): r.set_meta("base", true)
	var s := weigh_line(tag + " +base", root, sid)
	for r: Node in rock_meshes(root): r.remove_meta("base")
	return s

## the volume a mesh really holds (divergence theorem over its triangles; a closed batch of crystals sums them)
static func true_volume(mi: MeshInstance3D, root: Node3D) -> float:
	if mi.mesh == null: return 0.0
	var t := SpecUtil.rel_xform(mi, root)
	var f := mi.mesh.get_faces()
	var v := 0.0
	for i in range(0, f.size(), 3):
		v += (t * f[i]).dot((t * f[i + 1]).cross(t * f[i + 2])) / 6.0
	return absf(v)

## weight by the meshes' real volume (rock: ours by meta base / material meta rock, hers by name) — not boxes ×0.5
static func weigh_true(tag: String, root: Node3D, sid: String) -> String:
	var rk := 0.0
	var mn := 0.0
	var parts := []
	var rocks := rock_meshes(root)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.top_level or not mi.visible: continue
		var top: Node = mi
		while top.get_parent() and top.get_parent() != root: top = top.get_parent()
		if String(top.get_meta("gene", "body")) != "body": continue
		var v := true_volume(mi, root)
		var cm := mi.material_override
		if mi in rocks or mi.has_meta("base") or (cm and cm.has_meta("rock")): rk += v
		else: mn += v
		if mi in rocks or not root.has_meta("astra_frame"): continue
		parts.append("%s %.3f" % [mi.name, v])
	var span := float(SpecimenBuilder.mass_of(root).span)
	var d := float(Stones.DENSITY.get(sid, 2.7))
	var g := Stones.MASS_K * (rk * Stones.ROCK_D + mn * d) / pow(span, 3.0) * (1.0 + Stones.DEPTH_G)
	return "WEIGH %-22s TRUE rock %.3f min %.3f -> %5d g  %s" % [tag, rk, mn, roundi(g), parts]

## her spots as the card sees them: how many lie behind her crystals from the viewer (SpecimenBuilder.VIEW_DIR, a
## little from above) — a plant there shows through clear fluorite as if it grew inside it — and how far apart they are
static func spot_stats(root: Node3D) -> String:
	var spots: Array = root.get_meta("life_spots", [])
	var rocks := rock_meshes(root)
	var big := crystal_soup(root, rocks, "big")
	var view := (SpecimenBuilder.VIEW_DIR + Vector3.UP * 0.35).normalized()
	var behind := 0
	var near := 0.0
	var lo := INF
	var hi := -INF
	var ys := []
	for q: Array in spots:
		var p: Vector3 = q[0]
		if big and not big.intersect_segment(p + (q[1] as Vector3) * 0.01, p + view * 4.0).is_empty(): behind += 1
		var nd := INF
		for o: Array in spots:
			if o != q: nd = minf(nd, p.distance_to(o[0]))
		near += nd
		ys.append((q[1] as Vector3).y)
		lo = minf(lo, p.dot(SpecimenBuilder.VIEW_DIR))
		hi = maxf(hi, p.dot(SpecimenBuilder.VIEW_DIR))
	var slot: Dictionary = root.get_meta("companion_slot", {})
	return "SPOTS n %d behind-crystal %d mean-gap %.3f up %.2f depth %.2f..%.2f slot %.3f span %.2f" % [spots.size(), behind,
		near / maxf(1, spots.size()), ys.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(1, ys.size()), lo, hi,
		float(slot.get("size", 0.0)), span_of(root)]
