## Common life on Astra specimens. The diagnostic weighing and spot tools
## below stay separate: no mesh readback or triangle soups during growth.
extends RefCounted

const Plants := preload("res://scripts/astra/life_plants.gd")
const Flight := preload("res://scripts/astra/life_flight.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
static var kinds: Array = []:
	set(value):
		kinds = value
		Survey.enabled = value.has("flies")
		Survey.crowns = value.any(func(k): return k in ["mushrooms","fungi","flowers","fern","fronds","moss","lichen"])
		Survey.ground = Survey.crowns
		Plants.prepare(value)
		if Survey.enabled: Flight.prepare()
static var raw := false
static var report := []

## (21.12, build 127) in the game there is no test key: every find rolls its own life from its seed, as our
## stones do (each kind on its own chance), and what grew gets a chip. Chances — about our genome's.
const ROLL := {"moss": 0.40, "lichen": 0.30, "fern": 0.30, "flowers": 0.35, "fungi": 0.30, "flies": 0.20}
const CHIP := {"moss": "Moss", "lichen": "Lichen", "fronds": "Ferns", "fern": "Ferns", "flowers": "Flowers",
		"mushrooms": "Mushrooms", "fungi": "Mushrooms"}
const FLY := "life_fly_"   # + its kind: a butterfly's key among a stone's genes
static var _all_ready := false
## set by a test key (astra_life=…): then every stone grows exactly those kinds
static var forced := false

static func roll(sd: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 0x51f3
	var out := []
	for k: String in ROLL:
		if rng.randf() < float(ROLL[k]): out.append(k)
	# (21.12) every stone grows something: none fell — one plant kind by the same weights (on a stone with no rock it
	# finds no room and grows nothing, with no chip)
	if out.is_empty() or out == ["flies"]:
		var plants := ["moss", "lichen", "fern", "flowers", "fungi"]
		var sum := 0.0
		for k: String in plants: sum += float(ROLL[k])
		var x := rng.randf() * sum
		for k: String in plants:
			x -= float(ROLL[k])
			if x <= 0.0:
				out.append(k)
				break
	return out

## the game's path: no forced kinds from a test key — roll them from the seed
static func grow_rolled(root: Node3D, sd: int) -> void:
	if root == null or root.has_meta("astra_life_applied"): return
	var mine := roll(sd)
	if mine.is_empty():
		_release_maps(root)
		return
	if not _all_ready:
		kinds = ROLL.keys()   # the setter loads every pack once (kinds is not "forced": each stone rolls its own)
		_all_ready = true
	grow(root, sd, mine)

static func _release_maps(root: Node3D) -> void:
	for key in ["life_top","life_geometry","life_field","life_beads"]:
		if root.has_meta(key): root.remove_meta(key)

static func grow(root: Node3D, sd: int, only: Array = []) -> void:
	var kinds := only if not only.is_empty() else kinds
	if kinds.is_empty() or root == null or root.has_meta("astra_life_applied"): return
	root.set_meta("astra_life_applied",true)
	var start := Time.get_ticks_usec()
	if root.has_meta("skull_genes"):
		kinds = preload("res://scripts/astra/skull_life.gd").prepare(root,sd,kinds,only.is_empty())
		if kinds.is_empty():
			_release_maps(root)
			return
	var width: float = root.get_meta("mass",{}).get("span",0.0)
	if width<=0.0: width=span_of(root)
	var plants := Plants.new()
	plants.grow(root,sd,kinds,width,raw)
	var sites := []
	var flock := []
	if "flies" in kinds:
		var pilot := Flight.new()
		pilot.setup(root,sd,width,plants.tips,plants.obstacles)
		sites=pilot.sites
		if plants.moss: plants.moss.finish(root,sites)
		root.add_child(pilot)
		flock.append(pilot)
		for kind: String in Flight.flock(sd, int(root.get_meta("life_mine",-1))).slice(1):
			var mate := Flight.new()
			mate.follow(root,sd,pilot,kind)
			root.add_child(mate)
			flock.append(mate)
	elif plants.moss: plants.moss.finish(root,sites)
	_release_maps(root)
	_chips(root, plants, flock, sd)
	var line := "OURLIFE seed %d span %.2f grew %s butterflies %d perches %d in %.2f ms" % [sd,width,plants.counts,flock.size(),sites.size(),(Time.get_ticks_usec()-start)*0.001]
	report.append(line)
	print(line)

## (22.12) flowers and mushrooms by kind too, "Tiger lilies", "Fly agarics": the seed's own (life_plants.gd flowers, fungi)
static func kind_name(k: String, sd: int, area := -1) -> String:
	var nm := String(CHIP.get(k, k))
	if k == "flowers": nm = SpecFlora.NAMES[Plants.our_kind("flowers", sd, area)]
	elif k in ["mushrooms", "fungi"]: nm = SpecFungi.NAMES[Plants.our_kind("mushrooms", sd, area)]
	return nm.substr(0, 1).to_upper() + nm.substr(1)

## what grew is named on the card: the root's astra_genes + grown (a point for the callout)
static func _chips(root: Node3D, plants: RefCounted, flock: Array, sd: int) -> void:
	var an: Dictionary = root.get_meta("astra_genes", {})
	var grown: Dictionary = root.get_meta("grown", {})
	var mid := Vector3(0, float(root.get_meta("mass", {}).get("span", 1.0)) * 0.2, 0)
	for k: String in plants.counts:
		if int(plants.counts[k]) <= 0 or not CHIP.has(k): continue
		var id := "life_" + String(CHIP[k]).to_lower()
		if an.has(id): continue
		an[id] = kind_name(k, sd, int(root.get_meta("life_mine",-1)))
		var at: Vector3 = plants.pins.get(k,mid)
		grown[id] = [[at, Vector3.UP]]
	# (22.12) butterflies by kind, as our stones name them: "Apollo", "Swallowtail ×2"; the callout goes to its first perch
	var many := {}
	for f: Node3D in flock: many[f.fly.kind] = int(many.get(f.fly.kind, 0)) + 1
	for f: Node3D in flock:
		var id := FLY + String(f.fly.kind)
		if an.has(id): continue
		var nm := SpecButterfly.label(f.fly.kind, many[f.fly.kind])
		an[id] = nm.substr(0, 1).to_upper() + nm.substr(1)
		grown[id] = [[f.sites[f.current][0], f.sites[f.current][1]]] if not (f.sites as Array).is_empty() else [[mid, Vector3.UP]]
	root.set_meta("astra_genes", an)
	root.set_meta("grown", grown)

const ROCK_NAMES := ["Lode", "Schist", "Marble", "Seam", "Matrix", "Bed", "Rock", "Slab"]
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
