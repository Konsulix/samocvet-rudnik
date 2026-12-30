# CPU work runs once on LegendStage's worker. A trunk and all its forks
# share one mesh and a single draw, including when a tap reuses a strike.
extends RefCounted

var plasma := ShaderMaterial.new()
var flash := ShaderMaterial.new()
var bounce := ShaderMaterial.new()
var core: ArrayMesh
var channels: Array[ArrayMesh] = []
var arcs: Array[ArrayMesh] = []
var bows: Array[ArrayMesh] = []
var roots := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var surfaces: Array[Dictionary] = []
var _contacts := PackedVector3Array()
const DIRECTIONS := 12
var _facing := -1


func add_surface(mesh: ArrayMesh, xf: Transform3D, label: StringName, host: bool) -> void:
	var relief := -1.0 if host else 0.0
	match label:
		&"cranium", &"mandible", &"teeth_up", &"teeth_low": relief = 1.0
		&"Specularite": relief = 2.0
		&"NativeGold": relief = 3.0
	surfaces.append({mesh = mesh, xf = xf, relief = relief})


func build(heart: Vector3, source: Vector3, bounds: AABB, shape: ArrayMesh, xf: Transform3D, stone_seed: int) -> void:
	var reach := bounds.size[bounds.size.max_axis_index()]
	plasma.render_priority = 80
	flash.shader = preload("res://shaders/astra_legend_arc.gdshader")
	flash.set_shader_parameter("strands", SpecBolt.STRANDS)
	bounce.shader = preload("res://shaders/astra_legend_glint.gdshader")
	bounce.render_priority = 79
	if surfaces.is_empty():
		plasma.shader = preload("res://shaders/astra_legend_storm.gdshader")
		plasma.set_shader_parameter("extent", reach)
		plasma.set_shader_parameter("strands", SpecBolt.STRANDS)
		_rng.seed = stone_seed ^ 92271
		_filaments(_spine(heart, source, bounds, shape, xf, reach), reach)
	else:
		plasma.shader = preload("res://shaders/astra_lightning_surface.gdshader")
		plasma.set_shader_parameter("fields", preload("res://assets/astra/skull_fields.png"))
		plasma.set_shader_parameter("centre", bounds.get_center())
		plasma.set_shader_parameter("extent", reach)
		plasma.set_shader_parameter("salt", posmod(stone_seed * 73, 1009) / 1009.0)
		_electrodes(bounds)
	_rng.seed = stone_seed ^ 31717
	for i in 10:
		channels.append(_tree(true, i % 3 != 1))
	for i in 4:
		arcs.append(_tree(false))
	for i in 9:
		bows.append(_tree(false, false, _rng.randf_range(0.17, 0.41)))


# Support points in twelve directions at the foot, shoulder and crown.
# Sample the exterior once on the worker, even for large merged ores.
func _electrodes(box: AABB) -> void:
	var scores := PackedFloat32Array()
	_contacts.resize(DIRECTIONS * 3)
	scores.resize(_contacts.size())
	scores.fill(-INF)
	var axes := PackedVector3Array()
	for i in DIRECTIONS:
		axes.append(Vector3.BACK.rotated(Vector3.UP, TAU * i / DIRECTIONS))
	var centre := box.get_center()
	var span := maxf(box.get_longest_axis_size(), 0.0001)
	var fallback := centre
	for part in surfaces:
		var shape: ArrayMesh = part.mesh
		var xf: Transform3D = part.xf
		for s in shape.get_surface_count():
			var data := shape.surface_get_arrays(s)
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			for j in range(0, points.size(), maxi(1, ceili(points.size() / 1300.0))):
				var p := xf * points[j]
				var h := (p.y - box.position.y) / maxf(box.size.y, 0.0001)
				var level := clampi(roundi((h - 0.21) / 0.32), 0, 2)
				var bias := -absf(h - (0.21 + 0.36 * level)) * 0.87
				if part.relief < 0.0:
					bias -= 0.15
				elif part.relief == 1.0 and data[Mesh.ARRAY_TEX_UV][j].y > 0.5:
					bias += 0.12
				var delta := (p - centre) / span
				fallback = p
				for i in DIRECTIONS:
					var index := 3 * i + level
					var score := axes[i].dot(delta) + bias
					if score > scores[index]:
						scores[index] = score
						_contacts[index] = p
	for i in scores.size():
		if scores[i] == -INF:
			var middle := i - i % 3 + 1
			_contacts[i] = _contacts[middle] if scores[middle] > -INF else fallback
	roots.resize(9)
	face(Vector3.BACK)


func face(eye: Vector3) -> bool:
	var front := posmod(roundi(atan2(eye.x, eye.z) * DIRECTIONS / TAU), DIRECTIONS)
	if _facing == front:
		return false
	_facing = front
	for side in 3:
		var start := 3 * posmod(front + [0, -2, 2][side], DIRECTIONS)
		for i in 3:
			roots[side * 3 + i] = _contacts[start + i]
	return true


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


# Follow the highest crystal down through horizontal sections. For a merged
# druse, only include edges close to the previous section. The scepter's
# narrow stem can have a very different centre from the whole mesh.
const STEPS := 10

func _spine(foot: Vector3, top: Vector3, box: AABB, shape: ArrayMesh, xf: Transform3D, span: float) -> PackedVector3Array:
	var line := PackedVector3Array()
	var head := top
	head.y = lerpf(top.y, box.end.y, 0.79)
	for i in STEPS + 1:
		line.append(foot.lerp(head, float(i) / STEPS))
	if not shape:
		return line
	var faces := xf * shape.get_faces()
	if faces.is_empty():
		return line
	var peak := faces[0]
	for p in faces:
		if p.y > peak.y:
			peak = p
	var step := (peak.y - foot.y) / (STEPS + 0.55)
	if step <= 0.0:
		return line
	var rings: Array[PackedVector3Array] = []
	for i in STEPS + 1:
		rings.append(PackedVector3Array())
	for i in range(0, faces.size(), 3):
		var a := faces[i+2]
		for k in 3:
			var b := faces[i+k]
			var low := ceili((minf(a.y, b.y) - foot.y) / step)
			var high := ceili((maxf(a.y, b.y) - foot.y) / step)
			for j in range(maxi(0, low), mini(high, STEPS + 1)):
				rings[j].append(a.lerp(b, (foot.y + j * step - a.y) / (b.y - a.y)))
			a = b
	for j in range(STEPS, -1, -1):
		peak.y = foot.y + j * step
		var section := AABB(peak, Vector3.ZERO)
		var radius := span * (0.18 if j > 4 else 0.105)
		for p in rings[j]:
			if p.distance_squared_to(peak) < radius * radius:
				section = section.expand(p)
		peak = section.get_center()
		line[j] = peak
	return line


# Three paths inside the same crystal. They exchange current in the shader.
# Every fork starts at a real vertex and inherits its parent's wave position.
func _filaments(line: PackedVector3Array, span: float) -> void:
	var positions := PackedVector3Array()
	var axes := PackedVector3Array()
	var st := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	roots.append_array([line[0], line[7], line[-1]])
	for route in 3:
		var trunk := PackedVector3Array()
		var angle := _rng.randf_range(0.0, TAU)
		for j in STEPS:
			var path := _path(Vector2.ZERO, Vector2.RIGHT, 3, 0.27)
			var side := Vector3.RIGHT.rotated(Vector3.UP, angle + j * 1.94)
			for k in 8:
				var pos := line[j].lerp(line[j+1], path[k].x)
				var u := float(j) + path[k].x
				var sway := sin(u * PI / STEPS) * sin(u * 1.86 + angle)
				pos += Vector3.RIGHT.rotated(Vector3.UP, angle + u * 0.64) * sway * span * (0.018 if j < 5 else 0.037)
				trunk.append(pos + side * path[k].y * span * 0.078)
		trunk.append(line[-1])
		trunk[56] = line[7]
		for branch in 16:
			var points := trunk
			var start := 0.0
			if branch > 0:
				var root := _rng.randi_range(7, 68) if branch < 8 else _rng.randi_range(42, 73)
				start = float(root) / (trunk.size() - 1)
				var side := Vector3.RIGHT.rotated(Vector3.UP, angle + branch * 2.4)
				var length := span * _rng.randf_range(0.045, 0.096) * (0.62 if start < 0.5 else 1.0)
				var d := side * length + Vector3.UP * minf(line[-1].y - trunk[root].y, length * _rng.randf_range(-0.74, 1.37))
				points = PackedVector3Array()
				for uv in _path(Vector2.ZERO, Vector2.RIGHT, 4, 0.34):
					points.append(trunk[root] + d * uv.x + (side.cross(Vector3.UP) + Vector3.UP) * uv.y * length)
			var axis := (points[-1] - points[0]).normalized()
			if axis.is_zero_approx():
				continue
			for j in points.size():
				var u := float(j) / (points.size() - 1)
				if j:
					_quad(indices, positions.size() - 2)
				for side in [-1, 1]:
					positions.append(points[j])
					axes.append(axis)
					st.append(Vector2(side, u))
					ids.append(Vector2(start, route * 16 + branch))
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


func _tree(forked: bool, split := false, bow := 0.0) -> ArrayMesh:
	var data := Branches.new()
	var path := _path(Vector2.ZERO, Vector2.RIGHT, 6 if forked else 4, 0.23 if forked else 0.14)
	if bow > 0.0:
		for j in path.size():
			path[j].y = maxf(0.0, path[j].y + bow * sin(path[j].x * PI))
		for j in [5, 10]:
			var end := path[j] + Vector2(_rng.randf_range(-0.21, 0.21), _rng.randf_range(0.11, 0.37))
			_ribbon(data, _path(path[j], end, 3, 0.29), path[j].x, 0.25, 0.71)
	_ribbon(data, path, -1.0, 1.0, 1.0)
	if forked:
		# A second, thinner channel parts from the leader, runs beside it
		# and rejoins. Keep the major bends of the original path.
		if split:
			var start := _rng.randi_range(5, 23)
			var stop := _rng.randi_range(42, 59)
			var drift := _rng.randf_range(0.038, 0.094) * (-1.0 if _rng.randf() > 0.5 else 1.0)
			var parallel := PackedVector2Array()
			for i in range(start, stop + 1):
				var u := float(i - start) / (stop - start)
				parallel.append(path[i] + Vector2.UP * sin(PI * u) * (drift + _rng.randf_range(-0.013, 0.013)))
			_ribbon(data, parallel, -1.0, 1.0, 0.61, true)
		var count := _rng.randi_range(8, 11)
		var side := 1.0
		for i in count:
			var j := int((0.075 + 0.78 * (i + _rng.randf()) / count) * (path.size() - 1))
			var at := float(j) / (path.size() - 1)
			if _rng.randf() < 0.71:
				side = -side
			var direction := Vector2.from_angle(side * _rng.randf_range(0.39, 1.33))
			var length := _rng.randf_range(0.17, 0.54) * (1.0 - 0.46 * at)
			var twig := _path(path[j], path[j] + direction * length, 4, 0.28)
			var ignition := path[j].x
			_ribbon(data, twig, ignition, length, _rng.randf_range(0.59, 0.84))
			for k in _rng.randi_range(2, 4):
				var root := _rng.randi_range(2, 12)
				var end := twig[root] + direction.rotated(_rng.randf_range(-1.32, 1.32)) * length * _rng.randf_range(0.21, 0.55)
				var delay := ignition + length * root / (twig.size() - 1)
				_ribbon(data, _path(twig[root], end, 3, 0.24), delay, end.distance_to(twig[root]), 0.49)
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


# UV.x follows the filament texture. UV.y packs side, atlas lane and
# ribbon normal. The blue channel stores the independent ignition time.
# Negative start denotes a through-channel growing outwards.
func _ribbon(data: Branches, path: PackedVector2Array, start: float, length: float, weight: float, join := false) -> void:
	var fork := start >= 0.0
	var lane := _rng.randi_range(1, 15)
	var last := path.size() - 1
	var angle := (path[last] - path[0]).orthogonal().angle()
	var normal := float(lane + (16 if fork else 0)) + angle * 0.9 / TAU
	for j in path.size():
		var u := float(j) / last
		var along := u * length if fork else path[j].x
		var arrival := minf(1.0, start + along) if fork else along
		var taper := 1.0 - smoothstep(0.34, 1.0, u) if fork else 1.0
		if join:
			taper = 0.63 + 0.37 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.76, 1.0, u))
		var width := weight * lerpf(0.32, 1.0, taper) * _rng.randf_range(0.85, 1.0)
		if j:
			_quad(data.indices, data.verts.size() - 2)
		for side in [-1, 1]:
			data.verts.append(path[j])
			data.uv.append(Vector2(along, side * normal))
			data.colors.append(Color(width, 1.0, arrival, weight * taper))
