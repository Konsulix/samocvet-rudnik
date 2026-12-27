extends Node3D
## A right hand in units of the lap radius, origin on the wooden grip.
## Its parent supplies the orbit. Only the water above the knuckles lags.
const WATER := preload("res://shaders/pit_water.gdshader")
const FORM := "res://assets/cabinet3d/pit_water.glb"
const TIP := Vector3(-.184, .638, -.132)
const DRIP := Vector3(-.025, -.119, .017)

var surface := ShaderMaterial.new()
var _time := 0.0
var _lag := Vector3.ZERO
var _grip: MeshInstance3D
var _drops := MultiMesh.new()
var _reach := Vector3.ZERO


func fill(night: int, sediment: Texture2D) -> void:
	surface.shader = WATER
	surface.set_shader_parameter("night", night)
	surface.set_shader_parameter("sediment", sediment)
	var form := (load(FORM) as PackedScene).instantiate() as Node3D
	add_child(form)
	_grip = form.get_node("Grip") as MeshInstance3D
	_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grip.material_override = surface
	_grip.extra_cull_margin = .14
	var bead := SphereMesh.new()
	bead.radial_segments = 14
	bead.rings = 8
	bead.radius = 1.0
	bead.height = 2.0
	_drops.mesh = bead
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_custom_data = true
	_drops.instance_count = 4
	for i in _drops.instance_count:
		_drops.set_instance_custom_data(i, Color(.5, i * .17, 0.0, 1.0))
	var beads := MultiMeshInstance3D.new()
	beads.multimesh = _drops
	beads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beads.material_override = surface
	add_child(beads)


func turn(dt: float, handle: Vector3, arm: Vector3, velocity: float) -> void:
	_time += dt
	position = handle
	# Average the last part of the orbit, not the angle. At the top and
	# bottom the loose water continues the preceding stroke.
	if _lag == Vector3.ZERO: _lag = handle
	_lag = _lag.lerp(handle, 1.0 - exp(-4.5 * dt))
	var pressure := clampf(arm.z * velocity * 1.65, -1.0, 1.0)
	rotation.x = -.06 - arm.y * velocity * .31 + .028 * sin(_time * 2.3)
	var trail := _lag - handle
	_reach = Vector3(.037*sin(2.4*_time-4.1) - .38*trail.y, .81*trail.y, 1.17*trail.z - .041*sin(_time*1.6-2.6))
	surface.set_shader_parameter("reach", _reach)
	surface.set_shader_parameter("pressure", pressure)
	surface.set_shader_parameter("seconds", _time)
	surface.set_shader_parameter("axle", basis.transposed() * -arm)
	_suspend()


func _bead(i: int, centre: Vector3, radius: float, stretch: float) -> void:
	radius = maxf(radius, .0001)
	var width := radius / sqrt(stretch)
	var shape := Basis.from_scale(Vector3(width, radius * stretch, width))
	_drops.set_instance_transform(i, Transform3D(shape, centre))


func _suspend() -> void:
	# Three beads hang, each following the one below a little late.
	var up := basis.transposed() * Vector3.UP
	for i in 3:
		var phase := _time * 2.47 - i * .67
		var high := .074 + .094*i + .012*sin(phase)
		var side := Vector3(.019 + .021*sin(phase), 0., .018*cos(phase)) * (1.0 + .71*i)
		_bead(i, TIP + _reach + up*high + side, .032 - .007*i, 1.07 + .12*sin(phase))
	# The one under the ring finger yields to gravity, then reverses.
	var t := fposmod(_time, 6.61)
	_drops.visible_instance_count = 3 if t > 1.63 else 4
	if t > 1.63: return
	var swell := smoothstep(.0, .51, t) * (1.0 - smoothstep(1.37, 1.63, t))
	var fall := smoothstep(.42, .98, t) * (1.0 - smoothstep(1.11, 1.54, t))
	var stream := sin(PI * fall)
	var at := DRIP - up*(.017*swell+.148*fall) + (_lag-position)*.44*fall
	_bead(3, at, .027*swell, 1.0+.72*stream+.23*swell)
