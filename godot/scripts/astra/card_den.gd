extends "res://scripts/astra/legend_display.gd"

var _head: Node3D
var _panel: Node2D
var _wall: ColorRect
var _mark := -99.0
var _hand := Vector2.ZERO
var _wake := 0.0
var _attack := 0.0
var _growl := 0.0

# The project's CC BY 3.0 bear by Poly by Google (see ghosts/bear.json).
# The studio faces +Z. Keep the nose forward and pivot the lower jaw only.
class Totem extends Materials:
	var skull: ArrayMesh
	var fur := ShaderMaterial.new()
	var wall := ShaderMaterial.new()

	func read() -> void:
		super.read()
		fur.shader = load("res://shaders/astra_den_fur.gdshader")
		fur.render_priority = -72
		skull = SpecBeastFx.ghost_mesh("bear").mesh
		wall.shader = load("res://shaders/astra_den_wall.gdshader")
		wall.set_shader_parameter("rock",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
		wall.set_shader_parameter("ochre",load("res://assets/specimen/den/paint_bear_walk.png"))
		wall.set_shader_parameter("hand",load("res://assets/specimen/den/prints/stencil_0.png"))
		wall.set_shader_parameter("paw",load("res://assets/specimen/den/prints/paw_0.png"))
		sounds.append(load("res://assets/audio/amb/bear/roar_0.ogg"))

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		wall.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	if "den=old" not in OS.get_cmdline_user_args():   # (30.12) accepted; the old one to compare
		if ctx.data.get("beast","")=="bear" and ctx.data.get("form","")=="skull":
			Keep.res("res://scripts/astra/card_den_cave.gd").call("attach",ctx)
		return
	var fx: Node2D = load("res://scripts/astra/card_den.gd").new()
	fx.layers = Totem.new()
	fx.start(ctx,"den",["breath","rake"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step != 3: return
	var model := layers as Totem
	_head = MeshInstance3D.new()
	_head.visible = false
	cam.add_child(_head)
	var bust := _head as MeshInstance3D
	bust.mesh = model.skull
	bust.material_override = model.fur
	bust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_panel = Node2D.new()
	info.add_child(_panel)
	info.move_child(_panel,mini(1,info.get_child_count()-1))
	_wall = ColorRect.new()
	_wall.material = model.wall
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_wall)


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_wall) or not is_visible_in_tree() or not view.is_visible_in_tree(): return
	if not ((event is InputEventScreenTouch and event.pressed) or
		(event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)): return
	var at: Vector2 = info.get_global_transform_with_canvas().affine_inverse()*event.position
	if at.y < 3.0 or at.y > info.size.y-59.0 or at.x<5.0 or at.x>info.size.x-5.0: return
	if seconds-_mark < 0.35: return
	_hand = (at/info.size).clamp(Vector2(0.13,0.22),Vector2(0.87,0.64))
	_mark = seconds
	sound(0,-12.0,1.18)


func advance(dt: float) -> void:
	var age := seconds-cue_at
	_attack = pulse(age,0.0,0.22,0.64,1.97)
	update_display(8.0,_attack)
	_wall.size = info.size
	(layers as Totem).wall.set_shader_parameter("mark",Vector3(_hand.x,_hand.y,seconds-_mark))
	if pace >= 1.31 and pace-dt<1.31: sound(2,-10.0,0.88)
	if pace >= 0.39 and pace-dt<0.39: sound(0,-9.0,0.89+tune*0.13)
	_wake = maxf(_attack,pulse(pace,0.18,1.28,3.8,5.98))
	_growl = maxf(pulse(pace,1.34,1.89,2.38,3.38),pulse(age,0.0,0.22,0.71,1.46))
	layers.set_all("wake",_wake)
	_head.visible = _wake > 0.002 and is_visible_in_tree()
	if not _head.visible: return
	var vp := cam.get_viewport().get_visible_rect().size
	var depth := clampf(-cam.to_local(stone.global_position).z+reach*0.75,2.0,30.0)
	var unit := cam.project_position(Vector2.ZERO,depth).distance_to(cam.project_position(Vector2(0,vp.y),depth))
	var center := Vector2(0.258+0.021*sin(seconds*1.6)+0.039*_attack,0.406+0.018*sin(seconds*2.7))
	_head.global_position = cam.project_position(center*vp,depth)
	_head.scale = Vector3.ONE*unit*(0.49+0.033*_attack)*(0.65+0.35*_wake)
	_head.rotation = Vector3(-0.15+0.21*_growl,0.39+0.12*sin(seconds*1.76)-0.25*_attack,0.11*cos(seconds*2.0))
	(layers as Totem).fur.set_shader_parameter("jaw",_growl)
	(layers as Totem).fur.set_shader_parameter("strength",_wake)



func touch() -> void:
	if press(1.05):
		sound(1,-9.0,0.87+0.16*contact.x/width)
		sound(2,-10.0,0.94+tune*0.08)


func paint() -> void:
	bezel()
	if _attack > 0.0:
		tile(Vector2(width*0.5,rim*0.5),Vector2(width*0.5,rim*0.5),2.0)
	for i in 23:
		var t := fposmod(seconds*0.24+i*0.618,1.0)
		tile(Vector2(width*(0.51+0.403*sin(8.3*i+t)),rim*(0.96-0.77*t)),Vector2(2,5),4.0,Color(1,1,1,sin(t*PI)*_wake),0.38*cos(t+i))


func _exit_tree() -> void:
	if is_instance_valid(_panel): _panel.queue_free()
	if is_instance_valid(_head): _head.queue_free()
	super._exit_tree()
