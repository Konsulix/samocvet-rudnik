# Follow CardLevitate's optical path. The picture never moves on the pixel grid.
# Its projection, the inverse used by input, and the flying pieces share a centre.
extends TextureRect

const PAD := Vector2(34, 34)
const GROW := Vector2(0.06, 0.10)
const PERSPECTIVE := 0.7

var paper := SubViewport.new()
var _face := ShaderMaterial.new()
var _shade := ColorRect.new()
var _case: Control
var _holder: Control
var _view: SpecView
var _original: Array[Control] = []
var _indices: Array[int] = []
var _full := Vector2.ZERO
var _density := 0.0
var _zero := Vector3.ZERO
var _spring := Vector2.ZERO
var _velocity := Vector2.ZERO
var _tilt := Vector2.ZERO
var _offset := Vector2.ZERO


func mount(frame: Control, specimen: SpecView) -> void:
	_case = frame
	_holder = frame.get_parent()
	_view = specimen
	for child in _holder.get_children():
		if child is Control and (child == frame or child.has_meta("halo")):
			_original.append(child)
			_indices.append(child.get_index())
	paper.transparent_bg = true
	paper.disable_3d = true
	# Render on the reparent frame, before the first sampling of the new texture.
	paper.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	# A button can synchronously close Ov during push_input. End dispatch
	# before the viewport leaves the tree, including on a pile swipe.
	paper.tree_exiting.connect(paper.set_input_as_handled)
	paper.size_2d_override_stretch = true
	expand_mode = EXPAND_IGNORE_SIZE
	texture = paper.get_texture()
	_face.shader = preload("res://shaders/card_tilt.gdshader")
	_face.set_shader_parameter("grow", GROW)
	_face.set_shader_parameter("persp", PERSPECTIVE)
	material = _face
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.material = ShaderMaterial.new()
	_shade.material.shader = preload("res://shaders/astra_levitation_card.gdshader")
	_holder.add_child(_shade)
	_holder.move_child(_shade, 0)
	add_child(paper)
	_holder.add_child(self)
	_holder.move_child(self, frame.get_index())
	_fit()
	for c in _original:
		c.reparent(paper, false)
		c.position = PAD
	# Ov removes the whole holder synchronously on close, including during push_input.
	_holder.tree_exited.connect(restore, CONNECT_ONE_SHOT)


func restore() -> void:
	for i in _original.size():
		var c := _original[i]
		if is_instance_valid(c) and c.get_parent() == paper:
			c.reparent(_holder, false)
			_holder.move_child(c, _indices[i])
			c.position = Vector2.ZERO
	_original.clear()
	_shade.queue_free()
	queue_free()


func _fit() -> void:
	var full := _case.size + PAD * 2.0
	var density := maxf(1.0, _holder.get_viewport().get_final_transform().get_scale().x)
	if full == _full and density == _density: return
	_density = density
	_full = full
	paper.size = Vector2i((full * density * (2.0 if density < 1.8 else 1.25)).round())
	paper.size_2d_override = Vector2i(full.round())
	_view._fit.call_deferred()
	position = -PAD - full * GROW
	size = full * (Vector2.ONE + 2.0 * GROW)
	_face.set_shader_parameter("pad", PAD / full)
	_shade.position = position
	_shade.size = size
	_shade.material.set_shader_parameter("rect", size)
	_shade.material.set_shader_parameter("half_size", _case.size * 0.5)


func float_case(dt: float, t: float, height: float, kick: Vector2) -> void:
	_fit()
	# A pile slide may still be tweening the old children of the holder.
	for c in _original:
		if c.position != PAD: c.position = PAD
	var aim := Vector2(0.105 * sin(t * 0.94 + 0.35) + 0.023 * sin(t * 1.73),
			0.078 * sin(t * 0.79 + 1.6))
	var g := Input.get_gravity()
	if g.length_squared() > 0.25:
		var n := g.normalized()
		_zero = n if _zero == Vector3.ZERO else _zero.lerp(n, 1.0 - exp(-0.35 * dt))
		var d := n - _zero
		aim = aim * 0.15 + Vector2(-d.x, d.z) * 0.65
	aim = aim.clamp(Vector2(-0.16, -0.115), Vector2(0.16, 0.115))
	_velocity += ((aim - _spring) * 37.0 - _velocity * 6.7) * dt
	_spring += _velocity * dt
	_tilt = (_spring + kick).clamp(Vector2(-0.17, -0.12), Vector2(0.17, 0.12))
	_offset = Vector2(-23.0 * _tilt.x, -height)
	_face.set_shader_parameter("shift", _offset / size)
	_face.set_shader_parameter("tilt", _tilt)
	_shade.visible = _case.scale.is_equal_approx(Vector2.ONE)
	_shade.material.set_shader_parameter("height", height)


func project_point(local: Vector2) -> Vector2:
	var p := local - _case.size * 0.5
	var k := PERSPECTIVE / _full.x
	var z := p.x * sin(_tilt.x) + p.y * sin(_tilt.y)
	return _case.size * 0.5 + _offset + p * Vector2(cos(_tilt.x), cos(_tilt.y)) / (1.0 + k * z)


func _flat(pt: Vector2) -> Vector2:
	var p := (pt - size * 0.5 - _offset) / Vector2(cos(_tilt.x), cos(_tilt.y))
	var z := p.x * sin(_tilt.x) + p.y * sin(_tilt.y)
	return _full * 0.5 + p / maxf(0.1, 1.0 - PERSPECTIVE * z / _full.x)


func _has_point(pt: Vector2) -> bool:
	return Rect2(PAD, _case.size).has_point(_flat(pt))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouse or event is InputEventScreenTouch or
			event is InputEventScreenDrag or event is InputEventGesture): return
	var e := event.duplicate() as InputEvent
	var p: Vector2 = event.position
	e.position = _flat(p)
	if e is InputEventMouse: e.global_position = e.position
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		e.relative = e.position - _flat(p - event.relative)
	accept_event()
	paper.push_input(e, true)
