# Suspended orrery. SpecView animates the root, so offset the specimen
# relative to its live pose, never the player-controlled camera or rotation.
extends "res://scripts/astra/legend_display.gd"

var _rest := 0.0
var _placed := INF
var _lean := Vector2.ZERO
var _gravity := Vector3.ZERO
var _halo_parts: Array[Control] = []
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
	for child in card.get_parent().get_children():
		if child is Control and child.has_meta("halo"): _halo_parts.append(child)
	var shard := CylinderMesh.new()
	shard.top_radius = 0.19
	shard.bottom_radius = 0.4
	shard.height = 1.21
	shard.radial_segments = 5
	shard.rings = 0
	var metals: Array[StandardMaterial3D] = []
	for tint in [Color("64dcff"),Color("e5a056")]:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.metallic = 0.78
		m.roughness = 0.18
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = 0.24
		metals.append(m)
	for i in 12:
		var chip := MeshInstance3D.new()
		chip.mesh = shard
		chip.material_override = metals[0 if i%3 else 1]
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
	stone.position.y = _rest + unit*up*minf(0.071*_lift,0.078) / maxf(1.0,(view as SpecView)._zoom_to)
	var gravity := Input.get_gravity()
	var target := Vector2(sin(seconds*0.82),sin(seconds*1.52))*0.52
	if gravity.length_squared() > 0.25:
		if _gravity == Vector3.ZERO: _gravity = gravity
		_gravity = _gravity.lerp(gravity,1.0-exp(-0.33*dt))
		target = Vector2(gravity.x-_gravity.x,gravity.z-_gravity.z).limit_length(3.0)*0.33
	_lean = _lean.lerp(target,1.0-exp(-4.3*dt))
	var recoil := sin(age*10.0)*exp(-age*3.1)
	var shift := Vector2(3.5*_lean.x,-6.2*_lift+2.7*_lean.y-9.0*recoil)
	var roll := -0.024*_lean.x+0.009*recoil
	pose(card,shift,Vector2.ONE,roll)
	for halo in _halo_parts: pose(halo,shift,Vector2.ONE,roll)
	_placed = stone.position.y
	_flock.position = cam.to_local(stone.to_global(bounds.get_center()))
	_flock.visible = is_visible_in_tree() and _lift > 0.005
	for i in _chips.size():
		var a := _phase+float(i)*TAU/12.0
		var chip := _chips[i]
		var y := (0.066*sin(a)+0.085*cos(a))*_lift-0.296+0.254*_lift
		chip.position = unit*Vector3(cos(a)*(0.317+0.052*force),y,-sin(a)*0.31)
		chip.rotation = Vector3(a*2.1,a*3.1,a+float(i)*1.6)
		chip.scale = Vector3.ONE*unit*maxf(0.0001,_lift)*(0.019+0.008*(i%4))
	layers.set_all("lift",_lift)


func touch() -> void:
	if press(1.05): sound(1,-9.0,0.93+contact.x/width*0.15)


func paint() -> void:
	bezel()
	var age := seconds-cue_at
	if age < 1.0:
		var radius := 305.0*age
		tile(contact,Vector2.ONE*(radius+17.0),4.0,Color(1,1,1,1.0-age))
	if _lift > 0.08:
		for i in _chips.size():
			var a := project(stone.to_local(_chips[i].global_position))
			var b := project(stone.to_local(_chips[(i+1)%12].global_position))
			var gap := a.distance_to(b)
			if gap < 6.0 or minf(a.y,b.y) < 64.0 or maxf(a.y,b.y)>rim-7: continue
			var flash := pow(maxf(0.0,sin(2.4*seconds-i*0.52)),8.0)
			var power := _lift*(flash*0.61+pulse(age,0.0,0.14,0.38,1.23))
			if power>0.04: tile((a+b)*0.5,Vector2(gap*0.5,9),6.0,Color(1,1,1,power),(b-a).angle())
	for i in 32:
		var u := fposmod(i*0.713+seconds*(0.19+0.023*(i%5)),1.0)
		var x := width*(0.5+0.41*sin(i*8.15+u*0.52))
		tile(Vector2(x,rim*(0.956-u*0.79)),Vector2(2.5,8.0+12.0*u),2.0,Color(1,1,1,sin(u*PI)*_lift))


func _exit_tree() -> void:
	if is_instance_valid(stone) and stone.position.y == _placed: stone.position.y = _rest
	if is_instance_valid(_flock): _flock.queue_free()
	super._exit_tree()
