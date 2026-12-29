# Suspended orrery. SpecView animates the root, so offset the specimen
# relative to its live pose, never the player-controlled camera or rotation.
extends "res://scripts/astra/legend_display.gd"

var _rest := 0.0
var _placed := INF
var _phase := 0.0
var _lift := 0.0
var _flock: Node3D
var _chips: Array[MeshInstance3D] = []


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_levitation.gd").new()
	fx.start(ctx,"levitation",["rise","release"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step != 3: return
	_flock = Node3D.new()
	cam.add_child(_flock)
	_flock.visible = false
	var shard := PrismMesh.new()
	shard.size = Vector3(0.7,1.3,0.65)
	for i in 12:
		var chip := MeshInstance3D.new()
		chip.mesh = shard
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("ffc067") if i%3 else Color("4fdadf")
		m.metallic = 0.68
		m.roughness = 0.24
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.28
		chip.material_override = m
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flock.add_child(chip)
		_chips.append(chip)


func advance(dt: float) -> void:
	var age := seconds-cue_at
	var force := pulse(age,0.0,0.38,0.55,2.1)
	update_display(8.0,force)
	if pace >= 0.34 and pace-dt < 0.34: sound(0,-10.0)
	_phase += dt*(0.66+force*1.54)
	_lift = pulse(pace,0.28,2.62,5.4,7.88)*(0.77+0.12*sin(seconds*2.7))+0.37*force
	if stone.position.y != _placed: _rest = stone.position.y
	var origin := stone.global_position
	var unit := cam.project_position(Vector2.ZERO,cam.to_local(origin).z*-1.0).distance_to(
		cam.project_position(Vector2(0,cam.get_viewport().get_visible_rect().size.y),-cam.to_local(origin).z))
	var up := (stone.get_parent_node_3d().global_basis.inverse()*cam.global_basis.y).y
	stone.position.y = _rest + unit*up*0.093*_lift
	_placed = stone.position.y
	_flock.position = cam.to_local(stone.to_global(bounds.get_center()))
	_flock.visible = is_visible_in_tree() and _lift > 0.005
	for i in _chips.size():
		var a := _phase+float(i)*TAU/12.0
		var chip := _chips[i]
		var y := (0.066*sin(a)+0.085*cos(a))*_lift-0.296+0.254*_lift
		chip.position = unit*Vector3(cos(a)*0.314,y,-sin(a)*0.31)
		chip.rotation = Vector3(a*2.1,a*3.1,a+float(i)*1.6)
		chip.scale = Vector3.ONE*unit*maxf(0.0001,_lift)*(0.015+0.008*(i%4))
	layers.set_all("lift",_lift)


func touch() -> void:
	if press(1.05): sound(1,-9.0,0.93+contact.x/width*0.15)


func paint() -> void:
	bezel()
	for i in 32:
		var u := fposmod(i*0.713+seconds*(0.19+0.023*(i%5)),1.0)
		var x := width*(0.5+0.41*sin(i*8.15+u*0.52))
		tile(Vector2(x,rim*(0.956-u*0.79)),Vector2(2.5,8.0+12.0*u),2.0,Color(1,1,1,sin(u*PI)*_lift))


func _exit_tree() -> void:
	if is_instance_valid(stone) and stone.position.y == _placed: stone.position.y = _rest
	if is_instance_valid(_flock): _flock.queue_free()
	super._exit_tree()
