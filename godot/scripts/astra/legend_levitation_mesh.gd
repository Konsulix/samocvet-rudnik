# Worker input is immutable mesh resources and transforms, never live nodes.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const COUNT := 16
const OPTICS := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
var pieces: Array[ArrayMesh] = []
var contour := PackedVector3Array()
var powder := ArrayMesh.new()
var _rng := RandomNumberGenerator.new()


func build(parts: Array, seed_value: int, dye: Color) -> void:
	_rng.seed = seed_value ^ 34129
	_build_powder()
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
			mineral.arrays = arrays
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
	var points: Array[ArrayMesh] = []
	if mineral.get("name") in [&"VioletQuartz", &"Points"]:
		points = _prisms(mineral.arrays, mineral.mat)
	if mineral.is_empty(): mineral = host
	var fallback := ShaderMaterial.new()
	fallback.shader = preload("res://shaders/astra_levitation_surface.gdshader")
	fallback.set_shader_parameter("tint", dye)
	var index := 0
	for i in COUNT:
		var bed := not host.is_empty() and (i % 3 == 1 or i == 12 or i == 15)
		if not bed and not points.is_empty():
			pieces.append(points[index % points.size()])
			index += 1
			continue
		var src := host if bed else mineral
		var kind: StringName = src.get("name", &"")
		var mat := fallback as Material
		if not src.is_empty() and (src.base or kind in [&"NativeGold", &"Specularite", &"cranium"]):
			mat = src.mat
		var centre := Vector3.ZERO
		if not src.is_empty(): centre = (src.mesh as Mesh).get_aabb().get_center()
		pieces.append(_fracture(kind, centre, mat))


# Static quads. UV carries each mote's phase and height into the vertex shader.
func _build_powder() -> void:
	var vertices := PackedVector2Array()
	var phase := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in 78:
		var j := vertices.size()
		for p in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			vertices.append(p)
			phase.append(Vector2(i, fposmod(i * 0.618, 1.0)))
		indices.append_array(PackedInt32Array([j, j+1, j+2, j, j+2, j+3]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = phase
	data[Mesh.ARRAY_INDEX] = indices
	powder.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)


# Batch.local_vertex stores the prism's inverse rotation in CUSTOM1.
# Keep complete runs, including their bevels, inclusions and optical coordinates.
func _prisms(a: Array, mat: Material) -> Array[ArrayMesh]:
	var result: Array[ArrayMesh] = []
	if not a[Mesh.ARRAY_CUSTOM1] is PackedFloat32Array or a[Mesh.ARRAY_INDEX] != null: return result
	var q: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var start := 0
	var count := q.size() >> 2
	for stop in range(3, count + 1, 3):
		if stop < count and q[stop*4] == q[start*4] and q[stop*4+1] == q[start*4+1] and q[stop*4+2] == q[start*4+2]: continue
		if stop - start >= 36:
			var piece := []
			piece.resize(Mesh.ARRAY_MAX)
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if a[k] != null: piece[k] = a[k].slice(start, stop)
			for k in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
				piece[k] = a[k].slice(start * 4, stop * 4)
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece, [], {}, OPTICS)
			m.surface_set_material(0, mat)
			result.append(m)
			if result.size() == 8: break
		start = stop
	return result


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
