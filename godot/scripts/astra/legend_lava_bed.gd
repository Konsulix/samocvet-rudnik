# A second material on the specimen's existing vertex buffers. The apertures
# live in specimen space too. No triangle or image readback on opening.
extends RefCounted

const TRIANGLES := 62000
var shader := ShaderMaterial.new()
var bed: AABB
var _parts: Array[MeshInstance3D] = []
var _teeth: AABB
var jaw := false
var _cost := 0
var _impact := -2.0


func select(stone: Node3D, bounds: AABB, reach: float) -> void:
	var local := stone.global_transform.affine_inverse()
	shader.render_priority = 79
	shader.set_shader_parameter("centre", bounds.get_center())
	shader.set_shader_parameter("span", bounds.size.max(Vector3.ONE * 0.001))
	shader.set_shader_parameter("from_world", local)
	var best := -INF
	bed = bounds
	for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or part.has_meta("gene"):
			continue
		var b := (local * part.global_transform) * part.get_aabb()
		if part.name == &"teeth_low":
			_teeth = b
		if b.size.length() < 0.16 * reach:
			continue
		_parts.append(part)
		var score := (2.0 * reach if part.has_meta("base") else 0.0) - b.position.y + 0.09 * b.size.length()
		if score > best:
			best = score
			bed = b
			jaw = part.name == &"mandible"
	_parts.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		if a.has_meta("base") != b.has_meta("base"):
			return a.has_meta("base")
		return a.get_aabb().get_volume() > b.get_aabb().get_volume())


func bind_parts(root: Node3D, first: int, last: int) -> void:
	var local := root.global_transform.affine_inverse()
	for i in range(first, mini(last, _parts.size())):
		var part := _parts[i]
		var geometry := part.mesh as ArrayMesh
		var count := 0
		for j in geometry.get_surface_count():
			count += ceili(maxi(geometry.surface_get_array_len(j), geometry.surface_get_array_index_len(j)) / 3.0)
		if _cost + count > TRIANGLES:
			continue
		_cost += count
		var skin := MeshInstance3D.new()
		skin.mesh = geometry
		skin.material_override = shader
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skin.transform = local * part.global_transform
		root.add_child(skin)
		skin.set_instance_shader_parameter("host", 1.0 if part.has_meta("base") else 0.0)
		skin.set_instance_shader_parameter("bone", 1.0 if jaw else 0.0)


# The chin is in front of the centre of a hollow jaw. Use the dental arch as
# its landmark. With a bed, find the support point of its ellipsoid in the
# direction of gravity and come a little way back inside the cracked surface.
func outlet(side: float, camera_axes: Basis) -> Vector3:
	var r := bed.size.max(Vector3.ONE * 0.001) * 0.5
	if jaw and _teeth.has_surface():
		var chin := _teeth.get_center().lerp(bed.get_center(), -0.29)
		chin.y = bed.position.y + r.y * 0.31
		var across := Vector3(chin.z - bed.get_center().z, 0, bed.get_center().x - chin.x)
		return chin + across * (side * r.x * 0.52 / maxf(0.001, across.length()))
	var down := -r * camera_axes.y
	down /= maxf(down.length(), 0.00001)
	var across := r * camera_axes.x
	across -= down * down.dot(across)
	across /= maxf(across.length(), 0.00001)
	var forward := camera_axes.z / maxf(camera_axes.z.length(), 0.00001)
	var spot := down * sqrt(maxf(0.0, 1.0 - side * side)) * 0.73 + across * side
	return bed.get_center() + r * (spot + forward * 0.24)


func echo(at: Vector3, time: float, size: float) -> void:
	_impact = time
	shader.set_shader_parameter("strike", Vector4(at.x,at.y,at.z,minf(1.0,size/12.0)))


func fire(local: Transform3D, vent: Vector3, t: float, heat: float, feed: float, charge: float, beat: float, rupture: float) -> void:
	shader.set_shader_parameter("from_world", local)
	shader.set_shader_parameter("vent", vent)
	shader.set_shader_parameter("phase", t)
	shader.set_shader_parameter("since_hit", t-_impact)
	shader.set_shader_parameter("heat", heat)
	shader.set_shader_parameter("charge", charge)
	shader.set_shader_parameter("beat", beat)
	shader.set_shader_parameter("feed", feed)
	shader.set_shader_parameter("rupture", rupture)
