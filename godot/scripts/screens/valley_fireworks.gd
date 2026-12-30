extends SubViewport
## Additive light for the arch alone. One instanced draw per active shell.
## Positions are in milliradians from the garden's neighbouring valley.
const SPARKS := preload("res://shaders/valley_sparks.gdshader")
const ECHO := preload("res://assets/audio/sfx/valley_firework.wav")
const TRAIL := 20
const SHELLS := [
	# time, centre, colour, spread, long willow tails, pitch, sound delay
	[.68, Vector2(-96,85), Color("ffac43"), 1.07, true, .92, .48],
	[1.98, Vector2(102,84), Color("57cfff"), .96, false, 1.09, .59],
	[3.18, Vector2(-55,102), Color("ff456a"), .82, false, 1.01, .53],
	[4.62, Vector2(95,72), Color("4bffad"), 1.12, true, .86, .51],
	[4.94, Vector2(-102,58), Color("ff953a"), .98, false, 1.14, .61],
	[5.50, Vector2(51,99), Color("ffe6a1"), 1.16, true, .84, .45],
]
const LIFETIME := 2.85
var _shells: Array[MultiMeshInstance2D] = []
var _previous := 0.0
var echoes := 0

func setup(boss: bool) -> float:
	size = Vector2i(640,480)
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = UPDATE_DISABLED
	var black := ColorRect.new()
	black.size = Vector2(size)
	black.color = Color.BLACK
	add_child(black)
	var rng := RandomNumberGenerator.new()
	rng.seed = 57239
	for i in (SHELLS.size() if boss else 1):
		var shell := MultiMeshInstance2D.new()
		var data: Array = SHELLS[i]
		var mat := ShaderMaterial.new()
		mat.shader = SPARKS
		mat.set_shader_parameter("tint",data[2])
		mat.set_shader_parameter("willow",data[4])
		var centre: Vector2 = data[1]
		shell.position = Vector2(size)*.5 + Vector2(centre.x,-centre.y)
		shell.material = mat
		shell.multimesh = _seeds(rng,float(data[3]))
		shell.hide()
		add_child(shell)
		_shells.append(shell)
	return float(SHELLS[_shells.size()-1][0])+LIFETIME

# Project a sphere of embers. A slower, separately coloured heart and
# several clusters of fine delayed glitter sit inside the outer shell.
func _seeds(rng: RandomNumberGenerator, spread: float) -> MultiMesh:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh.mesh = quad
	mesh.custom_aabb = AABB(Vector3(-240,-240,-1),Vector3(480,600,2))
	mesh.instance_count = 177*TRAIL
	for i in 177:
		var az := rng.randf_range(0.,TAU)
		var z := rng.randf_range(-1.,1.)
		var projected := sqrt(1.-z*z)/(1.+z*.14)
		var speed := rng.randf_range(133.,182.) * projected * spread
		var v := Vector2.from_angle(az)*speed
		var h := rng.randf()
		var kind := 0 if i < 96 else (1 if i < 132 else 2)
		if i == 176: kind = 3
		if kind == 1: v *= .49
		for j in TRAIL:
			var idx := i*TRAIL+j
			mesh.set_instance_transform_2d(idx,Transform2D.IDENTITY)
			mesh.set_instance_custom_data(idx,Color(v.x,v.y,h+float(kind),float(j)))
	return mesh

func advance(t: float) -> void:
	for i in _shells.size():
		var data: Array = SHELLS[i]
		var age := t-float(data[0])
		var shell := _shells[i]
		shell.visible = age >= -.68 and age < LIFETIME
		if shell.visible:
			(shell.material as ShaderMaterial).set_shader_parameter("age",age)
		var heard := float(data[0])+float(data[6])
		if _previous < heard and t >= heard:
			if not Save.d.get("mute",false) and t-heard < .15:
				Sfx.amb_bus()
				var p := AudioStreamPlayer.new()
				p.bus = Sfx.AMB_BUS
				p.stream = ECHO
				p.pitch_scale = float(data[5])
				p.volume_db = 2.0 if i < 3 else 0.0
				get_parent().add_child(p)
				p.finished.connect(p.queue_free)
				p.play()
				if p.playing: echoes += 1
	_previous = t
	render_target_update_mode = UPDATE_ONCE
