# CPU work runs once on LegendStage's worker. A trunk and all its forks
# share one mesh and a single draw, including when a tap reuses a strike.
extends RefCounted

var plasma := ShaderMaterial.new()
var flash := ShaderMaterial.new()
var bounce := ShaderMaterial.new()
var core: ArrayMesh
var channels: Array[ArrayMesh] = []
var arcs: Array[ArrayMesh] = []
var _rng := RandomNumberGenerator.new()


func build(heart: Vector3, source: Vector3, bounds: AABB, tips: Array[Vector3], stone_seed: int) -> void:
	var reach := bounds.size[bounds.size.max_axis_index()]
	plasma.shader = preload("res://shaders/astra_legend_storm.gdshader")
	plasma.render_priority = 80
	plasma.set_shader_parameter("extent", reach)
	plasma.set_shader_parameter("strands", SpecBolt.STRANDS)
	flash.shader = preload("res://shaders/astra_legend_arc.gdshader")
	flash.set_shader_parameter("strands", SpecBolt.STRANDS)
	bounce.shader = preload("res://shaders/astra_legend_glint.gdshader")
	bounce.render_priority = 79
	_rng.seed = stone_seed ^ 92271
	_filaments(heart, source, bounds, tips, reach)
	_rng.seed = stone_seed ^ 31717
	for i in 6:
		channels.append(_tree(true))
	for i in 4:
		arcs.append(_tree(false))


# Displace successive midpoints in the segment's own normal. Large turns
# survive subdivision, unlike independent jitter at regular intervals.
func _path(a: Vector2, b: Vector2, depth: int, rough: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 1 << depth
	pts.resize(n + 1)
	pts[0] = a
	pts[n] = b
	# All cross-sections of a branch must stay parallel: a wide glow
	# around a sharp bend otherwise folds back over itself in bright wedges.
	var along := (b - a).normalized()
	var normal := along.orthogonal()
	var step := n
	while step > 1:
		for j in range(0, n, step):
			var segment := pts[j + step] - pts[j]
			pts[j + (step >> 1)] = pts[j] + segment * _rng.randf_range(0.39, 0.61) + normal * segment.dot(along) * _rng.randf_range(-rough, rough)
		step >>= 1
		rough *= 0.97
	return pts


func _filaments(heart: Vector3, source: Vector3, bounds: AABB, tips: Array[Vector3], reach: float) -> void:
	var ends: Array[Vector3] = [source]
	for p in tips:
		if p.y < heart.y + bounds.size.y * 0.15 or p.distance_to(source) < 0.17 * reach:
			continue
		var unique := true
		for other in ends:
			if p.distance_to(other) < 0.125 * reach:
				unique = false
		if unique:
			ends.append(heart.lerp(p, 0.85))
		if ends.size() == 5:
			break
	if ends.size() < 3:
		ends.append(heart.lerp(source, 0.65) + bounds.size * Vector3(-0.061, 0.015, 0.03))
		ends.append(heart.lerp(source, 0.59) + bounds.size * Vector3(0.058, 0.06, 0.03))
	var positions := PackedVector3Array()
	var axes := PackedVector3Array()
	var st := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in ends.size() + 2:
		var main := i < ends.size()
		var p := heart if main else heart.lerp(source, 0.29 if i == ends.size() else 0.61)
		var q := ends[i] if main else source.lerp(heart, 0.24) + Vector3(0.053 if i == ends.size() else -0.057, -0.05, 0.035) * reach
		if p.is_equal_approx(q):
			continue
		var axis := (q - p).normalized()
		var lateral := axis.cross(Vector3.BACK)
		if lateral.length_squared() < 0.01:
			lateral = axis.cross(Vector3.UP)
		lateral = lateral.normalized().rotated(axis, _rng.randf_range(-1.1, 1.1))
		var path := _path(Vector2.ZERO, Vector2.RIGHT, 5 if i == 0 else 4, 0.15)
		for j in path.size():
			var u := float(j) / (path.size() - 1)
			var pos := p.lerp(q, path[j].x) + lateral * path[j].y * p.distance_to(q)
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


class Branches:
	var verts := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


func _tree(forked: bool) -> ArrayMesh:
	var data := Branches.new()
	var path := _path(Vector2.ZERO, Vector2.RIGHT, 6 if forked else 4, 0.25 if forked else 0.14)
	_ribbon(data, path, 0.0, 1.0, 1.0)
	if forked:
		var count := _rng.randi_range(5, 8)
		var side := 1.0
		for i in count:
			var j := int((0.08 + 0.78 * (i + _rng.randf()) / count) * (path.size() - 1))
			var at := float(j) / (path.size() - 1)
			if _rng.randf() < 0.72:
				side = -side
			var direction := Vector2.from_angle(side * _rng.randf_range(0.42, 1.26))
			var length := _rng.randf_range(0.17, 0.53) * (1.0 - 0.56 * at)
			var twig := _path(path[j], path[j] + direction * length, 4, 0.27)
			_ribbon(data, twig, at, length, _rng.randf_range(0.52, 0.78))
			for k in _rng.randi_range(1, 3):
				var root := _rng.randi_range(3, 12)
				var end := twig[root] + direction.rotated(_rng.randf_range(-1.25, 1.25)) * length * _rng.randf_range(0.19, 0.48)
				var delay := at + minf(length, 1.0 - at) * root / (twig.size() - 1)
				_ribbon(data, _path(twig[root], end, 3, 0.24), delay, end.distance_to(twig[root]), 0.44)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.verts
	arrays[Mesh.ARRAY_TEX_UV] = data.uv
	arrays[Mesh.ARRAY_COLOR] = data.colors
	arrays[Mesh.ARRAY_INDEX] = data.indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.custom_aabb = result.get_aabb().grow(0.3)
	return result


# UV.x is time of arrival along the leader, including the parent's delay.
# UV.y carries the side and normal angle for camera-size-independent width.
func _ribbon(data: Branches, path: PackedVector2Array, start: float, length: float, weight: float) -> void:
	var lane := _rng.randi_range(1, 15) / 16.0
	var last := path.size() - 1
	var normal := 2.0 + (path[last] - path[0]).orthogonal().angle() / TAU
	for j in path.size():
		var u := float(j) / last
		var taper := 1.0 if start == 0.0 else 1.0 - smoothstep(0.25, 1.0, u)
		var width := weight * lerpf(0.25, 1.0, taper) * _rng.randf_range(0.85, 1.0)
		if j:
			_quad(data.indices, data.verts.size() - 2)
		for side in [-1, 1]:
			data.verts.append(path[j])
			data.uv.append(Vector2(start + u * minf(length, 1.0 - start), side * normal))
			data.colors.append(Color(width, 1.0, lane, weight * taper))
