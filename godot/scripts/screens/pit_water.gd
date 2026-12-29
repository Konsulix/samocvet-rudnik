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
# A slow rain upwards, of the hand's own water. The swollen end of the
# wrist is drawn up, its neck closes and it goes; the stump springs back
# and the arm fills it again. Between, the back of the hand lets go of
# smaller ones. The same places as in pit_water.gdshader.
const RAIN := 18
const LOBE := Vector3(-.229, .567, -.138)
const FILL := 1.45
const DRAW := 1.25
const SWELL := 1.05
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
var _rain: Array[Dictionary] = []     # {at (in the wheel's space), t, size, life, rise, phase, murk, held}
var _stage := "hold"                  # of the end of the wrist: fill, hold, draw
var _stage_t := 0.0
var _stage_for := .5
var _tip := 1.0
var _to_top := 9.0                    # seconds till the hand is at the top of its circle
var _round := 4.9                     # and a whole turn
var _neck := 0.0
var _lift := 0.0
var _since := 9.0                     # seconds from the last parting: the stump's recoil
var _back: Array[Vector3] = []        # where the arm can let go: points on its upper side
var _mound := Vector3.ZERO
var _mound_t := -1.1                  # below 0 - the wait
var _bead_of := {}
var _crown := {}
var _dice := RandomNumberGenerator.new()


func fill(night: int, sediment: Texture2D) -> void:
	surface.shader = WATER
	surface.set_shader_parameter("night", night)
	surface.set_shader_parameter("sediment", sediment)
	var form := (load(FORM) as PackedScene).instantiate() as Node3D
	add_child(form)
	_grip = form.get_node("Grip") as MeshInstance3D
	_grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grip.material_override = surface
	var arrays := _grip.mesh.surface_get_arrays(0)
	var points := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var normals := arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var parts := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	for i in points.size():
		if parts[i].y > .5 or normals[i].y < .62 or points[i].y < .12 or points[i].y > .40: continue
		if _back.all(func(q: Vector3) -> bool: return q.distance_to(points[i]) > .065): _back.append(points[i])
	var bead := SphereMesh.new()
	bead.radial_segments = 14
	bead.rings = 8
	bead.radius = 1.0
	bead.height = 2.0
	_drops.mesh = bead
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_custom_data = true
	_drops.instance_count = RAIN + 1 + BEADS.size()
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
	Sfx.play("cab_touch")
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
	# Water parts as the hand goes over the top: then it sinks away from
	# what it has let go. On the way up it would run into its own drops.
	var pace := maxf(velocity, .35)
	_round = TAU / pace
	_to_top = fposmod(atan2(arm.y, arm.z) - PI*.5, TAU) / pace
	_climb(dt)
	_suspend(melt)


func _bead(i: int, centre: Vector3, radius: float, stretch: float, tilt := 0.0) -> void:
	radius = maxf(radius, .0001)
	var width := radius / sqrt(stretch)
	var shape := Basis.from_scale(Vector3(width, radius * stretch, width))
	if tilt != 0.: shape = Basis(Vector3.BACK, tilt) * shape
	_drops.set_instance_transform(i, Transform3D(shape, centre))


func _climb(dt: float) -> void:
	if dt <= 0.0: return
	var up := basis.transposed() * Vector3.UP
	if _time <= dt * 1.5:
		# Some are on their way already when the room is entered.
		_dice.seed = 41
		var from := position + basis*(LOBE + _reach)
		for i in 7:
			var d := _drop(from + Vector3(.05*sin(i*2.4), .16 + .15*i, .04*cos(i*1.9)), _dice.randf_range(.014,.036))
			d.t = .8 + .85*i
			d.murk = 0.0
			_rain.append(d)
	var whole := _touch < 0.0
	_wrist(dt, up, whole)
	_arm(dt, up, whole)
	for d: Dictionary in _rain.duplicate():
		if d.held or d.erase("fresh"): continue
		d.t = float(d.t) + dt
		d.murk = maxf(0., float(d.murk) - dt*.75)
		var age := float(d.t)
		if age >= float(d.life):
			_rain.erase(d)
			continue
		var at := d.at as Vector3
		var phase := float(d.phase)
		# Ease from the velocity of the moving wrist to free buoyant drift.
		if d.has("velocity"):
			var carry := exp(-age*5.5)
			at += (d.velocity as Vector3)*dt*carry
			if carry < .001: d.erase("velocity")
		at.y += dt * float(d.rise) * (.30 + .70*smoothstep(0., 1.6, age))
		at.x += dt * .017*sin(age*1.31 + phase)
		at.z += dt * .019*cos(age*1.07 + 1.7*phase)
		d.at = at


# The end of the wrist: filled from the arm, held, drawn up, parted.
func _wrist(dt: float, up: Vector3, whole: bool) -> void:
	_stage_t += dt
	_since += dt
	var flow := -1.0
	if not whole:
		_detach(_crown)
		_crown = {}
		# Touched: it runs together first, and starts anew with the hand.
		_neck = move_toward(_neck, 0., dt*5.)
		_lift = move_toward(_lift, 0., dt*.5)
		_tip = move_toward(_tip, 1., dt*3.)
		_stage = "hold"
		_stage_t = 0.0
		_stage_for = .7
	elif _stage == "fill":
		var k := minf(1., _stage_t/FILL)
		_tip = smoothstep(.34, 1., k)
		_neck = 1.-smoothstep(.04,.62,k)
		_lift = -.038*exp(-4.6*_since)*sin(12.*_since)
		flow = lerpf(.13, .60, smoothstep(0.,1.,k))
		if k >= 1.: _turn_to("hold", _dice.randf_range(.10,.35) if _dice.randf() < .5 else _dice.randf_range(.6,1.5))
	elif _stage == "hold":
		_tip = 1.; _neck = 0.; _lift = 0.
		if _stage_t >= _stage_for and _to_top < DRAW - .10 and _to_top > DRAW - .55: _turn_to("draw", DRAW)
	else:
		var k := minf(1., _stage_t/DRAW)
		# Grow the free surface inside the swollen wrist before the neck
		# narrows. Keep the same bead and velocity through the handoff.
		var part := smoothstep(.60,1.,k)
		_lift = .055*k*k*(1.-part)
		_neck = smoothstep(.12,.94,k)
		_tip = 1.-smoothstep(.71,.99,k)
		if k >= .38:
			var local := LOBE + up*(.055*k*k+.036*part)
			var at := position + basis*(local + smoothstep(.08,.634,local.y)*_reach)
			if _crown.is_empty():
				_crown = _drop(at,.0445)
				_crown.life = 7.9
				_crown.rise = .150
				_rain.append(_crown)
			_follow(_crown, at, smoothstep(.38,.79,k), dt)
		if k >= 1.:
			_detach(_crown)
			_crown = {}
			_since = 0.
			_turn_to("fill", FILL)
	surface.set_shader_parameter("thread", smoothstep(.55,.82,_stage_t/DRAW)*(1.-smoothstep(.88,1.,_stage_t/DRAW)) if _stage == "draw" else 0.)
	surface.set_shader_parameter("lobe", Vector4(_tip, _neck, _lift, flow))
	surface.set_shader_parameter("upward", up)


func _turn_to(stage: String, seconds_: float) -> void:
	_stage = stage
	_stage_t = 0.0
	_stage_for = seconds_


# The upper side of the arm: a place swells, a drop rises out of it.
func _arm(dt: float, up: Vector3, whole: bool) -> void:
	_mound_t += dt
	var tall := 0.0
	if not whole:
		if _bead_of.size():
			_detach(_bead_of)
			_bead_of = {}
		_mound_t = -.8
	elif _mound_t >= 0.0 and _bead_of.is_empty() and _mound_t < .1 and not _sinking(SWELL): _mound_t = 0.0
	elif _mound_t >= 0.0 and not _back.is_empty():
		if _bead_of.is_empty() and _mound_t < SWELL and _rain.size() < RAIN - 3:
			_mound = _back[_dice.randi() % _back.size()]
			_bead_of = _drop(position, _dice.randf_range(.018,.028))
			_rain.append(_bead_of)
		var k := _mound_t / SWELL
		if k < 1.0:
			tall = .058*smoothstep(0.,.92,k)
			if _bead_of.size():
				var local := _mound + up*(-.020 + .095*smoothstep(.30,1.,k))
				var sway := smoothstep(.08,.634,local.y)*_reach
				_follow(_bead_of, position + basis*(local+sway), smoothstep(.12,.72,k), dt)
		else:
			if _bead_of.size():
				_detach(_bead_of)
				_bead_of = {}
			var after := _mound_t - SWELL
			tall = .058*exp(-7.*after)*cos(15.*after)
			if after > .45: _mound_t = -_dice.randf_range(.0,.45)
	surface.set_shader_parameter("mound", Vector4(_mound.x, _mound.y, _mound.z, tall))


# Will the hand be on its way down this many seconds from now?
func _sinking(ahead: float) -> bool:
	var past := fposmod(ahead - _to_top, _round)
	return past > .10 and past < _round*.40


func _follow(d: Dictionary, at: Vector3, growth: float, dt: float) -> void:
	if d.held:
		var v := (at - (d.at as Vector3))/dt
		d.velocity = (d.velocity as Vector3).lerp(v,1.-exp(-dt*24.))
	else:
		d.velocity = Vector3.ZERO
	d.held = true
	d.at = at
	d.grown = growth


func _detach(d: Dictionary) -> void:
	if d.is_empty(): return
	if float(d.grown) < .1:
		_rain.erase(d)
		return
	d.held = false
	d.fresh = true
	d.velocity = (d.velocity as Vector3).limit_length(.65)


func _drop(at: Vector3, size_: float) -> Dictionary:
	return {at = at, t = 0.0, size = size_, life = _dice.randf_range(5.0,7.0), rise = _dice.randf_range(.135,.185),
		phase = _dice.randf()*TAU, murk = 1.0, held = false, grown = 1.0}


func _suspend(melt: float) -> void:
	var up := basis.transposed() * Vector3.UP
	var back := basis.transposed()
	for i in RAIN:
		if i >= _rain.size():
			_bead(i, TIP, 0., 1.)
			continue
		var d := _rain[i]
		var age := float(d.t)
		var k := age / float(d.life)
		# Still long from the parting, trembling, then a drop with its thin end below.
		var long := 1.26 + .42*exp(-2.6*age) + .13*exp(-1.1*age)*sin(age*11.) + .07*sin(age*2.9 + float(d.phase))
		if d.has("velocity"): long = lerpf(1.22,long,smoothstep(.0,.14,age))
		_bead(i, back*((d.at as Vector3)-position), float(d.size)*float(d.grown)*(1.-smoothstep(.22,1.,k)), long, PI)
		_drops.set_instance_custom_data(i, Color(.5, fposmod(float(d.phase),1.), float(d.murk), 1.))
	if melt > 0.0:
		_scatter(melt, up)
		return
	# The one under the ring finger yields to gravity, then reverses.
	var t := fposmod(_time, 6.61)
	var shrink := smoothstep(.0,.42,_touch) * (1.-smoothstep(2.73,3.,_touch))
	_drops.visible_instance_count = RAIN if t > 1.63 else RAIN+1
	if t > 1.63: return
	var swell := smoothstep(.0, .51, t) * (1.0 - smoothstep(1.37, 1.63, t)) * (1.0-shrink)
	var fall := smoothstep(.42, .98, t) * (1.0 - smoothstep(1.11, 1.54, t)) * (1.0-shrink)
	var stream := sin(PI * fall)
	var at := DRIP - up*(.017*swell+.148*fall) + (_lag-position)*.44*fall
	_bead(RAIN, at, .027*swell, 1.0+.72*stream+.23*swell)


func _scatter(melt: float, up: Vector3) -> void:
	_drops.visible_instance_count = _drops.instance_count
	var fall := smoothstep(1.07, SOUND, _touch)
	var below := Vector3(-.06, .105, .078) - up*(.23*melt + 1.43*fall*fall)
	_bead(RAIN, below, .042*smoothstep(.15,.43,melt)*(1.-smoothstep(.75,1.,fall)), 1.21+1.39*fall)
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
		_bead(RAIN+1+i, p, size_*seed_.w, stretch, tilt)
