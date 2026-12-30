# Worker input is immutable mesh resources and transforms, never live nodes.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz_point.gd")
const Amethyst := preload("res://scripts/astra/amethyst2_point.gd")
const COUNT := 10
const OPTICS := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
var pieces: Array[ArrayMesh] = []
var contour := PackedVector3Array()
var _rng := RandomNumberGenerator.new()


func build(parts: Array, seed_value: int, species: String, habit: String, colour: Color,
		maps: Dictionary) -> void:
	_rng.seed = seed_value ^ 34129
	var mineral := {}
	var host := {}
	var samples := PackedVector3Array()
	for part: Dictionary in parts:
		var mesh: ArrayMesh = part.mesh
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var xf: Transform3D = part.xf
		for i in range(0, points.size(), maxi(1, ceili(points.size() / 740.0))):
			samples.append(xf * points[i])
		if part.base:
			host = part
		elif mineral.is_empty() or part.rank > mineral.rank:
			mineral = part
	# Support points for the camera, so a tall tip can approach the title
	# without the empty corners of a rotating AABB pumping the stone up and down.
	for i in 72:
		var y := 2.0 * (i + 0.5) / 72.0 - 1.0
		var r := sqrt(1.0 - y * y)
		var axis := Vector3(r * cos(i * 2.39996), y, r * sin(i * 2.39996))
		var best := -INF
		var tip := Vector3.ZERO
		for p in samples:
			var d := axis.dot(p)
			if d > best:
				best = d
				tip = p
		if not contour.has(tip): contour.append(tip)
	var kind: StringName = mineral.get("name", &"")
	var native := kind in [&"NativeGold", &"Specularite", &"cranium"]
	var cuts := Rng32.new(seed_value + 413)
	var surface: Material
	for i in COUNT:
		if i == 5 and not host.is_empty():
			pieces.append(_fragment(host))
		elif native:
			pieces.append(_fragment(mineral))
		elif not maps.is_empty():
			pieces.append(_point(maps, i))
		else:
			# Use the game's ordinary habit and colour, without its genome.
			var broken := habit in ["nugget", "obsidian", "botryoid", "fossil"]
			if not surface: surface = _surface(species, colour, broken)
			if broken:
				pieces.append(_fracture(&"", Vector3.ZERO, surface))
			else:
				var cfg := {h = 0.52 + cuts.next() * 0.58, blunt = species in ["aquamarine", "emerald"]}
				var crystal := RockKit.crystal(habit, cuts, cfg).to_mesh()
				crystal.surface_set_material(0, surface)
				pieces.append(crystal)


func _surface(species: String, colour: Color, broken: bool) -> Material:
	var metal := species in ["pyrite", "galena", "nativecu", "gold", "hematite"]
	if metal or broken:
		var solid := StandardMaterial3D.new()
		solid.albedo_color = colour
		solid.metallic = 0.87 if metal else 0.0
		solid.roughness = 0.24 if metal else 0.35
		return solid
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/astra_levitation_surface.gdshader")
	var dye := colour.srgb_to_linear()
	glass.set_shader_parameter("albedo", Vector3(dye.r, dye.g, dye.b))
	glass.set_shader_parameter("tint_k", 0.6)
	glass.set_shader_parameter("frost_k", 0.09)
	glass.set_shader_parameter("g_seed", _rng.randf() * 40.0)
	return glass


func _fragment(part: Dictionary) -> ArrayMesh:
	return _fracture(part.name, (part.mesh as Mesh).get_aabb().get_center(), part.mat)


# Grow a single clean solid. Its glass traces the actual bevelled shape
# without the specimen's neighbours, deposits, zoning or colour mutations.
func _point(maps: Dictionary, index: int) -> ArrayMesh:
	var b := Batch.new()
	var glass := ShaderMaterial.new()
	var radius := 0.19
	var length := radius * _rng.randf_range(2.85, 4.65)
	var both := index % 3 == 0
	glass.shader = maps.shader
	if maps.has("fields"):
		var gem := Amethyst.new(Vector3.ZERO, Vector3.UP, radius, length, 0, 0.03, _rng, both)
		gem.draw(b, -1)
		glass.set_shader_parameter("fields", maps.fields)
		glass.set_shader_parameter("quartz_density", 1.14)
		glass.set_shader_parameter("hue", 0.38)
	else:
		var gem := Quartz.new(_rng, Vector3.ZERO, Vector3.UP, 0, length, radius, 0.14, both)
		gem.emit(b, 0)
		glass.set_shader_parameter("veils", maps.veils)
		glass.set_shader_parameter("striae", maps.striae)
		glass.set_shader_parameter("bed", Vector4(1, 1, 0, 0))
		glass.set_shader_parameter("count", 1)
		glass.set_shader_parameter("quartz_tint", 0.43)
		var traits := Vector4(gem.height, gem.phase, gem.haze, gem.wear)
		var data := {cores = Vector4(0, 0, 0, radius), spins = Vector4(0, 0, 0, 1),
				widths = gem.widths, crowns = gem.crown, cuts = gem.chip, breaks = gem.fracture, traits = traits}
		for key in data:
			var values := PackedVector4Array()
			values.resize(16)
			values[0] = data[key]
			glass.set_shader_parameter(key, values)
	glass.set_shader_parameter("free_crystal", true)
	return _mesh(b, glass)


# A chipped edge between two fracture planes. Mica peels into thin leaves,
# bone bends along the cranium, native metal has broad dented facets.
func _fracture(kind: StringName, centre: Vector3, mat: Material) -> ArrayMesh:
	var b := Batch.new()
	var n := _rng.randi_range(5, 9)
	var thick := _rng.randf_range(0.38, 0.91)
	if kind == &"Specularite": thick *= 0.26
	if kind == &"cranium": thick *= 0.48
	var narrow := _rng.randf_range(0.42, 0.95)
	var origin := centre + Vector3(_rng.randf_range(-0.3, 0.3), 0.12, _rng.randf_range(-0.22, 0.22))
	var top := origin + Vector3(0.025, thick * 0.17, 0)
	var foot := origin + Vector3(-0.034, -thick * 0.19, 0)
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	for i in n:
		var a := TAU * (i + _rng.randf_range(-0.21, 0.21)) / n
		var xz := Vector3(cos(a), 0, narrow * sin(a)) * _rng.randf_range(0.11, 0.205)
		var curve := -2.0 * xz.x * xz.x if kind == &"cranium" else 0.0
		upper.append(origin + xz + Vector3.UP * (curve + thick * _rng.randf_range(0.045, 0.15)))
		lower.append(origin + xz * _rng.randf_range(0.54, 1.04) + Vector3.UP * (curve - thick * _rng.randf_range(0.04, 0.145)))
	for i in n:
		var j := (i + 1) % n
		var side := (upper[i] + upper[j]) * 0.5 - origin
		side.y = 0
		b.triangle(top, upper[i], upper[j], Vector3.UP, Color.WHITE)
		b.triangle(foot, lower[i], lower[j], Vector3.DOWN, Color.WHITE)
		b.triangle(upper[i], lower[i], lower[j], side, Color.WHITE)
		b.triangle(upper[i], lower[j], upper[j], side, Color.WHITE)
	var salt := _rng.randf()
	for i in b.positions.size():
		var p := b.positions[i] - origin
		var axis := b.normals[i]
		b.coords[i] = Vector2(p.x, p.z) * 2.4
		match kind:
			&"cranium":
				b.coords[i] = Vector2(-1, 0)
				b.tints[i] = Color(0.94, 0.67, 0.013, 0.055)
			&"NativeGold", &"Specularite":
				b.tints[i] = Color(salt, 0.82, 0.63)
				if kind == &"Specularite":
					b.optical.append_array(PackedFloat32Array([1, 0, 0, 0 if absf(axis.y) > 0.6 else 1]))
					b.rotations.append_array(PackedFloat32Array([p.length() * 4.8, 0.15, thick * 0.1, 0]))
			_:
				b.tints[i] = Color(absf(axis.x), absf(axis.y), absf(axis.z), 0.72)
	return _mesh(b, mat)


func _mesh(b: Batch, mat: Material) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = b.positions
	data[Mesh.ARRAY_NORMAL] = b.normals
	data[Mesh.ARRAY_COLOR] = b.tints
	data[Mesh.ARRAY_TEX_UV] = b.coords
	if not b.optical.is_empty():
		data[Mesh.ARRAY_CUSTOM0] = b.optical
		data[Mesh.ARRAY_CUSTOM1] = b.rotations
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, 0 if b.optical.is_empty() else OPTICS)
	m.surface_set_material(0, mat)
	return m
