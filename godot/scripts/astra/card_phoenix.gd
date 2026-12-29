# A firebird of layered flight feathers rises behind the find.
extends "res://scripts/astra/legend_display.gd"

const PERIOD := 7.6
var _bird: MeshInstance3D


class Plumage extends Materials:
	var plumage := ShaderMaterial.new()
	var bird: ArrayMesh

	func read() -> void:
		super.read()
		plumage.shader = load("res://shaders/astra_phoenix_plumes.gdshader")
		plumage.render_priority = -86
		bird = load("res://scripts/astra/legend_firebird.gd").new().build()

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		plumage.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_phoenix.gd").new()
	fx.layers = Plumage.new()
	fx.start(ctx,"phoenix",["flight","kindle"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step == 2:
		_bird = MeshInstance3D.new()
		_bird.mesh = (layers as Plumage).bird
		_bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bird.material_override = (layers as Plumage).plumage
		_bird.layers = SpecStudio.BACKDROP
		_bird.position.z = -10.0
		_bird.custom_aabb = AABB(Vector3(-263,-285,-132),Vector3(526,570,264))
		_bird.visible = false
		cam.add_child(_bird)


func advance(dt: float) -> void:
	var hot := pulse(seconds-cue_at,0.0,0.23,0.54,1.82)
	update_display(PERIOD,hot)
	_bird.visible = is_visible_in_tree()
	var frame := cam.get_viewport().get_visible_rect().size
	var corner := cam.project_position(Vector2.ZERO,10.0)
	var midpoint := cam.project_position(frame*0.5,10.0)
	_bird.position = cam.to_local(midpoint)
	_bird.scale = Vector3.ONE*corner.distance_to(midpoint)*2.0/frame.length()*frame.y/422.0
	layers.set_all("summit",project(source))
	if pace >= 0.34 and pace-dt < 0.34 and seconds-cue_at > 1.6:
		sound(0,-11.6,0.94+tune*0.1)


func touch() -> void:
	if press(1.09):
		sound(1,-12.1,0.93+0.14*contact.x/width)


func paint() -> void:
	bezel()
	var t := seconds-cue_at
	if t > 1.82: return
	for i in 27:
		var age := t-float(i%7)*0.041
		if age < 0.0 or age > 1.6: continue
		var normal := Vector2.from_angle(2.4*i+tune)
		var d := age*(1.0-0.42*age)
		var p := contact+normal*d*(74.0+12.0*(i%9))+Vector2(0,-74.0*age*age)
		if p.x<12 or p.x>width-12 or p.y<65 or p.y>rim-7: continue
		var intensity := pulse(age,0.0,0.09,0.42,1.48)
		tile(p,Vector2(3.9,8.0),2.0,Color(1.0,0.78,0.18,intensity),normal.angle()-PI*0.5)


func _exit_tree() -> void:
	for player in voices:
		if is_instance_valid(player) and player.playing: player.stop()
	if is_instance_valid(_bird) and not _bird.is_queued_for_deletion(): _bird.queue_free()
	super._exit_tree()
