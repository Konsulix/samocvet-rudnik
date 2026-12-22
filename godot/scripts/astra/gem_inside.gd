extends RefCounted
## What a crystal kept inside, seen in the gem cut from it (22.12). The game side only hands over the keys; how each
## looks behind facets is this file's (and shaders/gem_carve.gdshader's) business.

## her gene keys that show inside a gem now; the game asks this list (Stones.gem_inner) — a key absent here stays with the rough
const KEYS: Array[String] = ["horsetail", "rutile", "phantom", "irid", "zoned", "ametrine", "bands", "iris_veil", "inkspots", "enhydro",
	"chlorite", "fire_plume", "anomaly", "trapiche", "silk", "keepers_loom", "hidden_horizon",
	"moon_tide", "aquamarine_inland_tide", "emerald_tide", "fern", "gilt_mica", "rose_suns", "ink", "living_tide",
	"planet", "malachite_mirage"]
const Planet := preload("res://scripts/astra/common/planet.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")

# Local XY lies under the table, Z points out through it.
const FRAME := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const RUTILE_DEPTH := 0.12

static func _plume(seed_v: int) -> Vector4:
	var f: Vector4 = load("res://scripts/astra/garnet.gd").horsetail_frame(seed_v)
	# The shallowest cut (rose) ends just 0.03 below the centre.
	# Leave glass between the common root and even that flat back.
	f.z -= 0.04
	return f

# The first draw of quartz_cluster._grow determines which way the spray leans.
static func _hand(seed_v: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v ^ 0x71f0ae65
	return -1.0 if rng.randf() < 0.5 else 1.0

# Keep the original program for plain gems. A combination compiles only
# once (ShaderFiles), even when changing cuts at the wheel. Badges do not make variants.

static func _specialise(mat: ShaderMaterial, keys: Dictionary, sid: String) -> void:
	var pr := program(keys, sid)
	if pr.is_empty(): return
	mat.shader = ShaderFiles.get_shader(pr[0], pr[1])

## the program such a gem is drawn by: [its name (a file of res://shaders/gen, if baked), its text]; [] — gem_carve itself
static func program(keys: Dictionary, sid: String) -> Array:
	var defines := ""
	var name := "gem"
	var windows := 0
	for k in KEYS:
		if k in keys and k not in ["horsetail", "rutile"]:
			if k not in ["irid", "zoned", "ametrine", "bands", "ink", "living_tide", "malachite_mirage"]: windows += 1
			defines += "#define GEM_" + k.to_upper() + "\n"
			name += "-" + k
	if defines.is_empty(): return []
	if "phantom" in keys and sid == "garnet":
		defines += "#define GEM_AMBER\n"
		name += "-amber"
	if "phantom" in keys and sid == "calcite":
		defines += "#define GEM_SPAR\n"
		name += "-spar"
	var coloured := "ink" in keys or "zoned" in keys or "ametrine" in keys or "bands" in keys
	if coloured: defines += "#define GEM_COLOUR\n"
	if "iris_veil" in keys or "fire_plume" in keys or "aquamarine_inland_tide" in keys: defines += "#define GEM_VEILS\n"
	if "chlorite" in keys or "anomaly" in keys: defines += "#define GEM_MINERAL\n"
	if "chlorite" in keys or "anomaly" in keys or "enhydro" in keys: defines += "#define GEM_OPTICS\n"
	if "silk" in keys or "fern" in keys: defines += "#define GEM_SILK_MAP\n"
	if "trapiche" in keys or "hidden_horizon" in keys or "emerald_tide" in keys: defines += "#define GEM_JARDIN\n"
	if "moon_tide" in keys or "gilt_mica" in keys or "rose_suns" in keys: defines += "#define GEM_FIELDS\n"
	if windows > 0:
		defines += "#define GEM_WINDOW\n"
		if windows == 1 and "planet" in keys: defines += "#define GEM_ORBIT_ONLY\n"
	var violet := "zoned" in keys and sid == "fluorite"
	var strata := "zoned" in keys and sid in ["emerald", "quartz", "cuprite", "calcite"]
	if strata:
		defines += "#define GEM_ZONE_" + sid.to_upper() + "\n"
		name += "-zone-" + sid
	if violet: defines += "#define GEM_VIOLET\n"
	if violet or strata or (windows > 0 and coloured and ("planet" in keys or "zoned" in keys or "ink" in keys)):
		defines += "#define GEM_WINDOW_DYE\n"
	if "planet" in keys or violet or (windows > 0 and "zoned" in keys):
		defines += "#define GEM_TIGHT_LOOP\n"
	if violet: name += "-violet"
	return [name, defines + (load("res://shaders/gem_carve.gdshader") as Shader).code]

## the programs the finds call for most (assets/astra/seed_genes.json: every species' first seeds), for the iOS build to
## bake (ShaderFiles.bake): name -> text. The rare rest is compiled on the phone when such a stone comes to the wheel
static func programs(most := 80) -> Dictionary:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/astra/seed_genes.json"))
	var count := {}
	var code := {}
	for sid: String in AstraSpecies.LIST:
		if not Lapidary.MOHS.has(sid): continue
		var t: Dictionary = table.get(String(AstraSpecies.LIST[sid].script), {})
		if t.is_empty(): continue
		for row: String in String(t.rows).split("|"):
			var keys := {}
			for i: String in row.split(" ", false): keys[String((t.keys as Array)[int(i)]).get_slice(":", 0)] = ""
			for k: String in SKIP.get(sid, []): keys.erase(k)
			var pr := program(keys, sid)
			if pr.is_empty(): continue
			count[pr[0]] = int(count.get(pr[0], 0)) + 1
			code[pr[0]] = pr[1]
	var names := count.keys()
	names.sort_custom(func(x: String, y: String) -> bool: return count[x] > count[y])
	var out := {}
	for n: String in names.slice(0, most): out[n] = code[n]
	return out

## the programs of the gems the player has, each on a gem's own mesh: compiled on the loading screen (Spec._warm), not as
## a gem's card opens; a stone being cut has its own made as the wheel's room opens
static func warm_materials() -> Array[Material]:
	var out: Array[Material] = []
	var seen := {}
	var mesh: Mesh
	for st: Dictionary in Save.d.get("coll", []):
		if not st.has("facets"): continue
		var sh: Shader = load("res://shaders/gem_carve.gdshader")
		var pr := program(Stones.gem_inner(st), String(st.get("sid", ""))) if st.has("astra") else []
		var name := String(pr[0]) if pr.size() else ""
		if seen.has(name): continue
		seen[name] = true
		if pr.size(): sh = ShaderFiles.get_shader(pr[0], pr[1])
		if mesh == null:
			var pl: Array[Vector4] = []
			for p: Vector4 in GemCuts.make("brilliant").planes: pl.append(p * Vector4(1, 1, 1, 0.3))
			var kd := PackedFloat32Array()
			kd.resize(pl.size())
			kd.fill(1.0)
			mesh = GemCuts.surface(GemCuts.shave([], pl), pl, kd)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_meta("warm_mesh", mesh)
		out.append(m)
	return out

## a gene that did not come out in one species' gem: it stays with the rough (our species id -> keys)
const SKIP := {}

# Styles shared with relic_walls. 0..3 are quartz_cluster's own,
# 4 cube, 5 amber, 6 cleavage, 7 snow, 8..11 beryl, 12 pale garnet,
# 13 pearl outline, 14 green flakes.
static func _ghost(sid: String, sd: int) -> int:
	match sid:
		"quartz": return load("res://scripts/astra/quartz_cluster.gd").draws(sd).z
		"amethyst": return 3
		"fluorite": return 4
		"garnet": return 5
		"calcite": return 6
		"alexandrite":
			var rng := RandomNumberGenerator.new()
			rng.seed = sd ^ 0x621039af
			for i in 5: rng.randf()
			var overgrowth := rng.randf()
			if overgrowth >= 0.60 and overgrowth < 0.74:
				return 7 if rng.randf() < 0.67 else 13
			return 14
		"emerald":
			var rng := RandomNumberGenerator.new()
			rng.seed = sd ^ 0x597c461
			rng.randf()
			return 8 if rng.randf() < 0.44 else 9
		"aquamarine":
			var rng := RandomNumberGenerator.new()
			rng.seed = sd ^ 0x4abde23
			rng.randf()
			rng.randf()
			return 10 if rng.randf() < 0.46 else 11
	return 2

# Absorption of the smoke band and tip in the roughs' growth_zones.
const ZONES := {
	"amethyst": [Vector3(2.40, 3.8, 0.70), Vector3(1.41, 2.38, 0.34)],
	"fluorite": [Vector3(1.6, 1.34, 0.28), Vector3(0.87, 0.14, 0.59)],
	"garnet": [Vector3(0.61, 2.38, 1.42), Vector3(0.13, 0.73, 1.15)],
	"emerald": [Vector3(-1.78, -0.66, -0.72), Vector3(0.89, 0.54, -0.62)],
	"aquamarine": [Vector3(2.26, 1.21, 0.73), Vector3(0.21, 0.85, 0.33)],
	"azurite": [Vector3(0.10, 0.32, 0.72), Vector3(0.014, 0.077, 0.31)],
	"quartz": [Vector3(1.47, 1.81, 2.1), Vector3(0.68, 0.94, 0.14)],
	"cuprite": [Vector3(-0.79, 0.33, 0.41), Vector3(-0.33, 0.12, 0.17)],
}

# First draws of fluorite._arrange. Keep the late overgrowth and the
# blue/plum variant even when only the badge and seed survived the cut.
static func _bands(mat: ShaderMaterial, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd ^ 0x5bc47f8e
	var hand := -1.0 if rng.randf() < 0.5 else 1.0
	var tone := rng.randf()
	var shade := rng.randf()
	rng.seed = sd ^ 0x1cb7ca42
	rng.randf()
	var chance := rng.randf()
	if chance < 0.64 or chance >= 0.76: chance = 0.70
	var bands: Dictionary = load("res://scripts/astra/fluorite.gd").band_palette(chance, tone, shade, hand)
	for key: String in bands: mat.set_shader_parameter("band_" + key, bands[key])

static func _colony(sid: String) -> Dictionary:
	match sid:
		"smoky", "calcite", "alexandrite": return load("res://scripts/astra/" + sid + ".gd").SHARED.inkspots
		"amethyst": return load("res://scripts/astra/amethyst2.gd").SHARED.inkspots
		"emerald": return load("res://scripts/astra/emerald.gd").STYLE.inkspots
		"aquamarine": return load("res://scripts/astra/aquamarine.gd").COLONIES
	return load("res://scripts/astra/quartz_cluster.gd").SHARED.inkspots

static func _film_angle(sd: int) -> float:
	return fmod(float(sd) * 2.39996, TAU)

# The badge measures surface area. Tabulate the angular distribution
# once per ideal cut, including pavilion and girdle. Use the same curved
# boundary as polished_film so choosing a longer cut preserves the share.
const SECTORS := 720
static var _film_areas := {}

static func _sectors(cut: String) -> PackedFloat32Array:
	if _film_areas.has(cut): return _film_areas[cut]
	var bins := PackedFloat32Array()
	bins.resize(SECTORS)
	var total := 0.0
	for poly: PackedVector3Array in GemCuts.shave([], GemCuts.make(cut).planes):
		for i in range(2, poly.size()):
			var a := FRAME.transposed() * (poly[0] - Lapidary.CENTRE)
			var b := FRAME.transposed() * (poly[i - 1] - poly[0])
			var c := FRAME.transposed() * (poly[i] - poly[0])
			var area := b.cross(c).length() * 0.5
			total += area
			var n := maxi(4, ceili(1400.0 * area))
			# Equal-area samples from the vertex to the opposite edge.
			for j in n:
				var p := a + b.lerp(c, fmod(0.61803399 * j, 1.0)) * sqrt((j + 0.5) / n)
				var xy := Vector2(p.x, p.y)
				var theta := xy.angle() - 0.29 * sin(5.2 * (xy.length() - 0.68)) - 0.12 * p.z
				bins[posmod(roundi(theta * SECTORS / TAU), SECTORS)] += area / n
	for i in SECTORS: bins[i] /= maxf(total, 0.0001)
	_film_areas[cut] = bins
	return bins

static func _film(cut: String, sd: int, badge: String) -> Vector2:
	var angle := _film_angle(sd)
	var area := clampf(badge.trim_suffix("%").split(" ")[-1].to_float() * 0.01, 0.0, 1.0) if "%" in badge else 0.38
	if area <= 0.0 or area >= 1.0: return Vector2(angle, area)
	var bins := _sectors(cut)
	var index := posmod(roundi(angle * SECTORS / TAU), SECTORS)
	var covered := bins[index]
	for i in range(1, SECTORS / 2):
		var next := bins[(index + i) % SECTORS] + bins[posmod(index - i, SECTORS)]
		if covered + next >= area:
			var width := i - 0.5 + clampf((area - covered) / maxf(next, 0.000001), 0.0, 1.0)
			return Vector2(angle, 2.0 * width / SECTORS)
		covered += next
	return Vector2(angle, 1.0)

## mat — the gem's gem_carve material (body colour, seed and shell already set or set right after); keys — the stone's genes, key -> its badge
## ("Rainbow film 63%" carries its share): of KEYS, and its colour gene, which needs no drawing;
## seed_v — the stone's own seed, the one its crystal was built by; turn — the gem's axes in the planes' space (table normal = turn * UP);
## size — the gem's scale in that space (1: girdle radius 1); centre — the middle of the gem there; sid — our species id.
## Called by the card (SpecGem) and by the wheel (Lapidary, again when another cut is chosen)
static func dress(mat: ShaderMaterial, keys: Dictionary, seed_v: int, turn: Basis, size: float, centre: Vector3, sid: String, mesh: MeshInstance3D, cut: String) -> void:
	_specialise(mat, keys, sid)
	# The flat back of a rose lies 0.03 below the origin. Move the
	# deposits up into the dome without moving the facet film or zones.
	mat.set_shader_parameter("dome_lift", 0.247 if cut == "rose" else 0.0)
	if "planet" in keys:
		var label := String(keys.planet)
		var index := Planet.NAMES.find(Planet.achievement_body(label))
		var pair := label == Planet.PAIR
		if index >= 0 and not mesh.has_node("GemOrbit"):
			var radius := 0.237 if pair or index == 6 else 0.326
			mat.set_shader_parameter("planet_id", index + 1)
			mat.set_shader_parameter("orbit", Vector4(0,0,0,radius))
			mat.set_shader_parameter("planet_noise", load("res://assets/astra/inclusions.png"))
			var orbit := Planet.Spin.new(mat,index,pair,seed_v)
			orbit.name = "GemOrbit"
			mesh.add_child(orbit)
	if "moon_tide" in keys or "gilt_mica" in keys or "rose_suns" in keys:
		mat.set_shader_parameter("fields", load("res://assets/astra/amethyst2_fields.png"))
	if "hidden_horizon" in keys:
		mat.set_shader_parameter("blue_hour", sid == "azurite")
	if "keepers_loom" in keys:
		var beryl := sid == "emerald"
		var pattern: Array = load("res://scripts/astra/emerald.gd").WEAVE if beryl else load("res://scripts/astra/aquamarine.gd").WEAVE
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v ^ (0x597c461 if beryl else 0x128762a5)
		for j in (3 if beryl else 1): rng.randf()
		var hand := -1.0 if rng.randf() < 0.5 else 1.0
		var copper := Vector3(1.54,0.177,0.075) if beryl else Vector3(1.23,0.222,0.062)
		var height := 1.03 if "enhydro" in keys else 1.22
		mat.set_shader_parameter("loom_base", 0.38 if "enhydro" in keys else 0.61)
		preload("res://scripts/astra/common/loom.gd").bind(mat,seed_v,Basis.IDENTITY,height,hand,pattern,
			{metal=copper, width=0.62, thick=0.49 if beryl else 0.38, depth=0.07})
	if "trapiche" in keys:
		var color := RandomNumberGenerator.new()
		color.seed = seed_v ^ 0x597c461
		color.randf()
		mat.set_shader_parameter("section_tint", color.randf())
	if "silk" in keys or "fern" in keys:
		var traits := RandomNumberGenerator.new()
		traits.seed = seed_v ^ 0x621039af
		for i in 3: traits.randf()
		mat.set_shader_parameter("silk_tone", traits.randf())
		mat.set_shader_parameter("silk_map", load("res://assets/astra/alex_silk.png"))
	if "trapiche" in keys or "hidden_horizon" in keys or "emerald_tide" in keys:
		mat.set_shader_parameter("jardin", load("res://assets/astra/emerald_garden.png"))
	if "enhydro" in keys:
		var water := mesh.get_node_or_null("GemWater") as Enhydro
		if not water:
			water = Enhydro.new()
			water.name = "GemWater"
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_v ^ 0x19a27c1
			var tone := rng.randf()
			# The same bevels, contact planes, inertia and damping as the
			# rough, in units of 0.485 girdle radii. Keep the slit shallow.
			water.shape([], 0.38, rng.randf(), tone, _hand(seed_v))
			water.transverse_only = false
			water.origin = Vector3(0, -0.16 if "phantom" in keys else (-0.87 if "keepers_loom" in keys else 0.02), 0.145)
			water.pocket = Basis(Vector3.BACK, (tone - 0.5) * 0.68) * Basis(Vector3.UP, 0.18)
			water.basis = turn * FRAME
			water.seal(mat)
			mesh.add_child(water)
		else:
			water.basis = turn * FRAME
	var garnet := {}
	if sid == "garnet" and ("phantom" in keys or "anomaly" in keys):
		garnet = load("res://scripts/astra/garnet.gd").gem_core(seed_v)
	if "anomaly" in keys:
		var style: Dictionary = load("res://scripts/astra/quartz_cluster.gd").SHARED.anomaly
		if sid == "garnet": style = load("res://scripts/astra/garnet.gd").SHARED.anomaly
		if sid == "emerald": style = load("res://scripts/astra/emerald.gd").STYLE.anomaly
		var phase := float(garnet.get("phase", -1.0))
		mat.set_shader_parameter("anomaly", phase if phase >= 0.0 else _film_angle(seed_v) / TAU)
		mat.set_shader_parameter("core_tone", garnet.get("tone", fposmod(float(seed_v % 997) * 0.37, 1.0)))
		mat.set_shader_parameter("eclipse_scale", style.scale)
		mat.set_shader_parameter("eclipse_tint", style.tint)
		mat.set_shader_parameter("eclipse_density_scale", style.density)
		mat.set_shader_parameter("eclipse_shift", style.shift)
		mat.set_shader_parameter("eclipse_cube", style.cubic)
	if "chlorite" in keys or "anomaly" in keys:
		mat.set_shader_parameter("mineral_map", load("res://assets/astra/garnet_growth.png"))
		mat.set_shader_parameter("flank", garnet.get("hand", _hand(seed_v)))
	if "iris_veil" in keys or "fire_plume" in keys or "aquamarine_inland_tide" in keys:
		preload("res://scripts/astra/common/iris_veil.gd").bind(mat, &"veil_clouds", &"veil_striae")
	if "iris_veil" in keys:
		mat.set_shader_parameter("beryl_veil", sid == "emerald")
	if "inkspots" in keys:
		preload("res://scripts/astra/common/dendrite.gd").bind(mat, seed_v, _colony(sid))
	if "bands" in keys: _bands(mat, seed_v)
	if "zoned" in keys and sid != "calcite":
		var zones: Array = ZONES.get(sid, ZONES.quartz)
		mat.set_shader_parameter("smoke_band", zones[0])
		mat.set_shader_parameter("tip_band", zones[1])
	if "irid" in keys:
		mat.set_shader_parameter("film", _film(cut, seed_v, String(keys.irid)))
	if "phantom" in keys:
		mat.set_shader_parameter("ghost_style", 12 if garnet.get("pale", false) else _ghost(sid, seed_v))
		var deposit := "emerald_garden" if sid in ["emerald", "aquamarine"] else "garnet_growth"
		if sid == "calcite":
			deposit = "inclusions"
			mat.set_shader_parameter("spar_deposit", load("res://scripts/astra/calcite.gd").gem_deposit(seed_v))
		mat.set_shader_parameter("relic_map", load("res://assets/astra/%s.png" % deposit))
	mat.set_shader_parameter("inner_axes", turn * FRAME)
	mat.set_shader_parameter("inner_origin", Vector4(centre.x, centre.y, centre.z, 1.0 / maxf(size, 0.0001)))
	mat.set_shader_parameter("has_plume", "horsetail" in keys)
	if "horsetail" in keys:
		mat.set_shader_parameter("plume", _plume(seed_v))
		mat.set_shader_parameter("fibres", load("res://assets/astra/garnet_fibres.png"))
	mat.set_shader_parameter("has_rutile", Rutile.KEY in keys)
	if Rutile.KEY in keys:
		var metal := "copper" if sid == "aquamarine" else "gold"
		mat.set_shader_parameter("rutile_depth", RUTILE_DEPTH)
		Rutile.bind(mat, seed_v, Basis.IDENTITY, 1.72, _hand(seed_v), {width=0.46, thick=1.17, metal=metal})

## where each shows, for the card's callouts: key -> [[point, normal]…] in the planes' space
static func marks(keys: Dictionary, seed_v: int, turn: Basis, size: float, centre: Vector3, _sid: String) -> Dictionary:
	var out := {}
	if "enhydro" in keys:
		out.enhydro = [[centre + turn * FRAME * Vector3(0.21, -0.42 if "keepers_loom" in keys else 0.01, 0.09) * size, turn * Vector3.UP]]
	if "irid" in keys:
		var f := Vector2.from_angle(_film_angle(seed_v)) * 0.68
		out.irid = [[centre + turn * FRAME * Vector3(f.x, f.y, 0.16) * size, turn * Vector3.UP]]
	if "phantom" in keys:
		out.phantom = [[centre + turn * FRAME * Vector3(-0.18, 0.26, 0.08) * size, turn * Vector3.UP]]
	if "horsetail" in keys:
		var f := _plume(seed_v)
		var spot := Vector2(-0.10, -0.17).rotated(atan2(f.y, f.x))
		out.horsetail = [[centre + turn * FRAME * Vector3(spot.x, spot.y, f.z) * size, turn * Vector3.UP]]
	if Rutile.KEY in keys:
		var spot := Vector3(-0.16 * _hand(seed_v), -0.12, RUTILE_DEPTH)
		out[Rutile.KEY] = [[centre + turn * FRAME * spot * size, turn * Vector3.UP]]
	return out
