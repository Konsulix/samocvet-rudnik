extends RefCounted
## What a crystal kept inside, seen in the gem cut from it (22.12). The game side only hands over the keys; how each
## looks behind facets is this file's (and shaders/gem_carve.gdshader's) business.

## her gene keys that show inside a gem now; the game asks this list (Stones.gem_inner) — a key absent here stays with the rough
const KEYS: Array[String] = ["horsetail", "rutile", "phantom", "irid"]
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
			if k != "irid": window = true
			defines += "#define GEM_" + k.to_upper() + "\n"
	if defines.is_empty(): return
	if window: defines += "#define GEM_WINDOW\n"
	if not _variants.has(defines):
		var base: Shader = load("res://shaders/gem_carve.gdshader")
		var variant := Shader.new()
		variant.code = defines + base.code
		_variants[defines] = variant
	mat.shader = _variants[defines]

static func _film_angle(sd: int) -> float:
	return fmod(float(sd) * 2.39996, TAU)

## mat — the gem's gem_carve material (body colour, seed and shell already set or set right after); keys — the stone's genes, key -> its badge
## ("Rainbow film 63%" carries its share): of KEYS, and its colour gene, which needs no drawing;
## seed_v — the stone's own seed, the one its crystal was built by; turn — the gem's axes in the planes' space (table normal = turn * UP);
## size — the gem's scale in that space (1: girdle radius 1); centre — the middle of the gem there; sid — our species id.
## Called by the card (SpecGem) and by the wheel (Lapidary, again when another cut is chosen)
static func dress(mat: ShaderMaterial, keys: Dictionary, seed_v: int, turn: Basis, size: float, centre: Vector3, sid: String) -> void:
	_specialise(mat, keys)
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
