extends Node3D
## A right hand in units of the lap radius, origin on the wooden grip.
## Its parent supplies the orbit. Only the water above the knuckles lags.
signal dripped

const WATER := preload("res://shaders/pit_water.gdshader")
const FORM := "res://assets/cabinet3d/pit_water.glb"
const TIP := Vector3(-.184, .638, -.132)
const DRIP := Vector3(-.025, -.119, .017)
const RELEASE := .26
const RETURN := 2.81
const SOUND := 1.62
# A pair from each finger, then the heavier water from the palm and
# the last narrow thread. XYZ start inside the open hand, W is radius.
const BEADS: Array[Vector4] = [
	Vector4(-.154,.072,.213,.034), Vector4(-.117,.067,.115,.029),
	Vector4(-.051,.045,.243,.038), Vector4(-.045,.084,.144,.024),
	Vector4(.051,.063,.254,.032), Vector4(.048,.081,.133,.042),
	Vector4(.155,.066,.213,.036), Vector4(.132,.093,.112,.026),
	Vector4(.199,-.011,-.173,.037), Vector4(.149,.067,-.122,.027),
	Vector4(-.108,.109,-.013,.051), Vector4(-.032,.138,.025,.060),
	Vector4(.087,.150,.023,.042), Vector4(.102,.104,-.066,.054),
	Vector4(-.018,.116,-.099,.071), Vector4(-.123,.171,-.105,.037),
	Vector4(.014,.211,-.113,.031), Vector4(-.083,.243,-.149,.066),
	Vector4(-.161,.276,-.203,.049), Vector4(-.231,.304,-.173,.064),
	Vector4(-.246,.366,-.229,.029), Vector4(-.283,.404,-.182,.041),
	Vector4(-.275,.454,-.165,.019), Vector4(-.248,.521,-.143,.023),
	Vector4(-.219,.570,-.138,.046),
]

var surface := ShaderMaterial.new()
var _time := 0.0
var _lag := Vector3.ZERO
var _grip: MeshInstance3D
var _drops := MultiMesh.new()
var _reach := Vector3.ZERO
var _touch := -1.0
var _loose := Vector3.ZERO


func fill(night: int, sediment: Texture2D) -> void:
	surface.shader = WATER
	surface.set_shader_parameter("night", night)
	surface.set_shader_parameter("sediment", sediment)
	var form := (load(FORM) as PackedScene).instantiate() as Node3D
	add_child(form)
	_grip = form.get_node("Grip") as MeshInstance3D
	_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grip.material_override = surface
	var bead := SphereMesh.new()
	bead.radial_segments = 14
	bead.rings = 8
	bead.radius = 1.0
	bead.height = 2.0
	_drops.mesh = bead
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_custom_data = true
	_drops.instance_count = 4 + BEADS.size()
	for i in _drops.instance_count:
		_drops.set_instance_custom_data(i, Color(.5, i * .17, 0.0, 1.0))
	var beads := MultiMeshInstance3D.new()
	beads.multimesh = _drops
	beads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beads.material_override = surface
	add_child(beads)
	# Submit both vertex formats to the main viewport at opening, while
	# the bench is still clipped, to avoid compiling on the first turn.
	_grip.extra_cull_margin = 7.
	beads.extra_cull_margin = 7.
	await RenderingServer.frame_post_draw
	_grip.extra_cull_margin = .23
	beads.extra_cull_margin = .0


func touch(cam: Camera3D, at: Vector2) -> bool:
	if _touch >= 0.0 or not is_visible_in_tree(): return false
	var bend := to_global(Vector3(-.18,.29,-.19) + .29*_reach)
	var tip := to_global(TIP + _reach)
	# Don't project a segment across the eye plane when facing another
	# wall. Its ends could otherwise span the entire screen.
	if not (cam.is_position_in_frustum(global_position) or cam.is_position_in_frustum(bend)
			or cam.is_position_in_frustum(tip)): return false
	# A fingertip's allowance around the projected moving silhouette,
	# even when the grip itself is only a few points wide.
	var a := cam.unproject_position(global_position)
	var b := cam.unproject_position(bend)
	var c := cam.unproject_position(tip)
	var width := cam.unproject_position(global_position + cam.global_basis.x * global_basis.x.length()).distance_to(a)
	var palm := Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at)
	var wrist := Geometry2D.get_closest_point_to_segment(at, b, c).distance_to(at)
	if palm > maxf(15., .21*width) and wrist > maxf(12., .11*width): return false
	_touch = 0.0
	_loose = position
	return true


func released() -> bool:
	return _touch >= RELEASE and _touch < RETURN


func turn(dt: float, handle: Vector3, arm: Vector3, velocity: float) -> void:
	_time += dt
	position = handle
	var lift := 0.0
	var melt := 0.0
	if _touch >= 0.0:
		if _touch < RELEASE: _loose = handle
		if _touch < SOUND and _touch + dt >= SOUND: dripped.emit()
		_touch += dt
		lift = smoothstep(RELEASE, .63, _touch) * (1.0 - smoothstep(2.03, 2.70, _touch))
		melt = smoothstep(.44, 1.10, _touch) * (1.0 - smoothstep(1.86, 2.59, _touch))
		var recoil := Vector3(-.083, .241 + .083*melt, -.062)
		position = handle.lerp(_loose + recoil, lift)
		if _touch >= 3.03: _touch = -1.0
		surface.set_shader_parameter("touched", _touch)
		surface.set_shader_parameter("melt", melt)
		_grip.visible = melt < .995
	# Average the last part of the orbit, not the angle. At the top and
	# bottom the loose water continues the preceding stroke.
	if _lag == Vector3.ZERO: _lag = handle
	_lag = _lag.lerp(position, 1.0 - exp(-4.5 * dt))
	var pressure := clampf(arm.z * velocity * 1.65, -1.0, 1.0)
	rotation.x = lerpf(-.06 - arm.y * velocity * .31 + .028 * sin(_time * 2.3), -.24, lift)
	var trail := _lag - position
	_reach = Vector3(.037*sin(2.4*_time-4.1) - .38*trail.y, .81*trail.y, 1.17*trail.z - .041*sin(_time*1.6-2.6))
	surface.set_shader_parameter("reach", _reach)
	surface.set_shader_parameter("pressure", pressure)
	surface.set_shader_parameter("seconds", _time)
	surface.set_shader_parameter("axle", basis.transposed() * (handle - position - arm))
	_suspend(melt)


func _bead(i: int, centre: Vector3, radius: float, stretch: float, tilt := 0.0) -> void:
	radius = maxf(radius, .0001)
	var width := radius / sqrt(stretch)
	var shape := Basis.from_scale(Vector3(width, radius * stretch, width))
	if tilt != 0.: shape = Basis(Vector3.BACK, tilt) * shape
	_drops.set_instance_transform(i, Transform3D(shape, centre))


func _suspend(melt: float) -> void:
	# Three beads hang, each following the one below a little late.
	var up := basis.transposed() * Vector3.UP
	for i in 3:
		var phase := _time * 2.47 - i * .67
		var high := .074 + .094*i + .012*sin(phase)
		var side := Vector3(.019 + .021*sin(phase), 0., .018*cos(phase)) * (1.0 + .71*i)
		_bead(i, TIP + _reach + up*high + side, .032 - .007*i, 1.07 + .12*sin(phase))
	if melt > 0.0:
		_scatter(melt, up)
		return
	# The one under the ring finger yields to gravity, then reverses.
	var t := fposmod(_time, 6.61)
	var shrink := smoothstep(.0,.42,_touch) * (1.-smoothstep(2.73,3.,_touch))
	_drops.visible_instance_count = 3 if t > 1.63 else 4
	if t > 1.63: return
	var swell := smoothstep(.0, .51, t) * (1.0 - smoothstep(1.37, 1.63, t)) * (1.0-shrink)
	var fall := smoothstep(.42, .98, t) * (1.0 - smoothstep(1.11, 1.54, t)) * (1.0-shrink)
	var stream := sin(PI * fall)
	var at := DRIP - up*(.017*swell+.148*fall) + (_lag-position)*.44*fall
	_bead(3, at, .027*swell, 1.0+.72*stream+.23*swell)


func _scatter(melt: float, up: Vector3) -> void:
	_drops.visible_instance_count = _drops.instance_count
	var fall := smoothstep(1.07, SOUND, _touch)
	var below := Vector3(-.06, .105, .078) - up*(.23*melt + 1.43*fall*fall)
	_bead(3, below, .042*smoothstep(.15,.43,melt)*(1.-smoothstep(.75,1.,fall)), 1.21+1.39*fall)
	for i in BEADS.size():
		var seed_ := BEADS[i]
		var p := Vector3(seed_.x, seed_.y, seed_.z)
		var phase := i * 2.39996
		var depart := .018*i + .53*maxf(0., p.y-.05)
		var size_ := smoothstep(depart, depart+.21, melt)
		var spread := smoothstep(depart, 1., melt)
		var side := Vector3(cos(phase), .86*sin(phase), sin(1.53*phase))
		var drift := Vector3(.031*sin(_time*2.7+phase), .057*cos(_time*2.1+phase), .0)
		p += _reach*smoothstep(.08,.63,p.y)
		p += spread * (side*(.21 - 1.34*seed_.w) + drift + .43*(p-Vector3(0.,.26,.0)))
		var stretch := 1.10 + .14*sin(phase+_time*4.) + .51*sin(PI*spread)
		var tilt := .41*sin(phase)*sin(PI*spread) + .16*sin(phase+_time*2.7)
		_bead(4+i, p, size_*seed_.w, stretch, tilt)
