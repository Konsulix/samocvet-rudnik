# Gilt lacquer on the find. All the wear and repair in this display is
# optical. The original specimen, condition and market value stay intact.
extends "res://scripts/astra/legend_display.gd"

const PERIOD := 13.2
var _panel: Node2D
var _lacquer: ColorRect


class Gilt extends Materials:
	var enamel := ShaderMaterial.new()

	func read() -> void:
		super.read()
		enamel.shader = load("res://shaders/astra_kintsugi_enamel.gdshader")

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		enamel.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_kintsugi.gd").new()
	fx.layers = Gilt.new()
	fx.start(ctx,"kintsugi",["brush","ring"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step == 3:
		_panel = Node2D.new()
		info.add_child(_panel)
		info.move_child(_panel,mini(1,info.get_child_count()-1))
		_lacquer = ColorRect.new()
		_lacquer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lacquer.material = (layers as Gilt).enamel
		_panel.add_child(_lacquer)


func advance(dt: float) -> void:
	var force := pulse(seconds-cue_at,0.0,0.12,0.54,1.81)
	update_display(PERIOD,force)
	_lacquer.size = info.size
	if pace >= 0.39 and pace-dt < 0.39:
		sound(0,-11.8,0.94+tune*0.12)


func touch() -> void:
	if press(1.05):
		sound(1,-12.1,0.92+0.19*contact.x/width)


func paint() -> void:
	bezel()
	var t := seconds-cue_at
	if t > 1.77: return
	for i in 23:
		var age := t-float(i%9)*0.041
		if age < 0.0 or age > 1.47: continue
		var axis := 2.4*i+tune+age*0.58
		var k := fposmod(i*0.414214,1.0)
		var d := age*(1.0-0.39*age)*(71.0+94.0*k)
		var p := contact+Vector2.from_angle(axis)*d+Vector2(0,21.0*age*age)
		if p.x<12 or p.x>width-12 or p.y<65 or p.y>rim-7: continue
		var intensity := pulse(age,0.0,0.09,0.48,1.46)
		tile(p,Vector2(3.0+2.3*k,6.0),2.0,Color(1.0,0.78,0.18,intensity),axis+age*4.75)


func _exit_tree() -> void:
	if is_instance_valid(_panel) and not _panel.is_queued_for_deletion(): _panel.queue_free()
	super._exit_tree()
