# The controls themselves still own layout and input. Cast their actual
# type, cutouts and button plates onto the two surfaces under the light.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
signal measured(labels: PackedVector4Array, count: int)


class Cast extends Node2D:
	var original: Control
	var elevation := 8.
	var top := false
	var disc: Texture2D
	var record: Dictionary
	var text := ""
	var ink: Rect2

	func measure() -> void:
		if original is Label:
			var l := original as Label
			text = l.text
			var font := l.get_theme_font("font")
			var sz := l.get_theme_font_size("font_size")
			var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			var x := 8. if l.has_meta("chip") else .0
			if l.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER:
				x = (l.size.x-w)*.5
			ink = Rect2(x, .0, w, minf(l.size.y,font.get_height(sz)))
		else:
			ink = Rect2(Vector2.ZERO,original.size)
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(original):
			return
		if original is Label:
			var l := original as Label
			var font := l.get_theme_font("font")
			var sz := l.get_theme_font_size("font_size")
			var y := 1. if l.has_meta("chip") else .0
			var from := Vector2(ink.position.x,y+font.get_ascent(sz))
			# Sample the penumbra of a finite emitter once. Keep these
			# draw commands across frames, only the casting matrix moves.
			var radius := 1.09 if top else .792
			draw_string(font,from,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(1.,1.,1.,.345))
			for j in 4:
				var sample_at := from+Vector2.from_angle(PI*(.25+j*.5))*radius
				draw_string(font,sample_at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(1.,1.,1.,.216))
		elif original.has_meta("find_kind"):
			var b := original as Button
			var shape := b.get_theme_stylebox("pressed" if b.button_pressed else "normal")
			draw_style_box(shape,Rect2(Vector2.ZERO,b.size))
		elif disc:
			var index := 0 if original.has_meta("thin_close") else (2 if record.get("fav",false) else 1)
			var px := disc.get_height()
			draw_texture_rect_region(disc,Rect2(original.size*.5-Vector2(18,18),Vector2(36,36)),
				Rect2(index*px,0,px,px))


var _frame := ShaderMaterial.new()
var _buttons := ShaderMaterial.new()
var _ink: ShaderMaterial
var _saved: Dictionary = {}
var _casters: Array[Cast] = []
var _upper: Node2D
var _lower: Node2D
var _rockers: Array[Control] = []
var _rects: Array[Rect2] = []
var _fit := Vector4.ZERO
var _map := Transform2D.IDENTITY
var _bottom := .0
var _lurch := false
var _controls: Texture2D
var record: Dictionary


func build() -> void:
	_frame.shader = preload("res://shaders/astra_night_brass.gdshader")
	_buttons.shader = _frame.shader
	_buttons.set_shader_parameter("key",true)


func _layer(parent: Node, at: int) -> Node2D:
	var layer := Node2D.new()
	layer.visible = false
	parent.add_child(layer)
	parent.move_child(layer,at)
	return layer


func _borrow(node: CanvasItem, mat: Material) -> void:
	if not node or node.material:
		return
	_saved[node] = node.material
	node.material = mat


func _watch(item: Control, height: float, top := false) -> void:
	var shadow := Cast.new()
	shadow.original = item
	shadow.elevation = height
	shadow.top = top
	if item.get_parent() is TitleStrip:
		shadow.material = item.material
	if item is Button:
		_borrow(item,_buttons)
		if top:
			shadow.disc = _controls
			shadow.record = record
			item.pressed.connect(shadow.queue_redraw)
		item.button_down.connect(shadow.queue_redraw)
		item.button_up.connect(shadow.queue_redraw)
	var layer := _upper if top else _lower
	layer.add_child(shadow)
	_casters.append(shadow)


func setup(stage: Stage, ink: ShaderMaterial) -> void:
	_ink = ink
	_borrow(stage.card,_frame)
	_borrow(stage.card.get_node_or_null("InfoRim"),_frame)
	var metal := String(stage.card.get_meta("metal","gold"))
	_controls = Kit.tex("find/%s/controls"%metal)
	_upper = _layer(stage.view,stage.title_label.get_parent().get_index())
	_lower = _layer(stage.info,2)
	if stage.title_label is TitleStrip:
		_watch(stage.title_label.label,9.3,true)
		_rockers.append(stage.title_label)
	for item in stage.view.get_children():
		if item is Button and item.has_meta("metal"):
			_watch(item,7.8,true)
	for cell in stage.price.get_parent().get_parent().get_children():
		if cell is VBoxContainer:
			_rockers.append(cell)
			for l in cell.get_children():
				if l is Label:
					_watch(l,7.1 if l.get_theme_font_size("font_size")>13 else 5.3)
	for l: Label in stage.box.find_children("*","Label",true,false):
		if l.has_meta("chip") and not l.is_queued_for_deletion():
			_rockers.append(l)
			_watch(l,6.37)
	for button in stage.buttons:
		if button.has_meta("find_kind"):
			_watch(button,10.5)


func _layout(stage: Stage) -> void:
	_fit = Vector4(stage.width,stage.card.size.y,stage.rim,Reveal.CARD_R)
	for m in [_frame,_buttons]:
		m.set_shader_parameter("frame",_fit)
	_upper.transform = stage.view.get_global_transform().affine_inverse()*stage.get_global_transform()
	_lower.transform = stage.info.get_global_transform().affine_inverse()*stage.get_global_transform()
	_bottom = stage.card.size.y-16.
	_rects.clear()
	var labels := PackedVector4Array()
	for cast in _casters:
		var obj := cast.original
		if not is_instance_valid(obj) or not obj.is_visible_in_tree():
			continue
		cast.measure()
		if cast.top:
			continue
		var at := stage.point(obj,Vector2.ZERO)
		var rect := Rect2(at+cast.ink.position,cast.ink.size)
		_rects.append(rect)
		if obj is Label and labels.size()<16:
			var centre := rect.get_center()
			labels.append(Vector4(centre.x,centre.y,rect.size.x*.5,maxf(3.,rect.size.y*.5-2.1)))
		if obj is Button:
			_bottom = minf(_bottom,at.y)
	var count := labels.size()
	_ink.set_shader_parameter("words",count)
	labels.resize(16)
	_ink.set_shader_parameter("ink",labels)
	measured.emit(labels,count)


func _light(stage: Stage, sun: Vector4) -> void:
	var xform := stage.get_global_transform().affine_inverse()
	if _map!=xform:
		_map = xform
		for m in [_frame,_buttons,_ink]:
			m.set_shader_parameter("map_x",Vector3(_map.x.x,_map.y.x,_map.origin.x))
			m.set_shader_parameter("map_y",Vector3(_map.x.y,_map.y.y,_map.origin.y))
	var source := Vector2(sun.x,sun.y)
	_upper.visible = sun.w>.008 and sun.y<329.
	_lower.visible = sun.w>.008 and sun.y>stage.rim-320.
	if not _lower.visible and not _upper.visible:
		return
	for cast in _casters:
		if not cast.get_parent().visible:
			continue
		var obj := cast.original
		if not is_instance_valid(obj) or not obj.is_visible_in_tree():
			cast.visible = false
			continue
		if obj is Label and cast.text!=obj.text:
			cast.measure()
		var base := xform * obj.get_global_transform()
		var distance := (base*(obj.size*.5)).distance_to(source)
		var strength := minf(.89,sun.w*1.24)*(1.-smoothstep(47.,263.,distance))
		if obj is Button:
			strength *= .61
		cast.visible = strength>.014
		if not cast.visible:
			continue
		# Perspective projection from a finite point at height z. The
		# farther end of each label casts a proportionally longer shadow.
		var magnification := cast.elevation/maxf(49.,sun.z-cast.elevation)
		magnification *= 1.-.52*smoothstep(119.,254.,distance)
		var projection := Transform2D(0.,Vector2.ONE*(1.+magnification),0.,-source*magnification)
		cast.transform = projection*base
		cast.modulate = Color(.005,.004,.032,strength)


func _recoil(stage: Stage, wave: Vector3) -> void:
	if wave.z<=0. or wave.z>1.82:
		if _lurch:
			stage.release_all()
			_lurch = false
		return
	_lurch = true
	var origin := Vector2(wave.x,wave.y)
	for obj in _rockers:
		if not is_instance_valid(obj):
			continue
		var delta := stage.point(obj)-origin
		var title := obj==stage.title_label
		var t := wave.z-(.071 if title else maxf(.0,delta.length()-12.)/371.)
		if t<=.0 or t>=1.13:
			stage.release(obj)
			continue
		var v := delta/maxf(23.,delta.length())
		var jolt := sin(31.*t)*exp(-6.48*t)*(1.-smoothstep(.81,1.1,t))
		var kick := jolt*(.54 if title else 1.19-.53*smoothstep(56.,242.,delta.length()))
		var offset := (v*4.82-Vector2(0,2.77))*kick
		var hot := maxf(.0,kick)
		stage.pose(obj,offset,Vector2(1.+.037*kick,1.-.044*kick),v.x*.075*kick,
			Color(1.+.38*hot,1.+.15*hot,1.-.21*hot))


func advance(stage: Stage, sun: Vector4, wave: Vector3, runner: Vector3) -> void:
	if _fit!=Vector4(stage.width,stage.card.size.y,stage.rim,Reveal.CARD_R):
		_layout(stage)
	_recoil(stage,wave)
	_light(stage,sun)
	_frame.set_shader_parameter("sun",sun)
	_frame.set_shader_parameter("runner",runner)
	_buttons.set_shader_parameter("sun",sun)


# Land in a real gap, not under a digit or on an action. Prefer crossing
# the whole panel. As stars accumulate they repel the next one.
func landing(stage: Stage, side: float, fallen: PackedVector2Array) -> Vector2:
	_layout(stage)
	var aim := Vector2(stage.width*(.5-.183*side),stage.rim+(51. if side>.0 else 26.))
	var best := -INF
	var point := aim
	for y in range(int(stage.rim)+14,int(_bottom)-5,6):
		for x in range(31,int(stage.width)-25,9):
			var at := Vector2(x,y)
			var gap := minf(18.,minf(at.y-stage.rim,_bottom-at.y))
			for r in _rects:
				gap = minf(gap,at.distance_to(at.clamp(r.position,r.end)))
			var score := gap-.047*at.distance_to(aim)
			for other in fallen:
				score -= 21.*(1.-smoothstep(8.,59.,at.distance_to(other)))
			if score>best:
				best = score
				point = at
	return point


func restore() -> void:
	for item: CanvasItem in _saved:
		if is_instance_valid(item) and item.material in [_frame,_buttons]:
			item.material = _saved[item]
	for layer in [_upper,_lower]:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
	_saved.clear()
