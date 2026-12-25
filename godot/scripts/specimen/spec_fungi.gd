class_name SpecFungi
extends RefCounted
## Mushrooms on the host rock (the "mushrooms" gene): eight kinds, every one a real mushroom — scans and models
## (assets/specimen/fungi, CREDITS.md there; made light by prototype/tools/mushrooms/shroom_prep.py), each mesh one unit
## tall on its foot, with its colour and relief baked into two textures and drawn by shaders/fungi_model.gdshader.
## A kind may have several looks — the fly agarics the red one and the golden — and a find grows one of them; a look
## may be several models mixed in one cluster (the boletes: four species side by side, or the same mushroom thrice over
## catches the eye); the panther caps come in three ages (grown, half open, a button), the honey fungus and the oysters
## as whole tufts. The glowing mycena glows, more so when the studio goes dark.
## A cluster grows from one spot on the rock: a grown one and young ones of every size around it.
## Decisions and placement use their own random stream (seeded from the stone).

const NAMES := ["fly agarics", "chanterelles", "boletes", "glowing mycena", "honey fungus", "morels", "blue oysters", "panther caps"]
const DIR := "res://assets/specimen/fungi/"
const SHADER: Shader = preload("res://shaders/fungi_model.gdshader")
const HALO: Shader = preload("res://shaders/fungi_halo.gdshader")
const GLOW_COL := Color(0.2, 1.0, 0.45)   # (the glowing ones' light on the rock round them)

## looks: the models of each look ([[name, ...], ...]; one look to a find, its models mixed in the cluster);
## k: how tall a grown one stands beside the size asked for; tuft: the model is a whole tuft (fewer of them, none tiny);
## ages: the look's models are one mushroom at three ages, grown to button; shelf: grows out of a steep face as gladly
## as on a flat one (the rest keep to rock that faces up, where there is any); glow, tint, gain, sat, rough: the material
## (own: a model's own gain; 25.12, the user: too light on the card — the pale ones held under what its lamps burn to white)
const KINDS := [
	{looks = [["agaric_red"], ["agaric_gold_a", "agaric_gold_b"]], k = 1.0, rough = 0.4, gain = 0.95, sat = 1.15,
		own = {agaric_gold_a = 0.7, agaric_gold_b = 0.7}},
	{looks = [["chanterelle"]], k = 0.66, gain = 1.05},
	{looks = [["bolete_brown", "bolete_jack", "bolete_suede", "bolete_wine"]], k = 0.82, rough = 0.45},
	{looks = [["mycena"]], k = 0.95, glow = 2.6, tint = Color(0.82, 0.92, 0.84), gain = 0.75, sat = 0.3},
	{looks = [["honey"]], k = 0.95, tuft = true, shelf = true, rough = 0.4},
	{looks = [["morel"]], k = 0.9, gain = 0.85},
	{looks = [["oyster"]], k = 0.85, tuft = true, shelf = true, rough = 0.45, gain = 0.62, sat = 1.2},
	{looks = [["panther_0", "panther_1", "panther_2"]], k = 1.05, ages = true, gain = 0.48, sat = 1.25},
]

static var _meshes := {}
static var look_pin := -1
static var _mats := {}
static var _halo: ShaderMaterial
static var _quad: QuadMesh

## does this stone grow mushrooms, and which kind (-1: none). Its own random stream, not the genome's.
## (the honey fungus grows on dead wood only: SpecWood asks for it by number)
static func roll(seed_v: int) -> int:
	var r := Rng32.new((seed_v * 2654435 + 4093) % 4294967296)
	if r.next() > 0.14:
		return -1
	return int(Stones.pick_w([[0, 3.0], [1, 2.5], [2, 2.5], [3, 1.4], [5, 1.6], [6, 1.3], [7, 1.6]], r))

## which look of its kind a find grows (one to a find, every cluster on it the same): from the stone's seed
static func find_look(seed_v: int, kind: int) -> int:
	var n: int = (KINDS[kind].looks as Array).size()
	return mini(int(Rng32.new((seed_v * 40503 + 977) % 4294967296).next() * n), n - 1)

static func model(name: String) -> Mesh:
	if not _meshes.has(name):
		_meshes[name] = load(DIR + name + ".obj") as Mesh
	return _meshes[name]

static func mat_of(name: String, kind: int) -> ShaderMaterial:
	if _mats.has(name):
		return _mats[name]
	var K: Dictionary = KINDS[kind]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tex_d", load(DIR + name + "_d.png"))
	m.set_shader_parameter("tex_n", load(DIR + name + "_n.png"))
	var t: Color = K.get("tint", Color(1, 1, 1))
	m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	m.set_shader_parameter("gain", float((K.get("own", {}) as Dictionary).get(name, K.get("gain", 1.1))))
	m.set_shader_parameter("sat", float(K.get("sat", 1.0)))
	m.set_shader_parameter("rough", float(K.get("rough", 0.55)))
	m.set_shader_parameter("glow", float(K.get("glow", 0.0)))
	_mats[name] = m
	return m

## (the first model of a kind: for the shader's warm-up at the start)
static func mesh(kind: int) -> Mesh:
	return model(String(((KINDS[kind].looks as Array)[0] as Array)[0]))

static func material(kind: int) -> ShaderMaterial:
	return mat_of(String(((KINDS[kind].looks as Array)[0] as Array)[0]), kind)

## one cluster of `kind` round a spot of `spots` ([pos, normal]); size: the height of a grown one
## blockers: the crystals ({bounds, inverse}: their box in their own axes, and the way into them) no cap may grow into.
## Gives the spot of the biggest cap, or an empty array when none found room
## pick: the look of the kind (find_look); -1 — any
static func cluster(parent: Node3D, rng: Rng32, spots: Array, kind: int, count: int, size: float, blockers: Array = [], pick := -1) -> Array:
	if spots.is_empty():
		return []
	var K: Dictionary = KINDS[kind]
	var looks: Array = K.looks
	var look: Array = looks[mini(int(rng.next() * looks.size()), looks.size() - 1)]
	if pick >= 0: look = looks[mini(pick, looks.size() - 1)]
	if look_pin >= 0: look = looks[mini(look_pin, looks.size() - 1)]   # (tests/fungi_view: this look and no other)
	var tuft: bool = K.get("tuft", false)
	var ages: bool = K.get("ages", false)
	if tuft: count = maxi(1, int(ceil(count / 4.0)))
	# rock that faces up, where there is any: a wide cap standing off a wall hangs in the air beside it
	var base: Array = spots
	var lean := 0.0 if K.get("shelf", false) else 0.3
	var tops := spots.filter(func(q: Array) -> bool: return (q[1] as Vector3).y > lean)
	if tops.size(): base = tops
	# the rock's sides, the near ones first (the viewer looks along -Z): where the top is all crystals, a grown one
	# stands out from a side and turns up, as mushrooms do from a bank
	var sides := spots.filter(func(q: Array) -> bool: return (q[1] as Vector3).y <= lean and (q[1] as Vector3).y > -0.15 and (q[1] as Vector3).z > -0.3)
	if sides.is_empty(): sides = spots
	var c0: Array = base[int(rng.next() * base.size())]
	var reach := size * (0.9 if kind == 3 else 1.4)
	var near := []
	for s in base:
		if (s[0] as Vector3).distance_to(c0[0]) < reach: near.append(s)
	if near.is_empty(): near = [c0]
	var placed := {}      # model -> [transforms, tints]
	var first: Array = []
	var biggest := 0.0
	for k in count:
		# a few tries for a spot clear of the crystals; none clear, and this one never comes up
		# (the grown one first looks for room at its full size over all the rock that faces up, then on its sides, and
		# shrinks only then; the young ones gather round wherever it stood. It used to try only by one spot and shrink
		# at once: on a find with the crystals over half its rock only the young ones grew, a speck a few hundredths of it)
		var tries := 48 if k == 0 else 20
		for attempt in tries:
			var a2 := attempt - 28 if k == 0 else attempt
			var pool: Array = (base if attempt < 14 else sides if attempt < 28 else spots) if k == 0 else near if attempt < 5 else base if attempt < 11 else spots
			var at: Array = c0 if k == 0 and attempt == 0 else pool[int(rng.next() * pool.size())]
			var p: Vector3 = at[0]
			var nrm: Vector3 = at[1]
			# mostly upright, leaning a little off the rock face
			var up := (nrm.lerp(Vector3.UP, 0.7) + Vector3(rng.next() - 0.5, 0, rng.next() - 0.5) * 0.35).normalized()
			# a grown one or two, then young ones of every size, down to buttons (a tuft is never tiny)
			var grow := 1.0 if k == 0 else 0.25 + 0.75 * pow(rng.next(), 1.4)
			if tuft and k > 0: grow = 0.55 + 0.45 * rng.next()
			var name: String = look[mini(int(rng.next() * look.size()), look.size() - 1)]
			if ages: name = look[0] if grow > 0.7 else look[1] if grow > 0.42 else look[2]
			# (no room by the crystals: a smaller one may find it)
			var s := size * float(K.k) * grow * (1.0 if a2 < 5 else 0.72 if a2 < 9 else 0.5 if a2 < 14 else 0.34)
			var b := Basis(SpecUtil.quat_to(Vector3.UP, up)) * Basis(Vector3.UP, rng.next() * TAU)
			b = b * Basis.from_scale(Vector3(s * (0.92 + rng.next() * 0.18), s * (0.9 + rng.next() * 0.22), s * (0.92 + rng.next() * 0.18)))
			# (out of a side: rooted deeper, the stem's foot inside the rock and not in the air past its edge)
			var xf := Transform3D(b, p - nrm * s * lerpf(0.04, 0.14, clampf(1.0 - nrm.y, 0.0, 1.0)))
			var box := model(name).get_aabb()
			# (a cap's rim may touch a crystal: its box drawn in a little)
			var core := box.grow(-0.1 * minf(box.size.x, box.size.z))
			var hit := false
			for bl: Dictionary in blockers:
				if ((bl.inverse as Transform3D) * xf * core).intersects(bl.bounds):
					hit = true
					break
			if hit:
				continue
			var v := 0.88 + rng.next() * 0.22
			if not placed.has(name): placed[name] = [[], []]
			(placed[name][0] as Array).append(xf)
			(placed[name][1] as Array).append(Color(v, v * (0.96 + rng.next() * 0.06), v))
			if first.is_empty(): first = [xf * box.get_center(), xf.basis.y.normalized()]
			biggest = maxf(biggest, s)
			if k == 0:
				near = []
				for q in spots:
					if (q[1] as Vector3).y > -0.15 and (q[0] as Vector3).distance_to(p) < reach: near.append(q)
				if near.is_empty(): near = [at]
			break
	# (a cramped find, crystals over all its rock: the one that found room shrank to a speck a few hundredths of the
	# find — named on the card, pointed at, and not to be seen. Less than half the size asked for: none grew)
	if first.is_empty() or biggest < size * float(K.k) * 0.5:
		return []
	for name: String in placed:
		var xfs: Array = placed[name][0]
		var tints: Array = placed[name][1]
		var buf := SpecUtil.mm_buf(xfs.size())
		for k in xfs.size():
			SpecUtil.put(buf, k, xfs[k], tints[k])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = model(name)
		mm.instance_count = xfs.size()
		mm.buffer = buf
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat_of(name, kind)
		mi.set_meta("ibuf", buf)
		mi.set_meta("stand", true)   # (a butterfly does not land in them: SpecButterfly.Fly._look_round)
		parent.add_child(mi)
	# the glowing ones: a soft light round every cap, and a little of it on the rock
	if float(K.get("glow", 0.0)) > 0.0:
		if _halo == null:
			_halo = ShaderMaterial.new()
			_halo.shader = HALO
			_halo.render_priority = 100   # (after the crystals' glass, which draws over what is behind it)
			_quad = QuadMesh.new()
		var caps := []
		for name: String in placed:
			for xf: Transform3D in placed[name][0]:
				caps.append(xf)
		var hb := SpecUtil.mm_buf(caps.size())
		for k in caps.size():
			var cx: Transform3D = caps[k]
			var s := cx.basis.y.length()
			SpecUtil.put(hb, k, Transform3D(Basis.from_scale(Vector3.ONE * s * 1.25), cx * Vector3(0, 0.88, 0)), Color(rng.next(), 1, 1, 1))
		var hm := MultiMesh.new()
		hm.transform_format = MultiMesh.TRANSFORM_3D
		hm.use_colors = true
		hm.mesh = _quad
		hm.instance_count = caps.size()
		hm.buffer = hb
		var hi := MultiMeshInstance3D.new()
		hi.multimesh = hm
		hi.material_override = _halo
		hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(hi)
		var lt := OmniLight3D.new()
		lt.light_color = GLOW_COL
		lt.light_energy = 0.7
		lt.omni_range = size * 2.6
		lt.omni_attenuation = 1.4
		lt.position = first[0] + (first[1] as Vector3) * size * 0.25
		parent.add_child(lt)
	# the middle of the biggest cap
	return first
