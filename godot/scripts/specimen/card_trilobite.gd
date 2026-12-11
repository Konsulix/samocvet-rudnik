class_name CardTrilobite
extends Control
## (11.12) The awakened trilobite's card (decided with the user: the hunter and the deep-sea glow were no legends; one
## strong one instead). A living trilobite — the fossil's own kind and keeping, its legs walking — comes out from under
## the info panel's lip and walks the panel: the slate turns to soft silt (shaders/card_tri_silt.gdshader, over the
## slate, under the words), and the furrow it ploughs, two lobes of leg scratches as a Cruziana, hardens into stone
## behind it. A finger near it — it rolls up into a ball, lies a while, unrolls and scurries off; now and then the
## shadow of a hunter glides over the panel and it freezes, rolling up if it passes over. After a while it goes back
## under the lip; a tap on the stone calls it out again. Its body is a 3D model of SpecTrilobite in its own layer over
## the card (a camera looking down on it), clipped to the panel.

const PX := 2.5                 # the layer's pixels a point
const PITCH := 0.55             # how far the camera leans from straight down (a little of its height shows)
var SIZE := 66.0                # its length on the card (pt): a third of the panel's width (_process)
const EXT := 2.8                # the layer reaches up under the brass ribbon over the panel (its middle line)
const SPEED := 20.0             # pt/s
const TURN := 1.7               # rad/s
const OUT := [20.0, 30.0]       # how long it stays out
const AWAY := [7.0, 12.0]       # how long under the lip between outings
const STEP := 3.5               # a furrow point every so many points walked
const NPT := 128

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var data: Dictionary            # {f, rock} from the stone

var _vp: SubViewport
var _clip: Control
var _rect: TextureRect
var _bug: Node3D                # its body, scaled to SIZE
var _legs: Array = []           # [pivot, i, side, antenna]
var _mats: Array = []
var _silt: ColorRect
var _sm: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _state := "away"
var _until := 2.5
var _pos := Vector2.ZERO        # panel space (pt)
var _hd := Vector2.DOWN
var _tgt := Vector2.ZERO
var _spd := 0.0
var _gait := 0.0
var _pause := 0.0
var _spin := 0.0
var _nz := 0.0
var _ph := 0.0
var _stop_in := 4.0
var _gap_in := 60.0
var _roll := 0.0
var _roll_to := 0.0
var _flee := 0.0
var _flee_from := Vector2.ZERO
var _pts: Array = []            # Vector4: x, y, born (-1 a new path), length so far
var _walked := 0.0
var _last := Vector2.INF
var _silt_k := 0.0
var _hunt := {}                 # {p, d, t} the hunter's shadow crossing
var _hunt_next := 0.0
var test_tap := -1.0
var test_hunt := -1.0

static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	var h: Node3D = p if p.has_meta("awaken") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("awaken"):
				h = n as Node3D
				break
	if h == null: return
	var ct := CardTrilobite.new()
	ct.card = card_
	ct.view = view_
	ct.info = info_
	ct.find = p
	ct.data = h.get_meta("awaken")
	card_.add_child(ct)
	# under the info panel's brass ribbon (it comes out from under it)
	var rim := card_.get_node_or_null("InfoRim")
	if rim: card_.move_child(ct, rim.get_index())

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("tri_every="): _until = float(ar.get_slice("=", 1))
		if ar.begins_with("tri_tap="): test_tap = float(ar.get_slice("=", 1))
		if ar.begins_with("tri_hunt="): test_hunt = float(ar.get_slice("=", 1))
	# the silt and the furrows: over the slate, under the words
	_silt = ColorRect.new()
	_silt.color = Color.WHITE
	_silt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sm = ShaderMaterial.new()
	_sm.shader = preload("res://shaders/card_tri_silt.gdshader")
	_silt.material = _sm
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	hold.add_child(_silt)
	tree_exiting.connect(func() -> void: if is_instance_valid(hold): hold.queue_free())
	# its layer over the panel
	_clip = Control.new()
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.clip_contents = true
	add_child(_clip)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, cos(PITCH), sin(PITCH)) * 400.0
	cam.near = 1.0
	cam.far = 1000.0
	_vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	# a sky for its shell to shine with (not drawn: the background is clear)
	var sky := Sky.new()
	var sk := ProceduralSkyMaterial.new()
	sk.sky_top_color = Color(0.55, 0.6, 0.7)
	sk.sky_horizon_color = Color(0.6, 0.55, 0.5)
	sk.ground_bottom_color = Color(0.15, 0.13, 0.12)
	sk.ground_horizon_color = Color(0.4, 0.36, 0.32)
	sky.sky_material = sk
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-1.0, 0.7, 0)
	key.light_color = Color(1.0, 0.94, 0.84)
	key.light_energy = 2.0
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.35, PI + 0.5, 0)
	rim.light_color = Color(0.6, 0.75, 1.0)
	rim.light_energy = 0.6
	_vp.add_child(rim)
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_clip.add_child(_rect)
	_build()
	_rect.visible = false

## the living one: the fossil's own genus and keeping, its legs and antennae, on its own pivot
func _build() -> void:
	var f: Dictionary = (data.f as Dictionary).duplicate(true)
	f.show = "matrix"
	f.fx = ""
	f.keep = maxf(float(f.get("keep", 1.0)), 0.9)
	var rock := String(data.get("rock", "slate"))
	var sm := SpecTrilobite.mat(f, 0, rock)
	var em := SpecTrilobite.mat(f, 1, rock)
	for m: ShaderMaterial in [sm, em]:
		m.set_shader_parameter("dirt_k", 0.08)
	_mats = [sm, em]
	_bug = Node3D.new()
	_vp.add_child(_bug)
	var body := Node3D.new()
	_bug.add_child(body)
	SpecTrilobite.animal(f, body, sm, em, 0.0)
	_legs = SpecTrilobite.legs(f, body, sm)

func _pr() -> Rect2:
	return card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)

## a point of the panel (pt, from its top left) in the layer's world
func _w(p: Vector2, ps: Vector2) -> Vector3:
	return Vector3(p.x - ps.x * 0.5, 0.0, (p.y - ps.y * 0.5) / cos(PITCH))

func _process(dt: float) -> void:
	if not is_instance_valid(info) or not is_instance_valid(card): return
	_t += dt
	var pr := _pr()
	var ps := pr.size
	SIZE = clampf(minf(ps.x * 0.3, _floor() * 0.62), 60.0, 120.0)
	size = card.size
	# (11.12, the user: it was cut off by a straight line across the slate) the layer reaches up under the brass
	# ribbon over the panel: it comes out from under the ribbon, drawn over it (this layer is under the card's rim)
	var ls := ps + Vector2(0, EXT)
	_clip.position = pr.position - Vector2(0, EXT)
	_clip.size = ls
	_rect.size = ls
	_silt.size = info.size
	var px := Vector2i(maxi(8, int(ls.x * PX)), maxi(8, int(ls.y * PX)))
	if _vp.size != px: _vp.size = px
	var cam := _vp.get_camera_3d()
	cam.size = ls.y
	if test_tap > 0.0 and _t >= test_tap and _state != "away":
		test_tap = -1.0
		_poke(_pos + _hd * 4.0)
	if test_hunt > 0.0 and _t >= test_hunt and _state != "away":
		test_hunt = -1.0
		_hunt_next = 0.0
	_think(dt, ps)
	_hunter(dt, ps)
	# its body in the layer
	var out := _state != "away"
	_rect.visible = out
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if out else SubViewport.UPDATE_DISABLED
	if out:
		var dir := Vector3(_hd.x, 0.0, _hd.y).normalized()
		var bs := Basis.looking_at(-dir, Vector3.UP).scaled(Vector3.ONE * SIZE)
		_bug.transform = Transform3D(bs, _w(_pos + Vector2(0, EXT), ls) + Vector3(0, SIZE * 0.03, 0))
		var r := smoothstep(0.0, 1.0, _roll)
		for m: ShaderMaterial in _mats:
			m.set_shader_parameter("roll", r)
		_walk_legs(dt)
	# the silt comes the first time it walks out, and stays
	_silt_k = move_toward(_silt_k, 1.0 if _state != "away" or _silt_k > 0.0 else 0.0, dt * 0.7)
	_send(ps)

func _think(dt: float, ps: Vector2) -> void:
	_roll = move_toward(_roll, _roll_to, dt * (3.2 if _roll_to > _roll else 1.6))
	match _state:
		"away":
			if _t >= _until:
				_state = "out"
				_pos = Vector2(ps.x * _rng.randf_range(0.3, 0.7), -SIZE * 0.55)
				_ph = _rng.randf() * TAU
				_stop_in = _rng.randf_range(2.5, 5.0)
				_hd = Vector2(_rng.randf_range(-0.3, 0.3), 1.0).normalized()
				_tgt = Vector2(_pos.x + _rng.randf_range(-40, 40), ps.y * _rng.randf_range(0.35, 0.6))
				_until = _t + _rng.randf_range(OUT[0], OUT[1])
				_hunt_next = _t + _rng.randf_range(8.0, 13.0) if _hunt_next < _t else _hunt_next
				_last = Vector2.INF
				_roll = 0.0
				_roll_to = 0.0
		"out", "home":
			if _state == "out" and _t >= _until and _roll <= 0.0:
				_state = "home"
				_tgt = Vector2(clampf(_pos.x, SIZE, ps.x - SIZE), -SIZE * 0.9)
			if _roll_to > 0.0 or _roll > 0.02:
				_spd = 0.0
				return
			if _state == "out" and _pos.y < SIZE * 0.6:
				# coming out from under the ribbon: straight on in
				_hd = _hd.rotated(clampf(_hd.angle_to(Vector2(0.0, 1.0)), -1.0, 1.0) * dt)
				_spd = move_toward(_spd, SPEED * 0.8, dt * 40.0)
				_pos += _hd * _spd * dt
				_furrow()
				return
			_wander(dt, ps)
			_pos += _hd * _spd * dt
			_keep_in(ps)
			_furrow()
			if _state == "home" and _pos.y < -SIZE * 0.55:
				_state = "away"
				_until = _t + _rng.randf_range(AWAY[0], AWAY[1])

## (11.12, the user: its paths were pipes, straight with right angles) it wanders as a living thing: its heading
## drifts on a slow noise, now and then it stops to feel about, or turns on the spot; near an edge it bends away
## from it; fleeing, it runs from the finger; going home, it heads for the lip
func _wander(dt: float, ps: Vector2) -> void:
	if _pause > 0.0:
		_pause -= dt
		_spd = move_toward(_spd, 0.0, dt * 70.0)
		# turning on the spot, its legs still going
		if _spin != 0.0:
			_hd = _hd.rotated(_spin * dt)
			_spd = maxf(_spd, 4.0)
		return
	_spin = 0.0
	var tr := TURN
	var turn := 0.0
	if _flee > 0.0:
		_flee -= dt
		turn = _hd.angle_to(_pos - _flee_from) * 3.0
		tr *= 2.0
	elif _state == "home":
		turn = _hd.angle_to(_tgt - _pos) * 2.0
	else:
		_nz += dt
		turn = (sin(_nz * 0.9 + _ph) * 0.6 + sin(_nz * 0.37 + _ph * 2.0) * 0.8) * 1.1
		# bend away from the edges (and the buttons), the nearer the harder
		var lo := maxf(SIZE * 0.5, _floor() - SIZE * 0.4)
		var inset := SIZE * 0.85
		var push := Vector2.ZERO
		push.x += maxf(0.0, inset - _pos.x) - maxf(0.0, _pos.x - (ps.x - inset))
		push.y += maxf(0.0, inset * 0.6 - _pos.y) - maxf(0.0, _pos.y - (lo - SIZE * 0.1))
		if push.length() > 0.5:
			turn += _hd.angle_to(push) * clampf(push.length() / (SIZE * 0.4), 0.0, 1.0) * 3.0
		# now and then: a stop to feel about, or a turn on the spot
		_stop_in -= dt
		if _stop_in <= 0.0:
			_stop_in = _rng.randf_range(3.0, 7.0)
			_pause = _rng.randf_range(0.6, 1.8)
			if _rng.randf() < 0.4: _spin = (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(1.2, 2.2)
	_hd = _hd.rotated(clampf(turn, -tr, tr) * dt)
	var v := SPEED * (2.2 if _flee > 0.0 else 1.0) * (0.7 + 0.3 * sin(_nz * 1.7 + _ph))
	_spd = move_toward(_spd, v, dt * 60.0)

## its body kept on the panel and off the buttons, by its own extent along its heading
func _keep_in(ps: Vector2) -> void:
	var ex := absf(_hd.x) * SIZE * 0.5 + absf(_hd.y) * SIZE * 0.32
	var ey := absf(_hd.y) * SIZE * 0.5 + absf(_hd.x) * SIZE * 0.32
	_pos.x = clampf(_pos.x, ex, ps.x - ex)
	_pos.y = clampf(_pos.y, -SIZE, maxf(ey, _floor() - ey))

func _pick(ps: Vector2) -> Vector2:
	return Vector2(_rng.randf_range(SIZE * 0.7, ps.x - SIZE * 0.7), _rng.randf_range(SIZE * 0.6, maxf(SIZE * 0.7, _floor() - SIZE * 0.6)))

## how low it may walk: down to the buttons' tops (it kept walking over Cut and Sell)
func _floor() -> float:
	var lo := info.size.y
	for b in info.find_children("*", "BaseButton", true, false):
		var bc := b as Control
		if not bc.is_visible_in_tree(): continue
		lo = minf(lo, (info.get_global_transform().affine_inverse() * bc.global_position).y)
	return lo

## the furrow: a point every STEP walked, a new path after it was away; the oldest go when full
func _furrow() -> void:
	if _pos.y < 0.0: return
	if _last == Vector2.INF:
		_pts.append(Vector4(_pos.x, _pos.y, -1.0, _walked))
		_last = _pos
	elif _pos.distance_to(_last) >= STEP:
		var dd := _pos.distance_to(_last)
		_walked += dd
		# (now and then it lifted a little as it went: a short gap in the furrow)
		_gap_in -= dd
		var born := _t
		if _gap_in <= 0.0:
			_gap_in = _rng.randf_range(50.0, 140.0)
			born = -1.0
		_pts.append(Vector4(_pos.x, _pos.y, born, _walked))
		_last = _pos
	while _pts.size() > NPT:
		_pts.remove_at(0)

## its legs: each swings on its pivot, a wave down the body, as fast as it walks; the antennae feel about, quicker
## when it stops; rolled up, they are tucked away
func _walk_legs(dt: float) -> void:
	_gait += dt * (1.2 + _spd * 0.3)
	var tuck := _roll > 0.05
	for p: Array in _legs:
		var nd: Node3D = p[0]
		nd.visible = not tuck
		var i: float = p[1]
		var s: float = p[2]
		if p[3]:
			var k := 1.0 if _spd < 4.0 else 0.5
			nd.basis = Basis(Vector3.UP, s * 0.28 * k * sin(_t * 2.1 + s)) * Basis(Vector3.RIGHT, 0.1 * sin(_t * 2.9 + s * 2.0))
		else:
			var amp := clampf(_spd / SPEED, 0.15, 1.2)
			var ph := _gait * 3.2 - i * 0.55 + (0.0 if s > 0.0 else PI)
			nd.basis = Basis(Vector3.UP, s * 0.34 * amp * sin(ph)) * Basis(Vector3.BACK, s * 0.2 * amp * maxf(0.0, cos(ph)))

## a finger at it: it rolls up, lies a while, unrolls and runs from the finger
func _poke(at: Vector2) -> void:
	if _state == "away": return
	if at.distance_to(_pos) < SIZE * 0.95:
		_roll_to = 1.0
		_flee_from = at
		Sfx.play("glass_tap")
		var hold := _rng.randf_range(1.6, 2.4)
		get_tree().create_timer(hold).timeout.connect(func() -> void:
			_roll_to = 0.0
			get_tree().create_timer(0.7).timeout.connect(func() -> void:
				_flee = 2.6
				_pause = 0.0))
	elif at.distance_to(_pos) < SIZE * 2.2:
		_flee_from = at
		_flee = 1.4
		_pause = 0.0

## the hunter's shadow: now and then it glides across the panel, over the trilobite or near it; it freezes as the
## shadow nears, and rolls up if it passes over
func _hunter(dt: float, ps: Vector2) -> void:
	if _hunt.is_empty():
		if _state != "out" or _t < _hunt_next or _roll_to > 0.0: return
		var s := -1.0 if _rng.randf() < 0.5 else 1.0
		var to := _pos + Vector2(0, _rng.randf_range(-20, 20))
		var from := Vector2(ps.x * 0.5 - s * (ps.x * 0.5 + 120.0), to.y + _rng.randf_range(-50, 50))
		var d := (to - from).normalized()
		_hunt = {p = from, d = d, t = 0.0, len = 150.0 + _rng.randf_range(-15, 25), sp = (ps.x + 240.0) / 3.4, hit = false}
		_hunt_next = _t + _rng.randf_range(16.0, 26.0)
		return
	_hunt.t = float(_hunt.t) + dt
	_hunt.p = (_hunt.p as Vector2) + (_hunt.d as Vector2) * float(_hunt.sp) * dt
	var near := (_hunt.p as Vector2).distance_to(_pos)
	if _state != "away":
		if near < 110.0 and not _hunt.hit:
			_pause = 1.5
			_spd = 0.0
		if near < 55.0 and not _hunt.hit:
			_hunt.hit = true
			_roll_to = 1.0
			_flee_from = _hunt.p
			get_tree().create_timer(2.6).timeout.connect(func() -> void:
				_roll_to = 0.0
				get_tree().create_timer(0.7).timeout.connect(func() -> void:
					_flee = 1.8
					_pause = 0.0))
	if float(_hunt.t) > 3.6: _hunt = {}

func _send(ps: Vector2) -> void:
	var ip := info.size
	_sm.set_shader_parameter("size", ip)
	_sm.set_shader_parameter("silt", _silt_k)
	_sm.set_shader_parameter("now", _t)
	# the furrow's points, in the panel's own space (the layer's panel is the same rect)
	var arr := PackedVector4Array()
	arr.resize(NPT)
	for i in _pts.size(): arr[i] = _pts[i]
	_sm.set_shader_parameter("pts", arr)
	_sm.set_shader_parameter("n", _pts.size())
	var tw := SIZE * 0.17
	_sm.set_shader_parameter("tw", tw)
	var boxes := PackedVector4Array()
	boxes.resize(16)
	for c in 16:
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for k in 9:
			var i := c * 8 + k
			if i >= _pts.size(): break
			var q: Vector4 = _pts[i]
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
		boxes[c] = Vector4(lo.x - tw * 1.7, lo.y - tw * 1.7, hi.x + tw * 1.7, hi.y + tw * 1.7)
	_sm.set_shader_parameter("cbox", boxes)
	if _state != "away":
		_sm.set_shader_parameter("bug", Vector4(_pos.x, _pos.y, _hd.x, _hd.y))
	else:
		_sm.set_shader_parameter("bug", Vector4(-999, -999, 0, 1))
	_sm.set_shader_parameter("bug_r", SIZE * 0.5)
	_sm.set_shader_parameter("bug_up", smoothstep(0.0, 1.0, _roll))
	if _hunt.is_empty():
		_sm.set_shader_parameter("hunt_k", 0.0)
	else:
		var hp: Vector2 = _hunt.p
		var hd: Vector2 = _hunt.d
		var ht := float(_hunt.t)
		_sm.set_shader_parameter("hunt", Vector4(hp.x, hp.y, hd.x, hd.y))
		_sm.set_shader_parameter("hunt_len", float(_hunt.len))
		_sm.set_shader_parameter("hunt_k", smoothstep(0.0, 0.5, ht) * smoothstep(3.6, 3.0, ht))

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(card): return
	var pos := Vector2(-1, -1)
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		pos = (ev as InputEventScreenTouch).position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
	if pos.x < 0.0: return
	var g := get_viewport().get_canvas_transform().affine_inverse() * pos
	var pr := info.get_global_rect()
	# a tap on the stone calls it out, if it is under the lip
	if _state == "away" and is_instance_valid(view) and view.get_global_rect().has_point(g) and not pr.has_point(g):
		_until = minf(_until, _t + 0.3)
		return
	if pr.has_point(g):
		_poke(info.get_global_transform().affine_inverse() * g)
