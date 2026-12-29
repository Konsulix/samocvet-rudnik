# Gilt porcelain. A physical fracture and a purely optical repair.
# Real specimen meshes, condition, market value and button hit areas stay intact.
extends "res://scripts/astra/legend_display.gd"

const PERIOD := 28.0
const REST := 3.36
var _panel: Node2D
var _plate: MeshInstance2D
var _lacquer: ColorRect
var _metal: Dictionary = {}
var _vp: SubViewport
var _mask := -1
var _clear := false
var _environment: Environment
var _sky := -1
var _event := -100.0
var _count := 0
var _next := 0.78
var _origin := Vector2.ZERO


class Gilt extends Materials:
	var enamel := ShaderMaterial.new()
	var ceramic := ShaderMaterial.new()
	var tile: ArrayMesh
	var number := 0

	func read() -> void:
		super.read()
		enamel.shader = load("res://shaders/astra_kintsugi_enamel.gdshader")
		ceramic.shader = load("res://shaders/astra_kintsugi_tiles.gdshader")
		var back := ["malachite","agate","lapis"][posmod(number,3)] as String
		ceramic.set_shader_parameter("reverse",load("res://assets/ui/card_back/back_"+back+".png"))
		set_all("aurotex",load("res://assets/textures/gold/gold_diff.png"))
		tile = load("res://scripts/astra/legend_porcelain.gd").new().build(number)

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		enamel.set_shader_parameter(key,value)
		ceramic.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_kintsugi.gd").new()
	var materials := Gilt.new()
	materials.number = int(ctx.data.get("astra_seed",ctx.data.get("seed",0)))
	fx.layers = materials
	fx.start(ctx,"kintsugi",["crack","ring","brush"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step == 2:
		_plate = MeshInstance2D.new()
		_plate.mesh = (layers as Gilt).tile
		_plate.material = (layers as Gilt).ceramic
		_plate.visible = false
		card.add_child(_plate)
		card.move_child(_plate,0)
	if step == 3:
		_panel = Node2D.new()
		info.add_child(_panel)
		info.move_child(_panel,mini(1,info.get_child_count()-1))
		_lacquer = ColorRect.new()
		_lacquer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lacquer.material = (layers as Gilt).enamel
		_panel.add_child(_lacquer)


func _open_window() -> void:
	_vp = cam.get_viewport() as SubViewport
	_clear = _vp.transparent_bg
	_mask = cam.cull_mask
	_environment = cam.environment
	_sky = _environment.background_mode
	_vp.transparent_bg = true
	backdrop.layers = 1
	cam.cull_mask = _mask & ~SpecStudio.BACKDROP
	_environment.background_mode = Environment.BG_CLEAR_COLOR
	for item: CanvasItem in [card,card.get_node_or_null("InfoRim"),info.get_child(0)]:
		if not item: continue
		_metal[item] = item.self_modulate
		item.self_modulate = Color.TRANSPARENT
	for item in card.get_parent().get_children():
		if item is CanvasItem and item.has_meta("halo"):
			_metal[item] = item.self_modulate
			item.self_modulate = Color(1.0,1.0,1.0,0.32)


func advance(dt: float) -> void:
	if _mask < 0: _open_window()
	if seconds >= _next:
		_break(project(source),false)
	var t := seconds-_event
	var force := pulse(t,0.0,0.12,0.54,1.81)
	update_display(PERIOD,force)
	_lacquer.size = info.size
	_plate.visible = is_visible_in_tree()
	layers.set_all("fracture",Vector4(_origin.x,_origin.y,t,float(mini(2,_count))))
	if t>=1.49 and t-dt<1.49:
		sound(2,-13.1,0.96+tune*0.08)


func _break(at: Vector2, manual: bool) -> void:
	_count += 1
	_event = seconds
	_next = seconds+23.0+9.0*tune
	_origin = at.clamp(Vector2(12,65),Vector2(width-12,rim-10))
	sound(1 if manual else 0,-12.1,0.92+0.19*_origin.x/width)


func touch() -> void:
	if seconds-_event>=REST and press(REST):
		_break(contact,true)


func paint() -> void:
	var t := seconds-_event
	if t > REST+0.47: return
	for i in 34:
		var age := t-float(i%9)*0.035
		if age < 0.0 or age > 3.24: continue
		var axis := 2.4*i+tune+age*0.51
		var k := fposmod(i*0.414214,1.0)
		var d := age*(1.0-0.331*age)*(92.0+103.0*k)
		var p := _origin+Vector2.from_angle(axis)*d+Vector2(0,37.0*age)
		if p.x<12 or p.x>width-12 or p.y<65 or p.y>rim-7: continue
		var intensity := pulse(age,0.0,0.09,2.1,3.04)
		tile(p,Vector2(3.0+2.3*k,6.0),2.0,Color(1.0,0.78,0.18,intensity),axis+age*4.75)


func _exit_tree() -> void:
	for item: CanvasItem in _metal:
		if is_instance_valid(item): item.self_modulate = _metal[item]
	if is_instance_valid(_vp): _vp.transparent_bg = _clear
	if is_instance_valid(cam) and _mask >= 0: cam.cull_mask = _mask
	if is_instance_valid(_environment) and _sky >= 0: _environment.background_mode = _sky
	if is_instance_valid(_plate) and not _plate.is_queued_for_deletion(): _plate.queue_free()
	if is_instance_valid(_panel) and not _panel.is_queued_for_deletion(): _panel.queue_free()
	super._exit_tree()
