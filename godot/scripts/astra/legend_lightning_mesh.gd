# Worker-only builder. The live stone, controls and all scene mutations
# stay with the effect. Each strike reuses the same seven branched strips.
extends RefCounted

const BOLT_COUNT := 7
var plasma := ShaderMaterial.new()
var flash := ShaderMaterial.new()
var core: ArrayMesh
var ridges: Array[PackedVector2Array] = []
var strips: Array[ArrayMesh] = []
var _rng := RandomNumberGenerator.new()


func build(heart: Vector3, source: Vector3, bounds: AABB, tips: Array[Vector3]) -> void:
	var reach := bounds.size[bounds.size.max_axis_index()]
	plasma.shader = load("res://shaders/astra/legend_storm.gdshader")
	plasma.render_priority = 80
	plasma.set_shader_parameter("extent", reach)
	flash.shader = load("res://shaders/astra/legend_arc.gdshader")
	_rng.seed = 92271
	_filaments(heart, source, bounds, tips, reach)
	for i in BOLT_COUNT:
		_strip(i)


func _filaments(heart: Vector3, source: Vector3, bounds: AABB, tips: Array[Vector3], reach: float) -> void:
	var ends: Array[Vector3] = [source]
	for p in tips:
		if p.distance_to(source) < 0.17 * reach or p.distance_to(heart) < 0.1 * reach:
			continue
		var unique := true
		for other in ends:
			if p.distance_to(other) < 0.125 * reach:
				unique = false
		if unique:
			ends.append(p)
		if ends.size() == 5:
			break
	if ends.size() < 3:
		ends.append(heart.lerp(source, 0.65) + bounds.size * Vector3(-0.095, 0.015, 0.04))
		ends.append(heart.lerp(source, 0.59) + bounds.size * Vector3(0.086, 0.06, 0.05))
	var positions := PackedVector3Array()
	var axes := PackedVector3Array()
	var st := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in ends.size() + 2:
		var main := i < ends.size()
		var p := heart if main else heart.lerp(source, 0.29 if i == ends.size() else 0.61)
		var q := ends[i] if main else source.lerp(heart, 0.24) + Vector3(0.075 if i == ends.size() else -0.084, -0.05, 0.035) * reach
		var n := 28 if i == 0 else 15
		var axis := (q - p).normalized()
		for j in n + 1:
			var u := float(j) / n
			var offset := Vector3(sin(14.5 * u + i) * 0.041 + _rng.randf_range(-0.049, 0.049), _rng.randf_range(-0.021, 0.021), cos(11.0 * u) * 0.051)
			var pos := p.lerp(q, u) + offset * p.distance_to(q) * sin(u * PI)
			if j:
				_quad(indices, positions.size() - 2)
			for side in [-1, 1]:
				positions.append(pos)
				axes.append(axis)
				st.append(Vector2(side, u))
				ids.append(Vector2(1.0 if i == 0 else 0.57, i))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = axes
	arrays[Mesh.ARRAY_TEX_UV] = st
	arrays[Mesh.ARRAY_TEX_UV2] = ids
	arrays[Mesh.ARRAY_INDEX] = indices
	core = ArrayMesh.new()
	core.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	core.surface_set_material(0, plasma)


static func _quad(indices: PackedInt32Array, first: int) -> void:
	indices.append(first)
	indices.append(first + 1)
	indices.append(first + 2)
	indices.append(first + 2)
	indices.append(first + 1)
	indices.append(first + 3)


# Prebuild a handful of reusable branching paths. Only their two endpoints
# and the seed for the fine electrical tremor change during a strike.
func _strip(id: int) -> void:
	var vertices := PackedVector2Array()
	var st := PackedVector2Array()
	var ridge := PackedVector2Array()
	var indices := PackedInt32Array()
	var bend: float = [0.19, -0.07, 0.059, -0.17, 0.023, -0.035, 0.0][id]
	var n := 44 if id < 4 else 29
	var y := 0.0
	for j in n + 1:
		var x := (j + _rng.randf_range(-0.41, 0.41)) / n if j and j != n else float(j) / n
		var arc := sin(x * PI)
		var seg := _rng.randf_range(-0.016, 0.016)
		y = 0.77 * y + seg * (1.84 if j % 3 == 0 else 0.81)
		var p := Vector2(x, (y + bend + 0.047 * sin(10.0 * x + 3 * id) + seg) * pow(maxf(0.0, arc), 0.56))
		if j:
			_quad(indices, vertices.size() - 2)
		ridge.append(p)
		for side in [-1, 1]:
			vertices.append(p)
			st.append(Vector2(x, side))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = st
	data[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	m.custom_aabb = AABB(Vector3(-0.1, -0.7, -0.1), Vector3(1.2, 1.4, 0.2))
	ridges.append(ridge)
	strips.append(m)
