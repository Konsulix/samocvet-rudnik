## One motion history per specimen. The view already limits the integration step.
extends RefCounted

const FRONDS := preload("res://shaders/astra/life_fronds.gdshader")

var _previous: Vector3
var _fast := Vector2.ZERO
var _slow := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []
var _pilots: Array[Node3D] = []   # the butterflies (22.12: up to three)
var _moving := false

func _init(rotation: Vector3) -> void:
	_previous = rotation

# The scans are cached across views. Keep one shallow copy per material,
# sharing the textures and the shader. Swimming fish already own private
# weed materials and write push0..2 to those exact objects.
static func for_card(p: Node3D):
	var copies := {}
	var pilots: Array[Node3D] = []
	var fish := false
	for key in p.get_meta("grown", {}):
		if String(key).begins_with("sea:fish_"): fish = true
	for node: Node3D in p.find_children("*", "Node3D", true, false):
		if not node is GeometryInstance3D:
			if node.has_method(&"sway_perch"): pilots.append(node)
			continue
		var mat := node.material_override as ShaderMaterial
		if not mat or not mat.shader: continue
		if not copies.has(mat):
			match mat.shader.resource_path:
				"res://shaders/fungi_model.gdshader":
					if not mat.get_shader_parameter(&"sway"): continue
					copies[mat] = mat if fish and node is MeshInstance3D else mat.duplicate()
				"res://shaders/sea_life.gdshader":
					if mat.get_shader_parameter(&"mode"): continue
					copies[mat] = mat.duplicate()
				_:
					# The generated cutout can be an anonymous shader. Identify
					# the plant pack so the moss keeps its original material.
					var batch := node as MultiMeshInstance3D
					if not batch or not batch.has_meta("mmbuf") or not batch.multimesh.instance_count: continue
					var pack := batch.multimesh.mesh.resource_path.get_file()
					if not (pack.begins_with("fern_") or pack.begins_with("grass_")): continue
					copies[mat] = mat.duplicate()
					copies[mat].shader = FRONDS
		node.material_override = copies[mat]
	if copies.is_empty(): return null
	var motion := new(p.rotation)
	motion._pilots = pilots
	for pilot in pilots: pilot.bind_perches(copies)
	motion._materials.assign(copies.values())
	return motion

func step(dt: float, p: Node3D, dragging: bool, spin_v: float) -> void:
	var bend := response(dt, p.rotation, dragging, spin_v)
	if bend == Vector2.ZERO and not _moving: return
	_moving = bend != Vector2.ZERO
	# Yaw around world up, tilt around the card's turned X axis. The
	# studio centres the pivot on XZ and only bobs vertically.
	var axis := Vector3.UP * bend.x + p.basis.x * bend.y
	var turn := Vector4(axis.x, axis.y, axis.z, p.position.y) if _moving else Vector4.ZERO
	for mat in _materials:
		mat.set_shader_parameter(&"hand_turn", turn)
	for pilot in _pilots: pilot.sway_perch(turn)

# During a drag spin_v is the potential throw, even when the finger has
# stopped. Measure the actual drag instead. After release ignore the card's
# automatic return to its front, the 0.45 rad/s drift and the slight nod.
func response(dt: float, rotation: Vector3, dragging: bool, spin_v: float) -> Vector2:
	if dt <= 0.0: return Vector2.ZERO
	# A forward throw approaches 0.45 asymptotically. Leave a dead band
	# so it stops writing uniforms even on high-refresh screens.
	var yaw := signf(spin_v) * maxf(absf(spin_v) - 0.50, 0.0)
	if dragging: yaw = angle_difference(_previous.y, rotation.y) / dt
	var pitch := (rotation.x - _previous.x) / dt
	_previous = rotation
	pitch = signf(pitch) * maxf(absf(pitch) - 0.09, 0.0)
	var speed := Vector2(yaw, pitch)
	if speed == Vector2.ZERO and _slow == Vector2.ZERO and _fast == Vector2.ZERO:
		return Vector2.ZERO
	# Saturate sharp flicks. The slower component unloads the stem during
	# a long turn, then carries it just past upright as the hand stops.
	var target := speed / sqrt(16.0 + speed.length_squared())
	_fast = _fast.lerp(target, 1.0 - exp(-19.0 * dt))
	_slow = _slow.lerp(target, 1.0 - exp(-6.0 * dt))
	if speed == Vector2.ZERO and maxf(_fast.length_squared(), _slow.length_squared()) < 0.000004:
		_fast = Vector2.ZERO
		_slow = Vector2.ZERO
	return (_fast - 0.65 * _slow).limit_length(0.6)
