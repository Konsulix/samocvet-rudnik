# Dissolve the three *backings*. Everything else remains in its original
# container. Node2D layers have no minimum size and don't intercept input.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Plumes := preload("res://scripts/astra/legend_phoenix_plumes.gd")
var plumes := Plumes.new()
var sky := ShaderMaterial.new()
var _case := ShaderMaterial.new()
var _coat := ShaderMaterial.new()
var _paper := ShaderMaterial.new()
var _veil := ShaderMaterial.new()
var _sky_layer: Node2D
var _gloom := ShaderMaterial.new()
var _nightfall: Node2D
var _panel: Node2D
var _rail: MeshInstance2D
var _lining: MeshInstance2D
var _shade: Node2D
var _read: Node2D
var _fit := Vector4.ZERO
var _shadow: Array[Rect2] = []
var _players: Array[Control] = []
var _map := Transform2D.IDENTITY
var _saved: Dictionary = {}
var _slate: CanvasItem
var _stone_color: Color
var _tints: Dictionary = {}
var _cam: Camera3D
var _vp: SubViewport
var _clear := false
var _mask: int
var _sky: int
var _stepping := false
var _touch := PackedVector4Array()
var _changed := false


func build(number: int, palette: int) -> void:
	sky.shader = preload("res://shaders/astra_pyre_back.gdshader")
	_case.shader = preload("res://shaders/astra_pyre_brass.gdshader")
	_coat.shader = preload("res://shaders/astra_pyre_plume.gdshader")
	_coat.set_shader_parameter("bird",palette)
	_paper.shader = sky.shader
	_paper.set_shader_parameter("panel",true)
	_veil.shader = preload("res://shaders/astra_pyre_veil.gdshader")
	_gloom.shader = preload("res://shaders/astra_pyre_gloom.gdshader")
	plumes.build(number)


func open(stage: Stage) -> void:
	_cam = stage.cam
	_vp = _cam.get_viewport() as SubViewport
	_clear = _vp.transparent_bg
	_mask = _cam.cull_mask
	_sky = _cam.environment.background_mode
	# Change transparency once, before the studio first draws this find.
	_vp.transparent_bg = true
	_cam.cull_mask = _mask & ~SpecStudio.BACKDROP
	_cam.environment.background_mode = Environment.BG_CLEAR_COLOR


func _layer(host: Node, mat: Material, index: int, painter: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.material = mat
	layer.draw.connect(painter)
	layer.visible = false
	host.add_child(layer)
	host.move_child(layer,index)
	return layer


func _mesh(host: Node, mesh: ArrayMesh, at: int) -> MeshInstance2D:
	var layer := MeshInstance2D.new()
	layer.mesh = mesh
	layer.material = _coat
	layer.visible = false
	host.add_child(layer)
	host.move_child(layer,at)
	return layer


func setup(stage: Stage) -> void:
	_slate = stage.info.get_child(0)
	_stone_color = _slate.self_modulate
	_slate.self_modulate.a = .0
	for item: CanvasItem in [stage.card,stage.card.get_node_or_null("InfoRim")]:
		if item:
			_saved[item] = item.material
			item.material = _case
	for c in stage.card.get_parent().get_children():
		if c is CanvasItem and c.has_meta("halo"):
			_tints[c] = c.modulate
	for c in stage.view.get_children():
		if c is TextureRect and c.texture is GradientTexture2D:
			_tints[c] = c.modulate
	var ore: Color = stage.stone.get_meta("glow",Color(.17,.13,.11))
	sky.set_shader_parameter("ore",Vector3(ore.r,ore.g,ore.b))
	_nightfall = _layer(stage.card,_gloom,0,_dusk)
	_sky_layer = _layer(stage.card,sky,1,_night)
	_panel = _layer(stage.info,_paper,1,_draw_panel)
	_lining = _mesh(stage.info,plumes.panel,2)
	_shade = _layer(stage.info,_veil,3,_darken)
	_read = _layer(stage.view,_veil,stage.title_label.get_parent().get_index(),_caption)
	_rail = _mesh(stage.card,plumes.brass,-1)


func _dusk() -> void:
	_nightfall.draw_rect(Rect2(-160.,-240.,_fit.x+320.,_fit.y+480.),Color.WHITE)


func _night() -> void:
	_sky_layer.draw_rect(Rect2(4.,4.,_fit.x-8.,_fit.z+21.),Color.WHITE)


func _draw_panel() -> void:
	_panel.draw_rect(Rect2(0.,_fit.z,_fit.x,_fit.y-_fit.z),Color.WHITE)


func _caption() -> void:
	_read.draw_rect(Rect2(-46.,-7.,_fit.x+92.,95.),Color(1.,.0,.0,.76))


func _darken() -> void:
	for rect in _shadow:
		_shade.draw_rect(rect,Color(1.,1.,1.,.79))


func _layout(stage: Stage, frame: Vector4) -> void:
	_fit = frame
	_shadow.clear()
	_players.clear()
	var local := stage.get_global_transform().affine_inverse()
	var to_info := stage.info.get_global_transform().affine_inverse()*stage.get_global_transform()
	for layer in [_panel,_lining,_shade]:
		layer.transform = to_info
	_read.transform = stage.view.get_global_transform().affine_inverse()*stage.get_global_transform()
	for m in [_coat,_case,_paper,_veil,sky,_gloom]:
		m.set_shader_parameter("frame",frame)
	var head := stage.title_label.get_parent() as Control
	if head:
		_players.append(head)
	for c in stage.view.get_children():
		if c is Button:
			_players.append(c)
	for block in stage.box.get_children():
		if block is not Control or not block.visible:
			continue
		# The 7-point dots of a stack are navigation, outside the gust.
		if block is HBoxContainer and block.size.y<=9.:
			continue
		if block is HBoxContainer or block is HFlowContainer:
			for item in block.get_children():
				if item is Control and item.visible:
					_players.append(item)
					if item is Button:
						continue
					var at: Rect2 = local*item.get_global_transform()*Rect2(Vector2.ZERO,item.size)
					_shadow.append(at.grow_individual(24.,12.,24.,12.))
		else:
			var at: Rect2 = local*block.get_global_transform()*Rect2(Vector2.ZERO,block.size)
			_shadow.append(at.grow(10.))
	for layer in [_sky_layer,_panel,_shade,_nightfall,_read]:
		layer.queue_redraw()


func kindle(p: Vector2, seconds: float) -> void:
	var n := _touch.size()
	# Keep evenly spaced stations along the path. Long swipes should
	# not erase their own beginning as the finger reaches the far edge.
	if n>=2:
		var b := _touch[n-2]
		if seconds-b.z<.37 and p.distance_squared_to(Vector2(b.x,b.y))<222.:
			_touch.remove_at(n-1)
	if _touch.size()>=32:
		_touch.remove_at(0)
	_touch.append(Vector4(p.x,p.y,seconds,1.))
	_changed = true


func _trace(seconds: float) -> void:
	while not _touch.is_empty() and seconds-_touch[0].z>4.8:
		_changed = true
		_touch.remove_at(0)
	if not _changed:
		return
	_changed = false
	var points := _touch.duplicate()
	points.resize(32)
	_coat.set_shader_parameter("touches",_touch.size())
	_coat.set_shader_parameter("finger",points)


func _gust(stage: Stage, age: float) -> void:
	if age<-.2 or age>1.91:
		if _stepping:
			stage.release_all()
			_stepping = false
		return
	_stepping = true
	for item in _players:
		if not is_instance_valid(item):
			continue
		var point := stage.point(item)
		var side := point.x/stage.width-.5
		var t := age-.00069*absf(point.y-235.)-.046*absf(side)
		if t<0.:
			continue
		var strength := 1. if item is Button else 1.31
		var impulse := sin(t*11.7)*exp(-t*3.9)*strength*(1.-smoothstep(1.25,1.59,t))
		var v := Vector2(17.*side,13.3 if point.y>150. else -9.9)
		var turn := side*.238*impulse
		stage.pose(item,v*impulse,Vector2(1.+.042*impulse,1.-.064*impulse),turn,
			Color(1.+.12*absf(impulse),1.-.10*absf(impulse),1.-.27*absf(impulse),1.))


func advance(stage: Stage, origin: Vector2, front: Vector4, rhythm: Vector4, heat: Vector4, gust: float) -> void:
	var frame := Vector4(stage.width,stage.card.size.y,stage.rim,Reveal.CARD_R)
	if frame!=_fit:
		_layout(stage,frame)
	var local := stage.card.get_global_transform().affine_inverse()
	if _map!=local:
		_map = local
		_case.set_shader_parameter("map_x",Vector3(local.x.x,local.y.x,local.origin.x))
		_case.set_shader_parameter("map_y",Vector3(local.x.y,local.y.y,local.origin.y))
	var dusk := Stage.pulse(rhythm.y,.06,1.42,5.63,7.23)
	_nightfall.visible = dusk>0.
	if dusk>0.:
		_gloom.set_shader_parameter("amount",dusk)
	var show := rhythm.y<2.59 or gust>=0.
	for layer in [_panel,_lining,_shade,_sky_layer,_rail]:
		layer.visible = show
	_read.visible = show and rhythm.y>=.0 and front.z>65.
	if show:
		_trace(stage.seconds)
		sky.set_shader_parameter("source",origin)
		for m in [_coat,_case,_paper,sky,_veil]:
			m.set_shader_parameter("front",front)
			m.set_shader_parameter("rhythm",rhythm)
			m.set_shader_parameter("heat",heat)
	var fade := 1.-Stage.pulse(rhythm.y,.06,.98,5.36,6.83)
	for item: CanvasItem in _tints:
		if is_instance_valid(item):
			var tint: Color = _tints[item]
			tint.a *= fade
			item.modulate = tint
	_gust(stage,gust)


func restore() -> void:
	for item: CanvasItem in _saved:
		if is_instance_valid(item) and item.material==_case:
			item.material = _saved[item]
	for item: CanvasItem in _tints:
		if is_instance_valid(item):
			item.modulate = _tints[item]
	if is_instance_valid(_slate):
		_slate.self_modulate = _stone_color
	if is_instance_valid(_vp):
		_vp.transparent_bg = _clear
	if is_instance_valid(_cam):
		_cam.cull_mask = _mask
		if _cam.environment:
			_cam.environment.background_mode = _sky
	for layer in [_panel,_lining,_shade,_sky_layer,_rail,_nightfall,_read]:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
