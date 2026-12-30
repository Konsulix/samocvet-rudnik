# The actual Reveal controls form the live face. Like kintsugi, keep the
# shadow on the same perspective plane and pass events in card points.
extends Control

const Back := preload("res://scripts/astra/legend_fluor_back.gd")
const GROW := Vector2(0.08,0.31)
const HP := 36.0
const EDGE := 44.0
const TOP := 90.0
signal crossed
signal haptic(ms: int)
signal landed(on_back: bool)
var back := Back.new()
var turning := false
var reversed := false
var _box: VBoxContainer
var _ink := SubViewport.new()
var _halo := SubViewport.new()
var _front: TextureRect
var _rear: TextureRect
var _shine: TextureRect
var _holder: Control
var _card: Control
var _index := 0
var _close: Button
var _shadow: Array[Control] = []
var _down := false
var _closing := -2
var _drag := false
var _pointer := -2
var _press := Vector2.ZERO
var _angle := 0.0
var _target := 0.0
var _speed := 0.0
var _velocity := 0.0


func _viewport(vp: SubViewport, points: Vector2, density: float) -> void:
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size_2d_override_stretch = true
	vp.size_2d_override = Vector2i(points.round())
	vp.size = Vector2i((points*density).round())
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.tree_exiting.connect(vp.set_input_as_handled)
	add_child(vp)


func _picture(vp: SubViewport, points: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = vp.get_texture()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = points*(Vector2.ONE+2.0*GROW)
	rect.position = (size-rect.size)*0.5
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/astra_fluor_tilt.gdshader")
	mat.set_shader_parameter("grow",GROW)
	mat.set_shader_parameter("persp",0.7*points.x/size.x)
	rect.material = mat
	add_child(rect)
	return rect


func mount(frame: Control, viewer: SpecView, box: VBoxContainer, data: Dictionary, tint: Color, paper: Texture2D) -> void:
	_box = box
	_card = frame
	_holder = frame.get_parent()
	_index = frame.get_index()
	size = frame.size
	_holder.add_child(self)
	_holder.move_child(self,_index)
	var density := clampf(get_viewport().get_final_transform().get_scale().x,2.0,3.0)
	var full := size+Vector2.ONE*HP*2.0
	_viewport(_halo,full,1.0)
	for h in _holder.get_children():
		if h is Control and h.has_meta("halo"):
			_shadow.append(h)
			var copy := h.duplicate() as Control
			copy.position = h.position+Vector2.ONE*HP
			_halo.add_child(copy)
			h.hide()
	_halo.render_target_update_mode = SubViewport.UPDATE_ONCE
	_shine = _picture(_halo,full)
	_viewport(_ink,size,density)
	_ink.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport(back,size,density)
	back.build(frame,data,tint,paper)
	_rear = _picture(back,size)
	_rear.hide()
	_front = _picture(_ink,size)
	for c in viewer.get_children():
		if c is Button and c.has_meta("thin_close"): _close = c
	frame.reparent(_ink,false)
	frame.position = Vector2.ZERO
	viewer._fit()
	_holder.tree_exited.connect(restore,CONNECT_ONE_SHOT)


func restore() -> void:
	if is_instance_valid(_box) and _box.has_meta("flip_swipe"): _box.remove_meta("flip_swipe")
	if is_instance_valid(_card) and _card.get_parent() == _ink:
		for item in _shadow:
			if is_instance_valid(item): item.show()
		_card.reparent(_holder,false)
		_holder.move_child(_card,_index)
		_card.position = Vector2.ZERO
	queue_free()


func flip() -> void:
	if turning or _down: return
	_begin()
	_target = -PI


func update_scene(dt: float) -> void:
	if not turning: return
	if _drag:
		_angle = lerpf(_angle,_target,minf(1.0,dt*26.0))
	else:
		var left := dt
		while left>0.0:
			var h := minf(left,1.0/240.0)
			_speed += ((_target-_angle)*96.0-_speed*16.0)*h
			_angle += _speed*h
			left -= h
		if absf(_target-_angle)<0.004 and absf(_speed)<0.06:
			_finish()
	var other := absf(_angle)>PI*0.5
	var a := _angle-signf(_angle)*PI if other else _angle
	if _rear.visible != (other != reversed):
		_rear.visible = other != reversed
		_front.visible = not _rear.visible
		crossed.emit()
	(_front.material as ShaderMaterial).set_shader_parameter("tilt",-a)
	(_rear.material as ShaderMaterial).set_shader_parameter("tilt",-a)
	(_shine.material as ShaderMaterial).set_shader_parameter("tilt",-a)


func _begin() -> void:
	turning = true
	_speed = 0.0
	_ink.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	back.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	haptic.emit(14)


func _finish() -> void:
	turning = false
	if _box.has_meta("flip_swipe"): _box.remove_meta("flip_swipe")
	if absf(_target)>1.0:
		reversed = not reversed
		haptic.emit(18)
	_angle = 0.0
	_target = 0.0
	if reversed:
		_ink.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		back.render_target_update_mode = SubViewport.UPDATE_DISABLED
	landed.emit(reversed)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouse or event is InputEventScreenTouch or
			event is InputEventScreenDrag or event is InputEventGesture): return
	accept_event()
	var p: Vector2 = event.position
	var hit_x := is_instance_valid(_close) and _close.get_global_rect().has_point(p)
	var button: bool = event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	var motion := event is InputEventScreenDrag or event is InputEventMouseMotion
	var id: int = event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
	if button and not event.is_pressed() and _closing == id:
		_closing = -2
		if hit_x and not event.canceled: _close.pressed.emit()
		return
	if turning and not _drag:
		if button and event.is_pressed() and hit_x and not _rear.visible: _closing = id
		return
	if button and event.is_pressed() and not _down:
		_pointer = id
		_down = reversed or p.x<EDGE or p.x>size.x-EDGE or p.y<TOP
		_press = p
		_velocity = 0.0
	if _down and id == _pointer and (motion or button):
		var d := p-_press
		if not _drag and absf(d.x)>14.0 and absf(d.x)>absf(d.y)*1.3:
			_drag = true
			_box.set_meta("flip_swipe",true)
			_begin()
			# Do not leave a real button or a SpecView drag held in the
			# viewport we are turning away from.
			_cancel_press(event)
		if _drag:
			_target = clampf(d.x/(size.x*0.85)*PI,-PI,PI)
			if motion: _velocity = event.velocity.x
		if button and not event.is_pressed():
			_down = false
			if _drag:
				_drag = false
				var a := _target+clampf(_velocity/(size.x*0.85)*PI*0.18,-1.2,1.2)
				_target = signf(a)*PI if absf(a)>PI*0.5 else 0.0
				return
	if _drag: return
	if reversed: return
	if _ink.is_inside_tree():
		var e := event.duplicate() as InputEvent
		if e is InputEventMouse: e.global_position = p
		_ink.push_input(e,true)


func _cancel_press(event: InputEvent) -> void:
	var e: InputEvent
	if event is InputEventScreenDrag or event is InputEventScreenTouch:
		e = InputEventScreenTouch.new()
		e.index = event.index
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.canceled = true
	e.position = Vector2(-200,-200)
	var vp := back if reversed else _ink
	if vp.is_inside_tree(): vp.push_input(e,true)
