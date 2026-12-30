# The controls still belong to Reveal. Render just their ink into a live
# transparent layer, and forward input in the card's original point space.
extends Control

const Back := preload("res://scripts/astra/legend_kintsugi_back.gd")
const Shape := preload("res://scripts/astra/legend_porcelain.gd")
const GROW := Vector2(0.08,0.31)
const HP := 36.0
const EDGE := 44.0
const TOP := 90.0
signal crossed
signal haptic(ms: int)
var front := MeshInstance2D.new()
var face: ShaderMaterial
var back := Back.new()
var turning := false
var reversed := false
var repaired := false

var _ink := SubViewport.new()
var _studio := SubViewport.new()
var _halo := SubViewport.new()
var _floating := TextureRect.new()
var _rear: TextureRect
var _shine: TextureRect
var _holder: Control
var _card: Control
var _index := 0
var _slate: Control
var _rim: Control
var _image: TextureRect
var _close: Button
var _shadow: Array[Control] = []
var _tint: Color
var _masks: Array[Control] = []
var _glow: GeneGlow
var _source: ShaderMaterial
var _down := false
var _closing := -2
var _drag := false
var _pointer := -2
var _press := Vector2.ZERO
var _angle := 0.0
var _target := 0.0
var _speed := 0.0
var _velocity := 0.0
var _flips := 0
var _moved := false
var _old: SubViewport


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
	mat.shader = preload("res://shaders/card_tilt.gdshader")
	mat.set_shader_parameter("grow",GROW)
	mat.set_shader_parameter("pad",Vector2.ZERO)
	mat.set_shader_parameter("persp",0.7*points.x/size.x)
	rect.material = mat
	add_child(rect)
	return rect


func mount(frame: Control, viewer: SpecView, info: Control, box: VBoxContainer, row: Control,
		data: Dictionary, material: ShaderMaterial, fracture: Shape) -> void:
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
	back.build(frame,box,data,material.get_shader_parameter("reverse"),row)
	_rear = _picture(back,size)
	_rear.hide()
	_slate = info.get_child(0)
	_rim = frame.get_node("InfoRim")
	_image = viewer._img
	for c in viewer.get_children():
		if c is Button and c.has_meta("thin_close"): _close = c
	for item in box.find_children("*","ColorRect",true,false):
		if item is GeneGlow:
			_glow = item
			_source = _glow.material
			var light := ShaderMaterial.new()
			light.shader = preload("res://shaders/astra_kintsugi_ink.gdshader")
			for key in ["size","half_word","bar_y","dawn","shown","flash","seed","tint"]:
				light.set_shader_parameter(key,_source.get_shader_parameter(key))
			_glow.material = light
			break
	_tint = frame.self_modulate
	frame.self_modulate = Color.TRANSPARENT
	# CLIP_CHILDREN_ONLY writes solid alpha into an otherwise empty
	# viewport. The mesh already clips the ink to the rounded case.
	_masks = [viewer.get_parent() as Control,info]
	for mask in _masks:
		mask.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
		mask.self_modulate = Color.TRANSPARENT
	_slate.hide()
	_rim.hide()
	_image.hide()
	frame.reparent(_ink,false)
	frame.position = Vector2.ZERO
	viewer._fit()
	# A second camera sees just the existing sky and haze once. No object
	# readback, duplicate specimen, custom landscape or opaque plate in flight.
	var cam := viewer.studio.cam
	_studio.size = viewer.studio.vp.size
	_studio.world_3d = viewer.studio.vp.world_3d
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_studio)
	var sky := Camera3D.new()
	sky.environment = cam.environment.duplicate()
	# The faint haze sinks to black under ACES here; the window before the blow is as light as the plain curve.
	sky.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	sky.keep_aspect = cam.keep_aspect
	sky.fov = cam.fov
	sky.v_offset = cam.v_offset
	sky.cull_mask = SpecStudio.BACKDROP
	_studio.add_child(sky)
	sky.global_transform = cam.global_transform
	face = material
	var rect := back.art_rect(size)
	face.set_shader_parameter("art",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	face.set_shader_parameter("ink",_ink.get_texture())
	face.set_shader_parameter("studio",_studio.get_texture())
	face.set_shader_parameter("specimen",viewer.studio.vp.get_texture())
	face.set_shader_parameter("casing",(frame.get_theme_stylebox("panel") as KitBox).tex)
	face.set_shader_parameter("divider",Reveal._worn(_rim,"divider"))
	front.material = face
	add_child(front)
	_floating.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_floating.position = viewer.global_position-frame.global_position
	_floating.size = viewer.size
	_floating.texture = viewer.studio.vp.get_texture()
	_floating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating.hide()
	add_child(_floating)
	set_shape(fracture)
	_holder.tree_exited.connect(restore,CONNECT_ONE_SHOT)


func set_shape(shape: Shape) -> void:
	front.mesh = shape.mesh
	face.set_shader_parameter("pieces",shape.pieces)
	back.tiles.mesh = shape.mesh
	var gold := face.duplicate() as ShaderMaterial
	gold.set_shader_parameter("verso",true)
	gold.set_shader_parameter("fracture",Vector4(0,0,12,1))
	gold.set_shader_parameter("previous",null)
	back.tiles.material = gold


# Preserve only the gilded support, so on a fresh blow the old seams
# travel with their fragments while the ink is still live.
func remember() -> void:
	_old = SubViewport.new()
	_viewport(_old,size,2.0)
	var plate := MeshInstance2D.new()
	plate.mesh = front.mesh
	var mat := face.duplicate() as ShaderMaterial
	mat.set_shader_parameter("substrate",true)
	mat.set_shader_parameter("previous",null)
	plate.material = mat
	_old.add_child(plate)
	_old.render_target_update_mode = SubViewport.UPDATE_ONCE
	face.set_shader_parameter("previous",_old.get_texture())


func restore() -> void:
	if back.v.has_meta("flip_swipe"): back.v.remove_meta("flip_swipe")
	back.restore()
	if is_instance_valid(_card) and _card.get_parent() == _ink:
		_card.self_modulate = _tint
		if is_instance_valid(_glow): _glow.material = _source
		for mask in _masks:
			mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
			mask.self_modulate = Color.WHITE
		for c in [_slate,_rim,_image]+_shadow:
			if is_instance_valid(c): c.show()
		_card.reparent(_holder,false)
		_holder.move_child(_card,_index)
		_card.position = Vector2.ZERO
	queue_free()


func update_scene(t: float, dt: float, elapsed: float) -> void:
	if is_instance_valid(_glow) and elapsed<1.6:
		(_glow.material as ShaderMaterial).set_shader_parameter("flash",_source.get_shader_parameter("flash"))
	var airborne := t >= 0.86 and t < 3.91
	if _floating.visible != airborne:
		_floating.visible = airborne
		face.set_shader_parameter("flying",airborne)
	if airborne:
		_shine.modulate.a = 1.0-smoothstep(0.86,1.15,t)+smoothstep(3.47,3.91,t)
	elif _shine.modulate.a < 1.0:
		_shine.modulate.a = 1.0
	if not _moved and t>=1.75:
		_moved = true
		back.transfer()
	if _old and t>=1.95:
		face.set_shader_parameter("previous",null)
		_old.queue_free()
		_old = null
	repaired = t>=7.82
	if reversed or turning: back._gauge.queue_redraw()
	var test := CardKintsugi.test_flip
	if test>0 and repaired and _flips<2 and not turning and elapsed>test*(_flips+1):
		_flips += 1
		_begin()
		_target = -PI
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
		front.visible = not _rear.visible
		crossed.emit()
	face.set_shader_parameter("tilt",a)
	(_rear.material as ShaderMaterial).set_shader_parameter("tilt",Vector2(-a,0))
	(_shine.material as ShaderMaterial).set_shader_parameter("tilt",Vector2(-a,0))


func _begin() -> void:
	turning = true
	_speed = 0.0
	_ink.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	back.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	haptic.emit(14)


func _finish() -> void:
	turning = false
	if back.v.has_meta("flip_swipe"): back.v.remove_meta("flip_swipe")
	if absf(_target)>1.0:
		reversed = not reversed
		haptic.emit(18)
	_angle = 0.0
	_target = 0.0
	if reversed:
		_ink.render_target_update_mode = SubViewport.UPDATE_DISABLED
		if CardKintsugi.test_mend and not back._mend.disabled:
			create_tween().tween_callback(back._mend.pressed.emit).set_delay(1.0)
	else:
		back.render_target_update_mode = SubViewport.UPDATE_DISABLED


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
		if button and event.is_pressed() and hit_x: _closing = id
		return
	if button and event.is_pressed() and not _down:
		_pointer = id
		_down = repaired and (reversed or p.x<EDGE or p.x>size.x-EDGE or p.y<TOP)
		_press = p
		_velocity = 0.0
	if _down and id == _pointer and (motion or button):
		var d := p-_press
		if not _drag and absf(d.x)>14.0 and absf(d.x)>absf(d.y)*1.3:
			_drag = true
			back.v.set_meta("flip_swipe",true)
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
	# While broken only the cross and the stone viewer receive presses.
	if not repaired and not hit_x and (p.y<TOP or p.y>_floating.position.y+_floating.size.y-Reveal.INFO_R):
		if button and not event.is_pressed(): _cancel_press(event)
		return
	var vp := back if reversed else _ink
	if vp.is_inside_tree():
		var e := event.duplicate() as InputEvent
		if e is InputEventMouse: e.global_position = p
		vp.push_input(e,true)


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
