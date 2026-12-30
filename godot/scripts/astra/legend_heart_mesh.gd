# Built once, off the scene tree. A few tapering vessels embedded in the slate,
# with a soft shoulder on each strip. No texture readback or per-frame tessellation.
extends RefCounted

var veins := ArrayMesh.new()
var bezel := ShaderMaterial.new()
var lining := ShaderMaterial.new()
var skin := ShaderMaterial.new()
var air := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
var _points := PackedVector2Array()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()


func build(colour: Color, number: int) -> void:
	_rng.seed = number ^ 73579
	skin.shader = preload("res://shaders/astra_heart_surface.gdshader")
	skin.render_priority = 80
	skin.set_shader_parameter("fields", preload("res://assets/astra/skull_fields.png"))
	skin.set_shader_parameter("salt", _rng.randf())
	air.shader = preload("res://shaders/astra_heart_air.gdshader")
	air.render_priority = -119
	for mat in [air, skin]:
		mat.set_shader_parameter("tint", Vector3(colour.r, colour.g, colour.b))
	var ink := colour.linear_to_srgb()
	for mat in [bezel, lining]:
		mat.shader = preload("res://shaders/astra_heart_card.gdshader")
		mat.set_shader_parameter("tint", Vector3(ink.r, ink.g, ink.b))
	lining.set_shader_parameter("slate", true)
	# Roots along the sill, weaving round the three columns of figures.
	for x in [24, 108, 139, 202, 239, 316]:
		var side := 1.0 if x < 170 else -1.0
		var deep: bool = x in [24, 108, 239, 316]
		_branch(Vector2(x + _rng.randf_range(-6, 6), -3), side * _rng.randf_range(-0.3, 0.3),
				_rng.randf_range(145, 190) if deep else 93.0, 1.0 if deep else 0.77, 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _indices
	veins.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_points.clear()
	_uv.clear()
	_indices.clear()


func _branch(at: Vector2, bearing: float, span: float, thickness: float, depth: int) -> void:
	var count := ceili(span / 2.4)
	var angle := bearing
	var fork := _rng.randi_range(5, 10)
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var forks: Array[Vector3] = []
	for i in count + 1:
		var t := float(i) / count
		var size := thickness * (1.0 - 0.74 * t)
		angle = lerpf(angle, bearing, 0.12) + _rng.randf_range(-0.30, 0.30)
		var right := Vector2.from_angle(angle)
		var half := right * (1.2 + 5.4 * size)
		var idx := _points.size()
		for sign_x in [-1.0, 1.0]:
			_points.append(at + half * sign_x)
			_uv.append(Vector2(sign_x, size * (1.0 - smoothstep(0.75, 1.0, t))))
		if i > 0:
			_indices.append_array(PackedInt32Array([idx-2, idx-1, idx, idx, idx-1, idx+1]))
		if depth > 0 and i == fork and t < 0.78:
			forks.append(Vector3(at.x, at.y, angle + side * _rng.randf_range(0.42, 1.05)))
			side *= -1.0
			fork += _rng.randi_range(8, 15)
		at += right.orthogonal() * (-span / count)
	for f in forks:
		_branch(Vector2(f.x, f.y), f.z, span * _rng.randf_range(0.26, 0.49), thickness * 0.62, depth - 1)
