extends RefCounted
## What a crystal kept inside, seen in the gem cut from it (22.12). The game side only hands over the keys; how each
## looks behind facets is this file's (and shaders/gem_carve.gdshader's) business.

## her gene keys that show inside a gem now; the game asks this list (Stones.gem_inner) — a key absent here stays with the rough
const KEYS: Array[String] = ["horsetail", "rutile", "phantom", "irid", "zoned", "ametrine", "bands", "iris_veil", "inkspots", "enhydro",
	"chlorite", "fire_plume", "anomaly"]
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
# once, even when changing cuts at the wheel. Badges do not make variants.
static var _variants := {}

static func _specialise(mat: ShaderMaterial, keys: Dictionary) -> void:
	var defines := ""
	var window := false
	for k in KEYS:
		if k in keys and k not in ["horsetail", "rutile"]:
			if k not in ["irid", "zoned", "ametrine", "bands"]: window = true
			defines += "#define GEM_" + k.to_upper() + "\n"
	if defines.is_empty(): return
	if "zoned" in keys or "ametrine" in keys or "bands" in keys: defines += "#define GEM_COLOUR\n"
	if "iris_veil" in keys or "fire_plume" in keys: defines += "#define GEM_VEILS\n"
	if "chlorite" in keys or "anomaly" in keys: defines += "#define GEM_MINERAL\n"
	if "chlorite" in keys or "anomaly" in keys or "enhydro" in keys: defines += "#define GEM_OPTICS\n"
	if window: defines += "#define GEM_WINDOW\n"
	if not _variants.has(defines):
		var base: Shader = load("res://shaders/gem_carve.gdshader")
		var variant := Shader.new()
		variant.code = defines + base.code
		_variants[defines] = variant
	mat.shader = _variants[defines]

# Absorption of the smoke band and tip in the roughs' growth_zones.
const ZONES := {
	"amethyst": [Vector3(2.40, 3.8, 0.70), Vector3(1.41, 2.38, 0.34)],
	"fluorite": [Vector3(1.6, 1.34, 0.28), Vector3(0.87, 0.14, 0.59)],
	"garnet": [Vector3(0.61, 2.38, 1.42), Vector3(0.13, 0.73, 1.15)],
	"emerald": [Vector3(-1.78, -0.66, -0.72), Vector3(0.89, 0.54, -0.62)],
	"aquamarine": [Vector3(2.26, 1.21, 0.73), Vector3(0.21, 0.85, 0.33)],
	"azurite": [Vector3(0.10, 0.32, 0.72), Vector3(0.014, 0.077, 0.31)],
	"quartz": [Vector3(1.47, 1.81, 2.1), Vector3(0.68, 0.94, 0.14)],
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

## mat — the gem's gem_carve material (body colour, seed and shell already set or set right after); keys — the stone's genes, key -> its badge
## ("Rainbow film 63%" carries its share): of KEYS, and its colour gene, which needs no drawing;
## seed_v — the stone's own seed, the one its crystal was built by; turn — the gem's axes in the planes' space (table normal = turn * UP);
## size — the gem's scale in that space (1: girdle radius 1); centre — the middle of the gem there; sid — our species id.
## Called by the card (SpecGem) and by the wheel (Lapidary, again when another cut is chosen)
static func dress(mat: ShaderMaterial, keys: Dictionary, seed_v: int, turn: Basis, size: float, centre: Vector3, sid: String, mesh: MeshInstance3D) -> void:
	_specialise(mat, keys)
	if "enhydro" in keys:
		var water := mesh.get_node_or_null("GemWater") as Enhydro
		if not water:
			water = Enhydro.new()
			water.name = "GemWater"
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_v ^ 0x19a27c1
			var tone := rng.randf()
			# The same bevels, contact planes, inertia and damping as the
			# rough, in units of 0.62 girdle radii. Keep the slit shallow.
			water.shape([], 0.38, rng.randf(), tone, _hand(seed_v))
			water.transverse_only = false
			water.origin = Vector3(0, -0.16 if "phantom" in keys else 0.02, 0.145)
			water.pocket = Basis(Vector3.BACK, (tone - 0.5) * 0.24) * Basis(Vector3.UP, 0.18)
			water.basis = turn * FRAME
			water.seal(mat)
			mesh.add_child(water)
		else:
			water.basis = turn * FRAME
	if "anomaly" in keys:
		var style: Dictionary = load("res://scripts/astra/quartz_cluster.gd").SHARED.anomaly
		if sid == "garnet": style = load("res://scripts/astra/garnet.gd").SHARED.anomaly
		if sid == "emerald": style = load("res://scripts/astra/emerald.gd").STYLE.anomaly
		mat.set_shader_parameter("anomaly", fposmod(_film_angle(seed_v) / TAU, 1.0))
		mat.set_shader_parameter("eclipse_scale", style.scale)
		mat.set_shader_parameter("eclipse_tint", style.tint)
		mat.set_shader_parameter("eclipse_density_scale", style.density)
		mat.set_shader_parameter("eclipse_shift", style.shift)
		mat.set_shader_parameter("eclipse_cube", style.cubic)
	if "chlorite" in keys or "anomaly" in keys:
		mat.set_shader_parameter("mineral_map", load("res://assets/astra/garnet_growth.png"))
		mat.set_shader_parameter("flank", _hand(seed_v))
	if "iris_veil" in keys or "fire_plume" in keys:
		preload("res://scripts/astra/common/iris_veil.gd").bind(mat, &"veil_clouds", &"veil_striae")
	if "inkspots" in keys:
		preload("res://scripts/astra/common/dendrite.gd").bind(mat, seed_v, _colony(sid))
	if "bands" in keys: _bands(mat, seed_v)
	if "zoned" in keys:
		var zones: Array = ZONES.get(sid, ZONES.quartz)
		mat.set_shader_parameter("smoke_band", zones[0])
		mat.set_shader_parameter("tip_band", zones[1])
	if "irid" in keys:
		var badge := String(keys.irid)
		var area := clampf(badge.trim_suffix("%").split(" ")[-1].to_float() * 0.01, 0.0, 1.0) if "%" in badge else 0.38
		mat.set_shader_parameter("film", Vector2(_film_angle(seed_v), area))
	if "phantom" in keys:
		var style := 2
		if sid == "quartz": style = load("res://scripts/astra/quartz_cluster.gd").draws(seed_v).z
		if sid == "fluorite": style = 4
		if sid == "amethyst": style = 3
		mat.set_shader_parameter("ghost_style", style)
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
		out.enhydro = [[centre + turn * FRAME * Vector3(0.31, 0.01, 0.09) * size, turn * Vector3.UP]]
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
