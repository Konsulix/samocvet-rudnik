class_name CardLurker
extends Control
## (14.12) The alligator's legend, «the lurker», and its card. Second way (the user: «nowhere near» a first one drawn in
## code; its head should be the beast's ghost, as the lion's and the bear's, and tied to the panel's ground):
## - in the window the skull, its head of light over it (SpecBeastFx._lurker: a Google Poly caiman's head);
## - the info panel lies under shallow swamp water (card_swamp.gdshader, over its words): the slate and the words seen
##   through it, wavering with the swell; the window mirrored in the water near its top edge — the skull and its head
##   of light broken by the ripples; rafts of duckweed where there are no words;
## - the alligator lies in that water: the same head of light, drawn in a layer of its own and cut at the waterline —
##   its eyes and the top of its head out, the rest a dim shape under; its body a dark shadow behind it. While it is
##   out here, the head in the window fades. It drifts, a V of ripples behind it; a finger held on the panel and it
##   comes for it; a tap on it — it ducks under; after a while it sinks, and comes up elsewhere;
## - a tap on the stone: it lunges — up out of the water an open crocodile's head of light (a Google Poly crocodile's),
##   its jaws slam shut on one of the panel's words, and it goes back under with it (card_sink.gdshader; now and then a
##   death roll). A few seconds later the word bobs up, wet.
## Keys: `lurk_tap=S` a tap on the stone at S s of the card, `lurk_roll` every lunge a death roll.

const SPEED := 11.0
const CHASE := 24.0
const RISE_T := 1.4
const SINK_T := 1.0
const LUNGE_T := 1.1
const HEAD_PT := 150.0       # the head's length on the panel, points
const TILT := 1.05           # the water seen from above at this much from straight down (radians)
const UNDER_HOLD := Vector2(3.5, 5.0)
const ROLL_P := 0.25
const DENS := 2.0

static var _rest_mesh: Dictionary
static var _open_mesh: Dictionary

var card: Control
var view: SpecView
var info: Control
var lurk: SpecBeastFx.Lurker
var _bbc: BackBufferCopy
var _water: ColorRect
var _m: ShaderMaterial
var _vp: SubViewport
var _cam: Camera3D
var _vr: TextureRect
var _vp2: SubViewport        # the lunge's head of light: the same world, black, added over the card
var _cam2: Camera3D
var _vr2: TextureRect
var _rest: MeshInstance3D
var _open: MeshInstance3D
var _rest_m: ShaderMaterial
var _open_m: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _state := "under"
var _st := 0.0
var _wait := 1.0
var _drift_for := 14.0
var _up := 0.0
var _pos := Vector2(-999, -999)
var _dir := Vector2(1, -0.2).normalized()
var _vel := Vector2.ZERO
var _goal := Vector2.ZERO
var _goal_in := 0.0
var _finger := Vector2(-1, -1)
var _rings: Array = []
var _snap := {}
var _taken := {}
## (14.12, «floating words») each word of the panel: its own card_sink material for good (sink 0 while it floats),
## its drift, bob and turn, and how high the lurker under it has lifted it
var _floats := {}              # Label → {mat, mat0, ph, lift}
var _cool := 0.0
var _test_tap := -1.0
var _test_roll := false
## (14.12, «the lunge has no weight») a splash: drops thrown up out of the water, falling back in; some land on the
## stone's window and run down it; the card jolts; silt churns up where it bit and settles
var _fx: Node2D               # the drops, drawn over the card
var _drops: Array = []        # {p, v, life, k, glass}: flying (in the card's points), or stuck on the window's glass
var _jolt := 0.0
var _mud := Vector4(-999, -999, -99, 0)
var _trail: Array = []         # Vector4: where it swam (panel points), when
var _burst := Vector4(-999, -999, -99, 0)
## (14.12, «more life») bubbles up through the duckweed — a chain ahead of it where it lies, and now and then out of
## the silt anywhere; water striders skating over it in jerks; a fish rising, rings on the water
var _bubs: Array = []          # Vector4: x, y, born, radius
var _bub_in := 0.5
var _silt_in := 1.0
var _striders: Array = []      # {p, v, a, rest}
var _fish_in := 6.0
## (14.12, «the brass frame needs an effect of its own») the frame in the swamp: drowned under the waterline, slime
## creeping up over it, duckweed stuck along the ribbon, the water's light rippling up the brass; wet after the splash
var _blink_in := 3.0
var _ghost_k := 0.0           # the window's head of light, lit by the tap
var _test_drag := -1.0
## (14.12) a finger on the water: the fronds shoved off round it, whole, as round a strider (a trail of points left
## beads, a painted lane an «eraser» edge — the user: «just as from a strider»); eased in and out
var _fk := 0.0
var _g_from := Vector2.ZERO     # where the finger came down, and when — a quick flick sideways is the stack's swipe
var _g_t := 0.0
var _fpos := Vector2(-999, -999)
var _fvel := Vector2.ZERO
## (14.12, «let the drop bend; the duckweed closing more slowly») the finger's way: points 5 pt apart, when — the
## tail of the drop runs along it, bending as it went, and narrows as it ages (FAGE s)
var _fpath: Array = []         # Vector4: x, y, when, 1
const FAGE := 5.0
const RIM_OUT := 0.0
var _spd := 0.0               # its glide (points/s), along its heading
var _beat := 0.0              # its tail's beats
var _lie := 0.0               # lying still
var _yaw := 0.0               # its head's sway
var _rim: ColorRect
var _rm: ShaderMaterial
var _stir := 0.0
var _wet := 0.0

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "lurker" or card_.has_meta("lurk_card"): return
	var h: Node3D = p if p.has_meta("lurker_node") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("lurker_node"):
				h = n as Node3D
				break
	if h == null: return
	card_.set_meta("lurk_card", true)
	# (a tap on this stone is its lunge: the callouts open from the badges, Reveal)
	p.set_meta("lurk_tap", true)
	var cl := CardLurker.new()
	cl.card = card_
	cl.view = view_
	cl.info = info_
	cl.lurk = h.get_meta("lurker_node")
	card_.add_child(cl)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("lurk_tap="): _test_tap = float(ar.get_slice("=", 1))
		if ar == "lurk_roll": _test_roll = true
		if ar.begins_with("lurk_drag="): _test_drag = float(ar.get_slice("=", 1))
		# (a test: it stays under — its head of light over the skull in the window all the while)
		if ar == "lurk_under": _wait = 1e9
	# the water: over the panel's words, reading the card under it
	# (14.12: inside the panel — it is a mask, clip_children — the copy of the screen had none of its words: the water
	# and its copy are this node's, over the card, laid over the panel's rectangle, cut to its round top corners)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(_bbc)
	_water = ColorRect.new()
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = Keep.res("res://shaders/card_swamp.gdshader") as Shader
	_m.set_shader_parameter("strider_tex", Keep.res("res://assets/specimen/lurker/strider.png"))
	_m.set_shader_parameter("head_tex", Keep.res("res://assets/specimen/lurker/head.png"))
	_m.set_shader_parameter("body_tex", Keep.res("res://assets/specimen/lurker/body.png"))
	_water.material = _m
	add_child(_water)
	# (14.12, the user: a head drawn on the panel looks «super silly», of light or of dark — none there now: it is
	# seen by the duckweed it moves, the mat heaving over it and a channel left behind)
	_rim = ColorRect.new()
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rm = ShaderMaterial.new()
	_rm.shader = Keep.res("res://shaders/card_lurk_frame.gdshader") as Shader
	_rm.set_shader_parameter("r", Reveal.CARD_R)
	_rim.material = _rm
	add_child(_rim)
	_fx = Node2D.new()
	add_child(_fx)
	_fx.draw.connect(_draw_drops)
	if info is Container: (info as Container).sort_children.connect(_place)
	tree_exiting.connect(_cleanup)
	view.tapped.connect(_lunge)
	_place()

## the head's layer: a world of its own, a point of the panel a unit of it, seen square on; added over the water
func _head_layer() -> void:
	if _rest_mesh.is_empty(): _rest_mesh = SpecBeastFx.ghost_mesh("alligator")
	# (the lunge: the head of light out of the window — the crocodile's open head, its jaws slamming shut; dark,
	# like the head in the water, it came out a black slab)
	if _open_mesh.is_empty(): _open_mesh = SpecBeastFx.ghost_mesh("alligator_open", true)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	# (a head of darkness now: laid over the water as it is, see-through round it)
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	env.environment = e
	_vp.add_child(env)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 4000.0
	_vp.add_child(_cam)
	_cam.current = true
	_rest = MeshInstance3D.new()
	_rest.mesh = _rest_mesh.mesh
	_rest_m = _ghost_mat(_rest_mesh)
	_rest.material_override = _rest_m
	_vp.add_child(_rest)
	_open = MeshInstance3D.new()
	_open.mesh = _open_mesh.mesh
	_open_m = ShaderMaterial.new()
	_open_m.shader = SpecBeastFx.GHOST
	var gc := SpecBeastFx.LURK_COL * 0.8
	_open_m.set_shader_parameter("col", Vector3(gc.r, gc.g, gc.b))
	_open_m.set_shader_parameter("seed", 7.0)
	_open_m.set_shader_parameter("fill", 0.3)
	_open_m.set_shader_parameter("jaw_hinge", _open_mesh.hinge)
	_open.material_override = _open_m
	_open.visible = false
	_open.layers = 2
	_rest.layers = 1
	_cam.cull_mask = 1
	_vp.add_child(_open)
	_vp2 = SubViewport.new()
	_vp2.world_3d = _vp.find_world_3d()
	_vp2.transparent_bg = false
	_vp2.msaa_3d = Viewport.MSAA_2X
	_vp2.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp2)
	_cam2 = Camera3D.new()
	_cam2.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam2.near = 1.0
	_cam2.far = 4000.0
	_cam2.cull_mask = 2
	var e2 := Environment.new()
	e2.background_mode = Environment.BG_COLOR
	e2.background_color = Color.BLACK
	e2.tonemap_mode = Environment.TONE_MAPPER_ACES
	_cam2.environment = e2
	_vp2.add_child(_cam2)
	_cam2.current = true
	_vr = TextureRect.new()
	_vr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vr.texture = _vp.get_texture()
	_vr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vr.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_vr)
	_vr2 = TextureRect.new()
	_vr2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vr2.texture = _vp2.get_texture()
	_vr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vr2.stretch_mode = TextureRect.STRETCH_SCALE
	var am := ShaderMaterial.new()
	am.shader = preload("res://shaders/add_rgb.gdshader")
	_vr2.material = am
	_vr2.visible = false
	add_child(_vr2)

func _ghost_mat(gm: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Keep.res("res://shaders/lurk_head.gdshader") as Shader
	var bb: AABB = gm.aabb
	m.set_shader_parameter("cut_y", bb.position.y + bb.size.y * 0.5)
	m.set_shader_parameter("cut_soft", bb.size.y * 0.04)
	return m

func _place() -> void:
	if not is_instance_valid(info): return
	var to_me := get_global_transform().affine_inverse() * info.get_global_transform()
	var at := to_me * Vector2.ZERO
	_water.position = at
	_water.size = info.size
	if _vr:
		_vr.position = at
		_vr.size = info.size
		_vr2.position = at
		_vr2.size = info.size
	# the copy: the whole card (the window over the panel is mirrored in the water)
	var to_c := get_global_transform().affine_inverse() * card.get_global_transform()
	_bbc.rect = to_c * Rect2(Vector2.ZERO, card.size)
	# (a little past the card: the brass picture's outer edge lies outside its rectangle — left clean, a bright line)
	_rim.position = to_c * Vector2(-RIM_OUT, -RIM_OUT)
	_rim.size = card.size + Vector2(RIM_OUT, RIM_OUT) * 2.0

func _cleanup() -> void:
	if is_instance_valid(card): card.rotation = 0.0
	for n: Node in [_water, _vr, _vr2, _bbc, _rim]:
		if is_instance_valid(n): n.queue_free()
	_give_back()
	for l in _floats.keys():
		if is_instance_valid(l): (l as Label).material = _floats[l].mat0
	_floats.clear()
	if is_instance_valid(lurk):
		lurk.away = 0.0
		lurk.card = false

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	_st += dt
	_cool = maxf(0.0, _cool - dt)
	_place()
	var ps := info.size
	if _pos.x < -900.0: _pos = Vector2(ps.x * 0.62, ps.y * 0.42)
	if _test_tap > 0.0 and _t >= _test_tap:
		_test_tap = -1.0
		_lunge()
	match _state:
		"under":
			_up = maxf(0.0, _up - dt / SINK_T)
			if _rng.randf() < dt * 0.5: _ring(_pos + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-8, 8)), 0.2)
			if _st >= _wait: _rise_at(_spot(ps))
		"rise":
			_up = smoothstep(0.0, 1.0, _st / RISE_T)
			if _st >= RISE_T:
				_go("drift")
				_drift_for = _rng.randf_range(12.0, 20.0)
		"drift":
			_up = 1.0
			_drift(dt, ps)
			if _st >= _drift_for and _finger.x < 0.0: _sink()
		"sink":
			_up = maxf(0.0, 1.0 - _st / SINK_T)
			if _st >= SINK_T:
				_go("under")
				_wait = _rng.randf_range(3.0, 6.0)
		"lunge":
			_up = 1.0
			_snap.t = float(_snap.t) + dt
			if float(_snap.t) >= 0.42 and not _snap.get("shut", false):
				_snap.shut = true
				_shut()
			if float(_snap.t) >= LUNGE_T:
				# (14.12, the user: its eyes showed for a second after the word went under — odd) it stays down
				_pos = _snap.at
				_snap = {}
				_go("under")
				_up = 0.0
				_wait = _rng.randf_range(4.0, 7.0)
	# its way through the duckweed: a point each 7 pt it moves while up
	if _up > 0.6 and _snap.is_empty() and (_trail.is_empty() or Vector2(_trail[-1].x, _trail[-1].y).distance_to(_pos) > 7.0):
		_trail.append(Vector4(_pos.x, _pos.y, _t, 1.0))
		if _trail.size() > 24: _trail.pop_front()
	# the head in the window: lit by the tap — it lunges with the one in the water, jaws wide, snapping shut on the word
	if is_instance_valid(lurk):
		lurk.card = true
		if not _snap.is_empty():
			var st := float(_snap.t)
			_ghost_k = 1.0
			lurk.bite = smoothstep(0.0, 0.3, st) * (1.0 - smoothstep(0.38, 0.46, st))
		else:
			_ghost_k = maxf(0.0, _ghost_k - dt / 1.6)
			lurk.bite = 0.0
		lurk.show = smoothstep(0.0, 0.5, _ghost_k)
	# (a test: `lurk_drag=x` — a finger drawn down the panel at x (its points) from the 8th second, 0.5 s)
	if _test_drag >= 0.0 and _t > 8.0 and _t < 9.2:
		# (down, then back up a little to the side: a drawn line, then over it the other way)
		var k := (_t - 8.0) / 1.2
		var fy := lerpf(10.0, _dry_top() - 8.0, k * 2.0) if k < 0.5 else lerpf(_dry_top() - 8.0, 30.0, (k - 0.5) * 2.0)
		var fx := _test_drag + (0.0 if k < 0.5 else (k - 0.5) * 2.0 * 50.0)
		_finger = Vector2(fx, fy)
	elif _test_drag >= 0.0 and _t >= 9.2 and _t < 9.3:
		_finger = Vector2(-1, -1)
	_drive_floats(dt)
	_word(dt)
	_drive_drops(dt)
	_drive_life(dt, ps)
	_drive_head(ps)
	_send(ps)

func _go(s: String) -> void:
	_state = s
	_st = 0.0

## the buttons' top, in the panel's points
func _dry_top() -> float:
	var top := INF
	var to_p := info.get_global_transform().affine_inverse()
	for n in info.find_children("*", "Button", true, false):
		var bt := n as Button
		if bt.is_visible_in_tree(): top = minf(top, (to_p * bt.get_global_transform() * Vector2.ZERO).y)
	return top if top < INF else info.size.y

func _spot(ps: Vector2) -> Vector2:
	return Vector2(_rng.randf_range(ps.x * 0.25, ps.x * 0.75), clampf(_rng.randf_range(ps.y * 0.3, ps.y * 0.6), 20.0, _dry_top() - 22.0))

func _rise_at(at: Vector2) -> void:
	_pos = at
	_dir = Vector2.from_angle(_rng.randf_range(-0.6, 0.6) + (PI if _rng.randf() < 0.5 else 0.0))
	_vel = Vector2.ZERO
	_spd = 0.0
	_lie = _rng.randf_range(1.0, 2.5)
	_goal_in = 0.0
	_go("rise")
	_ring(at, 0.6)

func _sink() -> void:
	if _state in ["under", "sink", "lunge"]: return
	if not _trail.is_empty(): _trail.append(Vector4.ZERO)
	_go("sink")
	_ring(_pos, 0.7)

## (14.12, the user: «it just turns on the spot — not realistic») it glides as an alligator does: lies still a
## while, then a few slow beats of its tail push it on, and it coasts; it turns only while moving and only in arcs
## (the faster, the wider it can swing — never round on the spot); its head sways a little with each beat
func _drift(dt: float, ps: Vector2) -> void:
	var sp := SPEED
	var chasing := _finger.x >= 0.0
	if chasing:
		_goal = _finger
		sp = CHASE
		_lie = 0.0
	else:
		_goal_in -= dt
		if _goal_in <= 0.0:
			_goal = _spot(ps)
			_goal_in = _rng.randf_range(7.0, 12.0)
	var to := _goal - _pos
	var dist := to.length()
	# arrived: it lies still a while before it goes on
	if not chasing and dist < 16.0 and _lie <= 0.0 and _spd < 3.0:
		_lie = _rng.randf_range(2.0, 5.0)
		_goal_in = _lie + 0.5
	var want := to / maxf(dist, 0.001)
	# (away from the panel's edges: an arc back in before it runs into them)
	var lo := Vector2(28, 26)
	var hi := Vector2(ps.x - 28.0, minf(ps.y - 26.0, _dry_top() - 26.0))
	var edge := Vector2.ZERO
	if _pos.x < lo.x + 30.0: edge.x += 1.0
	if _pos.x > hi.x - 30.0: edge.x -= 1.0
	if _pos.y < lo.y + 20.0: edge.y += 1.0
	if _pos.y > hi.y - 20.0: edge.y -= 1.0
	if edge != Vector2.ZERO: want = (want + edge.normalized() * 1.5).normalized()
	var thrusting := false
	if _lie > 0.0: _lie -= dt
	elif dist > 14.0 or chasing: thrusting = true
	# the tail's beats: each one a push on
	var stroke := 0.8 if chasing else 1.4
	if thrusting:
		var before := _beat
		_beat += dt / stroke
		if floorf(_beat) != floorf(before):
			# (gentler when it is facing away from where it wants to go: it is turning)
			var facing := clampf(_dir.dot(want) * 0.5 + 0.5, 0.35, 1.0)
			_spd += sp * 0.55 * facing
	_spd *= exp(-dt * 0.55)
	_spd = minf(_spd, sp * 1.4)
	if chasing and dist < HEAD_PT * 0.4: _spd *= exp(-dt * 4.0)
	# turning: only under way, an arc no tighter than ~40 pt across
	var a := _dir.angle_to(want)
	var turn := _spd * dt / 40.0
	_dir = _dir.rotated(clampf(a, -turn, turn))
	_vel = _dir * _spd
	_pos += _vel * dt
	_pos = _pos.clamp(Vector2(20, 20), Vector2(ps.x - 20.0, minf(ps.y - 20.0, _dry_top() - 22.0)))
	# the head's sway with the beats
	_yaw = sin(_beat * TAU) * 0.07 * clampf(_spd / sp, 0.0, 1.0)

## the head in its layer: lying in the water, turned its way; on a lunge the open head rears up and bites
func _drive_head(ps: Vector2) -> void:
	if _vp == null: return
	var on := _up > 0.001 or not _snap.is_empty()
	_vr.visible = on and view.is_visible_in_tree()
	if not _vr.visible:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vr2.visible = false
		_vp2.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var want := Vector2i(maxi(8, int(ps.x * DENS)), maxi(8, int(ps.y * DENS)))
	if _vp.size != want: _vp.size = want
	_cam.size = ps.y
	_cam.position = Vector3(ps.x * 0.5, -ps.y * 0.5, 2000.0)
	var lunging0 := not _snap.is_empty()
	_vr2.visible = lunging0
	_vp2.render_target_update_mode = SubViewport.UPDATE_ALWAYS if lunging0 else SubViewport.UPDATE_DISABLED
	if lunging0:
		if _vp2.size != want: _vp2.size = want
		_cam2.size = ps.y
		_cam2.position = _cam.position
	# the water seen from above at an angle: its normal toward the eye and up the screen
	var nw := Vector3(0.0, sin(TILT), cos(TILT))
	var pup := (Vector3.UP - nw * nw.y).normalized()
	var lunging := not _snap.is_empty()
	var t := float(_snap.get("t", 0.0))
	var heading := _dir
	var at := _pos
	var k := 1.0
	var rear := 0.0
	if lunging:
		var to: Vector2 = _snap.at
		heading = (to - (_snap.from as Vector2)).normalized()
		var e := smoothstep(0.0, 0.42, t)
		at = (_snap.from as Vector2).lerp(to - heading * HEAD_PT * 0.42, e)
		k = 1.0 + 0.45 * sin(clampf(t / LUNGE_T, 0.0, 1.0) * PI)
		rear = 0.55 * sin(clampf(t / 0.5, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.42, 0.9, t))
	var f := (Vector3(heading.x, 0, 0) + pup * -heading.y).normalized()
	var x := nw.cross(f).normalized()
	var b := Basis(x, nw, f)
	# rearing: the nose up out of the water, about its own right
	b = Basis(x, -rear) * b
	var mi := _open if lunging else _rest
	var gm: Dictionary = _open_mesh if lunging else _rest_mesh
	_open.visible = lunging
	_rest.visible = not lunging
	var bb: AABB = gm.aabb
	var sc := HEAD_PT * k / bb.size.z
	var anchor := Vector3(0.0, bb.position.y + bb.size.y * 0.66, bb.position.z + bb.size.z * 0.45)
	var bs := b.scaled(Vector3.ONE * sc)
	mi.transform = Transform3D(bs, Vector3(at.x, -at.y, 0.0) - bs * anchor)
	var mm := _open_m if lunging else _rest_m
	# (fully formed: at 1 the head still burns at its nose, forming) — it rises and sinks through the water's level
	# rather than dissolving: the waterline moves over it, and only at the last it fades
	var show := smoothstep(0.0, 0.35, _up)
	var gbb: AABB = gm.aabb
	mm.set_shader_parameter("cut_y", gbb.position.y + gbb.size.y * (0.5 + 0.6 * (1.0 - _up)))
	if lunging:
		show = 1.3 * (1.0 - smoothstep(0.85, LUNGE_T, t))
		mm.set_shader_parameter("cut_y", gbb.position.y + gbb.size.y * (0.3 + 0.8 * smoothstep(0.6, LUNGE_T, t)))
		mm.set_shader_parameter("wet", 1.0)
		# its jaws: wide, then slammed shut
		mm.set_shader_parameter("jaw_a", lerpf(0.15, -0.5, smoothstep(0.36, 0.44, t)))
	mm.set_shader_parameter("show", show)


## the lunge: a tap on the stone — the nearest word, the head from where it is (or up out of the water by it)
func _lunge() -> void:
	# (the head in the window answers every tap, even one too soon for another lunge)
	_ghost_k = maxf(_ghost_k, 0.8)
	if _cool > 0.0 or not _snap.is_empty() or not _taken.is_empty(): return
	var words := _words()
	if words.is_empty(): return
	var best: Array = words[0]
	var bd := INF
	for w: Array in words:
		var d := (w[1] as Rect2).get_center().distance_to(_pos)
		if d < bd:
			bd = d
			best = w
	var at := (best[1] as Rect2).get_center()
	var from := _pos
	if _state in ["under", "sink", "rise"] or from.distance_to(at) < 30.0:
		from = at + Vector2(-1.0 if at.x > info.size.x * 0.5 else 1.0, 0.25).normalized() * HEAD_PT * 0.8
	_snap = {at = at, from = from, t = 0.0, label = best[0]}
	_go("lunge")
	_cool = 3.0
	_ring(from, 1.0)
	if view.is_visible_in_tree(): Sfx.buzz(30)

func _shut() -> void:
	var at: Vector2 = _snap.at
	_ring(at, 1.2)
	_ring(at + Vector2(12, 4), 0.6)
	if view.is_visible_in_tree(): Sfx.buzz(60)
	_splash(at)
	var l := _snap.label as Label
	if not is_instance_valid(l): return
	var m := _float_of(l).mat as ShaderMaterial
	var roll := _test_roll or _rng.randf() < ROLL_P
	_taken = {label = l, mat = m, t = 0.0, hold = _rng.randf_range(UNDER_HOLD.x, UNDER_HOLD.y),
		roll = (TAU * 2.0 * (1.0 if _rng.randf() < 0.5 else -1.0)) if roll else 0.0, at = at}
	m.set_shader_parameter("box", l.size)
	if view.is_visible_in_tree(): Sfx.play("lurk_gulp")
	if roll and view.is_visible_in_tree():
		for i in 4:
			get_tree().create_timer(0.15 + i * 0.22).timeout.connect(func() -> void:
				if is_instance_valid(self): _ring(at + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-6, 6)), 0.8)
				Sfx.buzz(40))

func _word(dt: float) -> void:
	if _taken.is_empty(): return
	var l := _taken.label as Label
	var m := _taken.mat as ShaderMaterial
	if not is_instance_valid(l):
		_taken = {}
		return
	var t := float(_taken.t) + dt
	_taken.t = t
	var hold := float(_taken.hold)
	var sink := 0.0
	var wet := 0.0
	if t < 0.55: sink = smoothstep(0.0, 0.55, t)
	elif t < 0.55 + hold: sink = 1.0
	elif t < 1.45 + hold:
		sink = 1.0 - smoothstep(0.0, 1.0, (t - 0.55 - hold) / 0.9)
		wet = 1.0
		if not _taken.get("rose", false):
			_taken.rose = true
			_ring(_taken.at as Vector2, 0.6)
	else:
		wet = 1.0 - clampf((t - 1.45 - hold) / 3.0, 0.0, 1.0)
	m.set_shader_parameter("box", l.size)
	m.set_shader_parameter("sink", sink)
	_taken.sink = sink
	m.set_shader_parameter("roll", float(_taken.roll))
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("now", _t)
	if t >= 4.45 + hold: _give_back()

func _give_back() -> void:
	if _taken.is_empty(): return
	var m := _taken.mat as ShaderMaterial
	m.set_shader_parameter("sink", 0.0)
	m.set_shader_parameter("roll", 0.0)
	m.set_shader_parameter("wet", 0.0)
	_taken = {}

## a word's float: made the first time it is seen
func _float_of(l: Label) -> Dictionary:
	if not _floats.has(l):
		var m := ShaderMaterial.new()
		m.shader = Keep.res("res://shaders/card_sink.gdshader") as Shader
		m.set_shader_parameter("box", l.size)
		_floats[l] = {mat = m, mat0 = l.material, ph = _rng.randf() * TAU, lift = 0.0}
		l.material = m
	return _floats[l]

## the words float: a slow drift of their own, a bob as the swell passes along the panel, a nudge from the rings, and
## riding up on its back when it passes under one (pushed aside along its way, turned a little)
func _drive_floats(dt: float) -> void:
	var seen := {}
	for w: Array in _words():
		var l := w[0] as Label
		var r: Rect2 = w[1]
		seen[l] = true
		var f := _float_of(l)
		var m := f.mat as ShaderMaterial
		var ph := float(f.ph)
		var c := r.get_center()
		var off := Vector2(sin(_t * 0.31 + ph) * 1.6 + sin(_t * 0.17 + ph * 2.3) * 1.0, sin(_t * 0.23 + ph * 1.7) * 1.2)
		# the swell running along the panel
		off.y += sin(_t * 1.4 - c.x * 0.035 + ph * 0.3) * 0.7
		var tilt := sin(_t * 0.27 + ph * 3.1) * 0.012
		# the rings: a ring passing under it heaves it up and pushes it out
		for rg: Vector4 in _rings:
			var age := _t - rg.z
			if age < 0.0 or age > 2.0: continue
			var d := Vector2(rg.x, rg.y).distance_to(c)
			var front := age * 60.0
			var k := exp(-pow((d - front) / 12.0, 2.0)) * rg.w * (1.0 - age / 2.0)
			off += (c - Vector2(rg.x, rg.y)).normalized() * k * 2.2
		# riding on its back
		var under := _up * clampf(1.0 - _pos.distance_to(c) / (r.size.x * 0.5 + 30.0), 0.0, 1.0)
		f.lift = lerpf(float(f.lift), under, 1.0 - exp(-dt * 3.0))
		var lk := float(f.lift)
		off += _dir * lk * 4.0 + (c - _pos).normalized() * lk * 3.0
		tilt += lk * 0.08 * signf(_dir.cross(c - _pos))
		# (a long word turns less: its ends swung far)
		tilt *= minf(1.0, 70.0 / maxf(r.size.x, 1.0))
		f.off = off
		m.set_shader_parameter("box", l.size)
		m.set_shader_parameter("off", off)
		m.set_shader_parameter("tilt", tilt)
		m.set_shader_parameter("lift", lk)
		m.set_shader_parameter("now", _t)
	# words gone from the panel (rebuilt): forget them
	for l in _floats.keys():
		if not seen.has(l) and not (is_instance_valid(l) and _taken.get("label") == l): _floats.erase(l)

## the swamp's life: bubbles, striders, a fish
func _drive_life(dt: float, ps: Vector2) -> void:
	# bubbles: a chain over where it lies, a little ahead of it; while under, now and then from it
	_bub_in -= dt
	if _bub_in <= 0.0:
		if _up > 0.5:
			_bub(_pos + _dir * _rng.randf_range(10, 30) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), _rng.randf_range(1.6, 3.2))
			_bub_in = _rng.randf_range(0.25, 0.9)
		elif _state == "under":
			_bub(_pos + Vector2(_rng.randf_range(-15, 15), _rng.randf_range(-8, 8)), _rng.randf_range(2.0, 3.6))
			_bub_in = _rng.randf_range(0.8, 2.0)
		else:
			_bub_in = 0.4
	# out of the silt, anywhere: one, or a little cluster of them
	_silt_in -= dt
	if _silt_in <= 0.0:
		_silt_in = _rng.randf_range(1.2, 3.5)
		var at := Vector2(_rng.randf_range(12, ps.x - 12), _rng.randf_range(12, _dry_top() - 12))
		for k in (1 if _rng.randf() < 0.6 else _rng.randi_range(2, 4)):
			_bub(at + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-5, 5)), _rng.randf_range(1.2, 2.6), k * 0.15)
	# water striders: rest, then a push — a glide that slows; a tiny ring from each push
	if _striders.is_empty():
		for i in 2 + _rng.randi_range(0, 1):
			# (born on open water, off the words)
			var at := Vector2(_rng.randf_range(16, ps.x - 16), _rng.randf_range(14, _dry_top() - 12))
			for k in 80:
				var q := Vector2(_rng.randf_range(16, ps.x - 16), _rng.randf_range(14, _dry_top() - 12))
				var near := false
				for o: Dictionary in _striders:
					if q.distance_to(o.p as Vector2) < 60.0: near = true
				if not near and not _glide_hits(q, Vector2.ZERO, _word_boxes(4.0)):
					at = q
					break
			_striders.append({p = at, v = Vector2.ZERO, a = _rng.randf() * TAU, rest = _rng.randf_range(0.2, 1.5)})
		# (a test: the first one put at x,y of the panel and kept there a while)
		for ar in OS.get_cmdline_user_args():
			if ar.begins_with("lurk_strider="):
				var xy := ar.get_slice("=", 1).split(",")
				_striders[0].p = Vector2(float(xy[0]), float(xy[1]))
				_striders[0].rest = 30.0
	for st: Dictionary in _striders:
		st.rest = float(st.rest) - dt
		var v: Vector2 = st.v
		if float(st.rest) <= 0.0:
			# a new push: mostly onward, now and then a sharp turn; away from the panel's edges and from where it lies
			# (14.12, they skated over the words and stuck between them and the panel's edge) a push to a spot of open
			# water: of a dozen tried 18–50 pt off, one whose glide keeps off the words and the edges, away from it if it
			# is up, mostly onward
			var pp: Vector2 = st.p
			# (14.12, a packed panel — the inventory's: with 16 pt round each word no spot was left, and all three went to
			# one fallback point and stood there) off the words themselves; over the duckweed is fine — they push it aside
			var wr := _word_boxes(4.0)
			var lo := Vector2(14, 12)
			var hi := Vector2(ps.x - 14, _dry_top() - 10)
			var best := Vector2.INF
			var best_s := -INF
			var free_end := Vector2.INF
			for k in 24:
				var ang := float(st.a) + _rng.randf_range(-2.4, 2.4)
				var to := pp + Vector2.from_angle(ang) * _rng.randf_range(18.0, 50.0)
				if to.x < lo.x or to.y < lo.y or to.x > hi.x or to.y > hi.y: continue
				if _glide_hits(to, Vector2.ZERO, wr): continue
				if free_end == Vector2.INF: free_end = to
				if _glide_hits(pp, to - pp, wr): continue
				var sc := -absf(angle_difference(float(st.a), ang)) * 0.6 + _rng.randf()
				if _up > 0.5 and to.distance_to(_pos) < 60.0: sc -= 3.0
				# (and apart: two of them tangled into one knot of legs)
				for o: Dictionary in _striders:
					if o != st and to.distance_to(o.p as Vector2) < 50.0: sc -= 2.0
				if sc > best_s:
					best_s = sc
					best = to
			if best == Vector2.INF:
				# boxed in: a spot off the words even if the glide skims one (it passes under the letters' gaps)
				best = free_end if free_end != Vector2.INF else pp + Vector2.from_angle(_rng.randf() * TAU) * 25.0
				best = best.clamp(lo, hi)
			var a := (best - pp).angle()
			var spd := pp.distance_to(best) * 4.0
			st.a = a
			v = Vector2.from_angle(a) * spd
			st.rest = _rng.randf_range(0.5, 2.2)
			st.push = 0.0
			_ring(pp, 0.12)
		st.push = float(st.get("push", 9.0)) + dt
		# (and if it is gliding onto one all the same, it pulls up short)
		var nxt: Vector2 = (st.p as Vector2) + v * 0.12
		for r: Rect2 in _word_boxes(2.0):
			if r.has_point(nxt) and not r.has_point(st.p as Vector2): v *= 0.5
		v *= exp(-dt * 4.0)
		st.v = v
		st.p = (st.p as Vector2) + v * dt
	# a fish rising: a ring and a second, now and then
	_fish_in -= dt
	if _fish_in <= 0.0:
		_fish_in = _rng.randf_range(7.0, 15.0)
		var fp := Vector2(_rng.randf_range(20, ps.x - 20), _rng.randf_range(20, _dry_top() - 20))
		_ring(fp, 0.45)
		_bub(fp, 1.4)
		get_tree().create_timer(0.35).timeout.connect(func() -> void: if is_instance_valid(self): _ring(fp, 0.3))

var _wb: Array = []
var _wb_f := -1

func _word_boxes(grow: float) -> Array:
	# (the words looked up once a frame: find_children is not free)
	var f := Engine.get_process_frames()
	if f != _wb_f:
		_wb_f = f
		_wb.clear()
		for w: Array in _words(): _wb.append(w[1])
	var out := []
	for r: Rect2 in _wb: out.append(r.grow(grow))
	return out

func _glide_hits(from: Vector2, run: Vector2, boxes: Array) -> bool:
	for i in 6:
		var q := from + run * (float(i + 1) / 6.0)
		for r: Rect2 in boxes:
			if r.has_point(q): return true
	return false

func _bub(at: Vector2, r: float, delay := 0.0) -> void:
	_bubs.append(Vector4(at.x, at.y, _t + delay, r))
	if _bubs.size() > 12: _bubs.pop_front()

## the splash: the jaws slam shut on the water — a fountain of drops, the card jolted, silt churned up
func _splash(at: Vector2) -> void:
	var to_me := get_global_transform().affine_inverse() * info.get_global_transform()
	var cp := to_me * at
	var top := (to_me * Vector2.ZERO).y
	for i in 26:
		var a := -PI * 0.5 + _rng.randf_range(-0.8, 0.8)
		# (half of them high: up past the panel's top, onto the window's glass)
		var sp := _rng.randf_range(260.0, 480.0) if i % 2 == 0 else _rng.randf_range(560.0, 760.0)
		_drops.append({p = cp + Vector2(_rng.randf_range(-14, 14), 0), v = Vector2.from_angle(a) * sp, life = 0.0,
			k = _rng.randf_range(2.0, 4.4), glass = false, top = top, land = cp.y + _rng.randf_range(-6, 6)})
	_jolt = 1.0
	_wet = 1.0
	_stir = 1.0
	_mud = Vector4(at.x, at.y, _t, 1.0)
	_burst = Vector4(at.x, at.y, _t, 1.0)

## the drops: flying under gravity; back into the water below the panel's top (a ring there), or onto the window's
## glass above it — stuck there, running down a little, drying
func _drive_drops(dt: float) -> void:
	if _jolt > 0.0:
		_jolt = maxf(0.0, _jolt - dt * 2.2)
		card.pivot_offset = card.size * 0.5
		card.rotation = sin(_jolt * 30.0) * 0.012 * _jolt
		if _jolt <= 0.0: card.rotation = 0.0
	if _drops.is_empty(): return
	var to_info := info.get_global_transform().affine_inverse() * get_global_transform()
	for d: Dictionary in _drops:
		d.life = float(d.life) + dt
		if d.glass:
			# on the glass: slides down slowly, now and then a jerk
			d.p = (d.p as Vector2) + Vector2(0, (4.0 + (12.0 if fmod(float(d.life) * 1.7 + float(d.k), 2.0) < 0.2 else 0.0)) * dt)
			continue
		d.v = (d.v as Vector2) + Vector2(0, 900.0) * dt
		d.p = (d.p as Vector2) + (d.v as Vector2) * dt
		var pp: Vector2 = d.p
		# above the panel, on the way up or down: some catch on the window's glass
		if pp.y < float(d.top) - 10.0 and float(d.v.y) > -60.0 and _rng.randf() < 0.6 and not d.get("tried", false):
			d.glass = true
			d.life = 0.0
			d.k = float(d.k) * 2.4
		d.tried = d.get("tried", false) or pp.y < float(d.top) - 10.0
		if float(d.v.y) > 0.0 and pp.y >= float(d.land):
			_ring(to_info * pp, 0.25)
			d.life = 99.0
	_drops = _drops.filter(func(d: Dictionary) -> bool: return float(d.life) < (4.5 if d.glass else 3.0))
	_fx.queue_redraw()

func _draw_drops() -> void:
	for d: Dictionary in _drops:
		var p: Vector2 = d.p
		var r := float(d.k)
		var a := 1.0
		if d.glass:
			a = 1.0 - smoothstep(3.0, 4.5, float(d.life))
			# a drop on the glass: a lens — the dark behind it bent bright along its lower edge, a dark rim, a glint
			_fx.draw_circle(p, r, Color(0.0, 0.0, 0.0, 0.22 * a))
			_fx.draw_arc(p, r * 0.82, 0.25, PI - 0.25, 14, Color(0.7, 0.8, 0.7, 0.45 * a), r * 0.32)
			_fx.draw_arc(p, r, 0.0, TAU, 20, Color(0.02, 0.03, 0.02, 0.5 * a), maxf(0.8, r * 0.14))
			_fx.draw_circle(p + Vector2(-r, -r) * 0.38, r * 0.22, Color(1, 1, 1, 0.85 * a))
		else:
			var v: Vector2 = d.v
			var tail := v.normalized() * minf(v.length() * 0.018, 7.0)
			_fx.draw_line(p - tail, p, Color(0.55, 0.62, 0.52, 0.55), r * 0.9)
			_fx.draw_circle(p, r * 0.6, Color(0.75, 0.82, 0.72, 0.85))

func _ring(at: Vector2, k: float) -> void:
	_rings.append(Vector4(at.x, at.y, _t, k))
	_stir = minf(1.0, _stir + k * 0.8)
	if _rings.size() > 10: _rings.pop_front()

func _send_rim() -> void:
	var dt := get_process_delta_time()
	# stirred: by the rings, and by it moving under the duckweed; settles in a couple of seconds
	_stir = clampf(maxf(_stir - dt * 0.45, _up * clampf(_vel.length() / 30.0, 0.0, 1.0) * 0.6), 0.0, 1.0)
	_wet = maxf(_wet - dt / 7.0, 0.0)
	_rm.set_shader_parameter("size", card.size)
	_rm.set_shader_parameter("grow", RIM_OUT)
	_rm.set_shader_parameter("now", _t)
	var to_c := card.get_global_transform().affine_inverse() * info.get_global_transform()
	var pt := to_c * Vector2.ZERO
	_rm.set_shader_parameter("panel_y", pt.y)
	_rm.set_shader_parameter("panel", Vector4(pt.x, pt.y, info.size.x, 0.0))
	_rm.set_shader_parameter("panel_r", Reveal.INFO_R)
	_rm.set_shader_parameter("rim_x", Vector2(Reveal.RIM_OUT + Reveal.RIM_WIDE * 0.5, card.size.x - Reveal.RIM_OUT - Reveal.RIM_WIDE * 0.5))
	_rm.set_shader_parameter("rim_w", Reveal.RIM_WIDE)
	_rm.set_shader_parameter("rim_up", Reveal.RIM_UP)
	# the ribbons: nothing stuck over them (their boxes from the water's, in the card's points)
	var fl := PackedVector4Array()
	var to_card := card.get_global_transform().affine_inverse()
	for n in card.find_children("*", "Control", true, false):
		if fl.size() >= 2 or not (n is RecordRibbon) or not (n as Control).is_visible_in_tree(): continue
		var rc := n as Control
		# (its own box, a little down from the top: grown, it swallowed the whole corner of the ribbon)
		var r: Rect2 = to_card * rc.get_global_transform() * Rect2(Vector2.ZERO, rc.size)
		r = Rect2(r.position + Vector2(0, 4), r.size - Vector2(0, 4)).grow_individual(2, 0, 2, 12)
		fl.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	while fl.size() < 2: fl.append(Vector4.ZERO)
	_rm.set_shader_parameter("flags", fl)
	_rm.set_shader_parameter("stir", _stir)
	_rm.set_shader_parameter("wet", smoothstep(0.0, 0.4, _wet))

func _send(ps: Vector2) -> void:
	_send_rim()
	_m.set_shader_parameter("size", ps)
	_m.set_shader_parameter("now", _t)
	# the screen's UV a point of the panel (by code: the GPU's own derivatives were wrong on iPhone — Yaga's shadows)
	var vs := get_viewport().get_visible_rect().size
	var sc := info.get_global_transform_with_canvas().get_scale()
	_m.set_shader_parameter("spx", sc / vs)
	_m.set_shader_parameter("head", _pos if _snap.is_empty() else (_snap.at as Vector2))
	_m.set_shader_parameter("dir", _dir.rotated(_yaw))
	_m.set_shader_parameter("beat", _beat)
	_m.set_shader_parameter("up", _up if _snap.is_empty() else 0.0)
	# a blink now and then: the lids over its gold, quick
	_blink_in -= get_process_delta_time()
	if _blink_in < -0.22: _blink_in = _rng.randf_range(2.5, 7.0)
	_m.set_shader_parameter("blink", 1.0 if _blink_in < 0.0 else 0.0)
	_m.set_shader_parameter("speed", clampf(_vel.length() / CHASE, 0.0, 1.0) * _up)
	_m.set_shader_parameter("sink_k", (1.0 - smoothstep(0.3, 1.4, float(_taken.t))) if not _taken.is_empty() else 0.0)
	if not _taken.is_empty(): _m.set_shader_parameter("sink_at", _taken.at)
	_m.set_shader_parameter("mud", _mud)
	_m.set_shader_parameter("burst", _burst)
	var bs := PackedVector4Array()
	for i in 12: bs.append(_bubs[i] if i < _bubs.size() else Vector4.ZERO)
	_m.set_shader_parameter("bubs", bs)
	var ss := PackedVector4Array()
	for i in 3:
		if i < _striders.size():
			var st: Dictionary = _striders[i]
			var sp2: Vector2 = st.p
			ss.append(Vector4(sp2.x, sp2.y, float(st.a), 1.0))
		else: ss.append(Vector4.ZERO)
	_m.set_shader_parameter("striders", ss)
	var sv := PackedVector4Array()
	for i in 3:
		if i < _striders.size():
			var st2: Dictionary = _striders[i]
			var vv: Vector2 = st2.v
			# the stroke: legs swept back fast (frames 0→4), held through the glide, brought forward (→6); the third
			# one is the common strider, one still frame
			var since := float(st2.get("push", 9.0))
			var fr := 7.0 if i == 2 else (since / 0.2 * 4.0 if since < 0.2 else (4.0 + (since - 0.45) / 0.3 * 2.0 if since > 0.45 else 4.0))
			if i != 2 and since > 0.75: fr = 6.0
			sv.append(Vector4(vv.x, vv.y, since, fr))
		else: sv.append(Vector4.ZERO)
	_m.set_shader_parameter("strider_v", sv)
	# the finger on the water: eased in and out, so the fronds part and drift back
	var on := _finger.x >= 0.0
	_fk = clampf(_fk + (1.0 if on else -1.0) * get_process_delta_time() / 0.25, 0.0, 1.0)
	if on:
		if _fpath.is_empty() or Vector2(_fpath[-1].x, _fpath[-1].y).distance_to(_finger) > 5.0 or _fk < 0.05:
			_fpath.append(Vector4(_finger.x, _finger.y, _t, 1.0))
			if _fpath.size() > 32: _fpath.pop_front()
		_fpos = _finger
	while not _fpath.is_empty() and _t - float(_fpath[0].z) > FAGE: _fpath.pop_front()
	_m.set_shader_parameter("finger", Vector4(_fpos.x, _fpos.y, smoothstep(0.0, 1.0, _fk), 0.0))
	var fp := PackedVector4Array()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in 32:
		if i < _fpath.size():
			var q: Vector4 = _fpath[i]
			fp.append(q)
			lo = lo.min(Vector2(q.x, q.y))
			hi = hi.max(Vector2(q.x, q.y))
		else: fp.append(Vector4(0, 0, -99, 0))
	_m.set_shader_parameter("fpath", fp)
	_m.set_shader_parameter("fpath_n", _fpath.size())
	_m.set_shader_parameter("fpath_box", Vector4(lo.x - 20.0, lo.y - 20.0, hi.x + 20.0, hi.y + 20.0) if not _fpath.is_empty() else Vector4(1, 1, -1, -1))
	var tr := PackedVector4Array()
	# (it went under: its trail breaks there — the next one starts anew)
	for i in 24: tr.append(_trail[i] if i < _trail.size() else Vector4.ZERO)
	_m.set_shader_parameter("trail", tr)
	var ws := PackedVector4Array()
	for w: Array in _words():
		if ws.size() >= 8: break
		var r: Rect2 = w[1]
		# (its text's own width, not the label's: a centred word in a wide label)
		var l := w[0] as Label
		var f := l.get_theme_font("font")
		var tw := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x if f else r.size.x
		var x0 := r.position.x
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: x0 = r.get_center().x - tw * 0.5
		elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: x0 = r.end.x - tw
		# (a gene's chip: its brass bar under the word is the label's whole width — the duckweed lay over it)
		# (the word floats: its window in the duckweed goes with it)
		var fo: Vector2 = _floats[l].get("off", Vector2.ZERO) if _floats.has(l) else Vector2.ZERO
		# (14.12, «a square after the snatch»: its window in the duckweed stayed open, empty — the duckweed closes over
		# it as it goes under, opens again as it comes up)
		if not _taken.is_empty() and _taken.label == l:
			var k := 1.0 - float(_taken.get("sink", 0.0))
			if k < 0.05: continue
			var cc := r.get_center()
			r = Rect2(cc - r.size * 0.5 * k, r.size * k)
			tw *= k
			x0 = cc.x - tw * 0.5
		if l.has_meta("chip"):
			ws.append(Vector4(r.position.x + fo.x, r.position.y + fo.y, r.size.x, r.size.y + 2.0))
			continue
		ws.append(Vector4(x0 + fo.x, r.position.y + fo.y, minf(tw, r.size.x), r.size.y))
	while ws.size() < 8: ws.append(Vector4.ZERO)
	_m.set_shader_parameter("words", ws)
	var rs := PackedVector4Array()
	for i in 10: rs.append(_rings[i] if i < _rings.size() else Vector4(0, 0, -99, 0))
	_m.set_shader_parameter("rings", rs)
	var dr := PackedVector4Array()
	var to_p := info.get_global_transform().affine_inverse()
	for n in info.find_children("*", "Button", true, false):
		var bt := n as Button
		if dr.size() >= 4 or not bt.is_visible_in_tree(): continue
		var r: Rect2 = to_p * bt.get_global_transform() * Rect2(Vector2.ZERO, bt.size)
		dr.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	while dr.size() < 4: dr.append(Vector4.ZERO)
	_m.set_shader_parameter("dry", dr)
	# (14.12, the user: the record's ribbon was under the water too) the ribbons in the panel's corners stay dry —
	# by their own coloured pixels inside their box (a box cut dry showed the bare slate round them)
	var fl := PackedVector4Array()
	for n in card.find_children("*", "Control", true, false):
		if fl.size() >= 2 or not (n is RecordRibbon) or not (n as Control).is_visible_in_tree(): continue
		var rc := n as Control
		# (the ribbon draws past its own box — its tail, its fold over the rim: half of it was left under the water)
		var r: Rect2 = (to_p * rc.get_global_transform() * Rect2(Vector2.ZERO, rc.size)).grow(40.0)
		fl.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	while fl.size() < 2: fl.append(Vector4.ZERO)
	_m.set_shader_parameter("flag", fl)

## the panel's words (not on its buttons), in the panel's points
func _words() -> Array:
	var to_p := info.get_global_transform().affine_inverse()
	var out := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.strip_edges() == "": continue
		var p := l.get_parent()
		var in_btn := false
		while p and p != info:
			if p is Button: in_btn = true
			p = p.get_parent()
		if in_btn: continue
		out.append([l, to_p * l.get_global_transform() * Rect2(Vector2.ZERO, l.size)])
	return out

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var pos := Vector2.ZERO
	var press := 0
	if e is InputEventScreenTouch:
		pos = (e as InputEventScreenTouch).position
		press = 1 if (e as InputEventScreenTouch).pressed else -1
	elif e is InputEventScreenDrag:
		pos = (e as InputEventScreenDrag).position
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (e as InputEventMouseButton).position
		press = 1 if (e as InputEventMouseButton).pressed else -1
	elif e is InputEventMouseMotion and _finger.x >= 0.0:
		pos = (e as InputEventMouseMotion).position
	else: return
	if press < 0:
		_finger = Vector2(-1, -1)
		return
	if not info.get_global_rect().has_point(pos):
		_finger = Vector2(-1, -1)
		return
	var lp := info.get_global_transform().affine_inverse() * pos
	# a tap on its head: it ducks under
	if press > 0 and _state == "drift" and lp.distance_to(_pos) < HEAD_PT * 0.35:
		_finger = Vector2(-1, -1)
		_sink()
		_ring(_pos, 1.0)
		return
	if press > 0:
		_ring(lp, 0.35)
		_g_from = lp
		_g_t = Time.get_ticks_msec() / 1000.0
	if press > 0 or _finger.x >= 0.0:
		_finger = lp
		# (15.12, «a finger through the duckweed turns the card over»: as the lion's pelt) a quick flick mostly
		# sideways is the inventory's swipe to the next stone; a slower stroke, or one up or down, keeps the stack still
		if press == 0:
			var g := lp - _g_from
			var flick := Time.get_ticks_msec() / 1000.0 - _g_t < 0.45 and absf(g.x) > absf(g.y) * 1.5
			if not flick: Engine.set_meta("card_turn_ms", Time.get_ticks_msec())
		# (14.12, «let the duckweed part as a finger is drawn through the swamp») as from a strider: round the finger
