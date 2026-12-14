class_name CardLurker
extends Control
## (14.12) The alligator's legend, «the lurker» (SpecSkullFx: its eyes live in the skull's sockets), and its card:
## - the info panel's slate is a swamp (card_swamp.gdshader): dark peaty water, rafts of duckweed, the sky on it;
## - an alligator lies in it: only its eyes and nostrils come up through the water, its head a dark shape under it.
##   While they are up, the skull's own eyes go dark — they have left it. It drifts slowly about, a V of ripples
##   behind it, blinks, its pupils on your finger; hold a finger on the panel and it comes for it. After a while it
##   sinks, a few bubbles, and comes up somewhere else;
## - a tap on its eyes: it ducks under with a splash;
## - a tap on the stone: it lunges — its jaws burst up out of the water and slam shut on one of the panel's words,
##   and drag it under (card_sink.gdshader; now and then in a death roll, the word turning over as it goes). A few
##   seconds later the word bobs back up, wet.
## Keys: `lurk_tap=S` a tap on the stone at S s, `lurk_roll` every lunge a death roll, `lurk_up` up at once.

const SPEED := 11.0          # pt/s, drifting
const CHASE := 22.0          # pt/s, coming for a finger
const RISE_T := 1.3
const SINK_T := 0.9
const SNAP_T := 0.9          # the lunge's jaws, s
const UNDER_HOLD := Vector2(3.5, 5.0)   # how long a word stays under
const ROLL_P := 0.25         # a death roll

var card: Control
var view: SpecView
var info: Control
var eyes_m: StandardMaterial3D     # the skull's own irises (they go dark while it is up)
var eyes_e := 1.0
var _water: ColorRect
var _m: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _state := "under"
var _st := 0.0               # time in this state
var _wait := 1.2             # under: how long till it rises
var _drift_for := 12.0
var _up := 0.0
var _pos := Vector2(-999, -999)
var _dir := Vector2.RIGHT
var _vel := Vector2.ZERO
var _goal := Vector2.ZERO
var _goal_in := 0.0
var _finger := Vector2(-1, -1)
var _blink := 0.0
var _blink_in := 3.0
var _look := Vector2.ZERO
var _rings: Array = []       # Vector4 x, y, born, strength
var _snap := {}              # {at, from, t, label, roll}
var _taken := {}             # {label, mat0, t, hold, roll, phase: "down"|"under"|"up", wet}
var _cool := 0.0
var _test_tap := -1.0
var _test_roll := false

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "lurker" or card_.has_meta("lurk_card"): return
	card_.set_meta("lurk_card", true)
	# (a tap on this stone is its lunge: the callouts open from the badges, Reveal)
	p.set_meta("lurk_tap", true)
	var cl := CardLurker.new()
	cl.card = card_
	cl.view = view_
	cl.info = info_
	var h: Node3D = p if p.has_meta("lurker") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("lurker"):
				h = n as Node3D
				break
	if h:
		var md: Dictionary = h.get_meta("lurker")
		if md.has("iris"):
			cl.eyes_m = md.iris
			cl.eyes_e = cl.eyes_m.emission_energy_multiplier
	card_.add_child(cl)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("lurk_tap="): _test_tap = float(ar.get_slice("=", 1))
		if ar == "lurk_roll": _test_roll = true
		if ar == "lurk_up": _wait = 0.0
	# the water: inside the info panel, over its slate (its first child) and under its words
	_water = ColorRect.new()
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = Keep.res("res://shaders/card_swamp.gdshader") as Shader
	_water.material = _m
	info.add_child(_water)
	info.move_child(_water, mini(1, info.get_child_count() - 1))
	# (the panel is a container: it lays its children out inside its margins — the water back over the whole panel)
	if info is Container: (info as Container).sort_children.connect(_place)
	tree_exiting.connect(_cleanup)
	view.tapped.connect(_lunge)
	if eyes_m: _m.set_shader_parameter("iris_col", Vector3(eyes_m.emission.r, eyes_m.emission.g, eyes_m.emission.b))
	_place()

func _place() -> void:
	if is_instance_valid(_water) and is_instance_valid(info):
		_water.position = Vector2.ZERO
		_water.size = info.size

func _cleanup() -> void:
	if is_instance_valid(_water): _water.queue_free()
	_give_back(true)
	if is_instance_valid(eyes_m): eyes_m.emission_energy_multiplier = eyes_e

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	_st += dt
	_cool = maxf(0.0, _cool - dt)
	_place()
	var ps := info.size
	if _pos.x < -900.0: _pos = Vector2(ps.x * 0.6, ps.y * 0.45)
	if _test_tap > 0.0 and _t >= _test_tap:
		_test_tap = -1.0
		_lunge()
	match _state:
		"under":
			_up = maxf(0.0, _up - dt / SINK_T)
			# a bubble now and then where it lies
			if _rng.randf() < dt * 0.6: _ring(_pos + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 10)), 0.25)
			if _st >= _wait:
				_rise_at(_spot(ps))
		"rise":
			_up = minf(1.0, _st / RISE_T)
			if _st >= RISE_T:
				_go("drift")
				_drift_for = _rng.randf_range(10.0, 18.0)
		"drift":
			_up = 1.0
			_drift(dt, ps)
			if _st >= _drift_for and _finger.x < 0.0: _sink()
		"sink":
			_up = maxf(0.0, 1.0 - _st / SINK_T)
			if _st >= SINK_T:
				_go("under")
				_wait = _rng.randf_range(3.0, 7.0)
		"lunge":
			_up = 1.0
			var s := float(_snap.t) + dt
			_snap.t = s
			# the head follows the jaws to the word
			_pos = _pos.lerp(_snap.at as Vector2, minf(1.0, dt * 9.0))
			if s >= 0.24 and not _snap.get("shut", false):
				_snap.shut = true
				_shut()
			if s >= SNAP_T:
				_snap = {}
				_go("sink")
	_eyes(dt)
	_word(dt)
	# the skull's own eyes go dark while its eyes are up here
	if is_instance_valid(eyes_m): eyes_m.emission_energy_multiplier = eyes_e * (1.0 - 0.92 * _up)
	_send(ps)

func _go(s: String) -> void:
	_state = s
	_st = 0.0

## a place for it to come up: well inside the panel, clear of its buttons where it can be
func _spot(ps: Vector2) -> Vector2:
	return Vector2(_rng.randf_range(ps.x * 0.18, ps.x * 0.82), _rng.randf_range(ps.y * 0.18, ps.y * 0.7))

func _rise_at(at: Vector2) -> void:
	_pos = at
	_dir = Vector2.from_angle(_rng.randf() * TAU)
	_vel = Vector2.ZERO
	_go("rise")
	_ring(at, 0.6)
	_ring(at + _dir * 30.0, 0.35)
	if view.is_visible_in_tree(): Sfx.play("lurk_rise")

func _sink() -> void:
	if _state in ["under", "sink"]: return
	_go("sink")
	_ring(_pos, 0.7)
	if view.is_visible_in_tree(): Sfx.play("lurk_sink")

## drifting: to a goal of its own every few seconds, or to a finger held on the panel; it turns slowly, a log
func _drift(dt: float, ps: Vector2) -> void:
	var sp := SPEED
	if _finger.x >= 0.0:
		_goal = _finger
		sp = CHASE
	else:
		_goal_in -= dt
		if _goal_in <= 0.0 or _pos.distance_to(_goal) < 12.0:
			_goal = _spot(ps)
			_goal_in = _rng.randf_range(4.0, 8.0)
	var to := _goal - _pos
	var want := to.normalized() if to.length() > 4.0 else _dir
	# turn slowly toward it (no faster than 0.9 rad/s)
	var a := _dir.angle_to(want)
	_dir = _dir.rotated(clampf(a, -0.9 * dt, 0.9 * dt))
	var go := sp * clampf(to.length() / 30.0, 0.0, 1.0) * clampf(1.0 - absf(a) / PI, 0.2, 1.0)
	# (coming for a finger: it stops short of it, its snout to it)
	if _finger.x >= 0.0 and to.length() < 40.0: go = 0.0
	_vel = _vel.lerp(_dir * go, minf(1.0, dt * 2.0))
	_pos += _vel * dt
	_pos = _pos.clamp(Vector2(14, 14), ps - Vector2(14, 14))

func _eyes(dt: float) -> void:
	_blink_in -= dt
	if _blink_in <= 0.0:
		_blink = 0.18
		_blink_in = _rng.randf_range(2.8, 6.0)
	_blink = maxf(0.0, _blink - dt)
	var target := Vector2.ZERO
	if _finger.x >= 0.0: target = (_finger - _pos).normalized()
	elif not _snap.is_empty(): target = ((_snap.at as Vector2) - _pos).normalized()
	_look = _look.lerp(target, minf(1.0, dt * 4.0))

## the lunge: a tap on the stone — the jaws come up and shut on the nearest word, and drag it under
func _lunge() -> void:
	if _cool > 0.0 or not _snap.is_empty() or not _taken.is_empty(): return
	var words := _words()
	if words.is_empty(): return
	# (from under, it comes up first right by the word)
	var best: Array = words[0]
	var bd := INF
	for w: Array in words:
		var d := (w[1] as Rect2).get_center().distance_to(_pos)
		if d < bd:
			bd = d
			best = w
	var at := (best[1] as Rect2).get_center()
	if _state in ["under", "sink", "rise"]:
		_pos = at - Vector2.from_angle(_rng.randf() * TAU) * 60.0
		_pos = _pos.clamp(Vector2(14, 14), info.size - Vector2(14, 14))
	_dir = (at - _pos).normalized() if at.distance_to(_pos) > 1.0 else _dir
	_snap = {at = at, from = _pos, t = 0.0, label = best[0]}
	_go("lunge")
	_cool = 3.0
	_ring(_pos, 1.0)
	if view.is_visible_in_tree():
		Sfx.play("lurk_lunge")
		Sfx.buzz(30)

## the jaws shut: a splash, and the word is taken under
func _shut() -> void:
	var at: Vector2 = _snap.at
	_ring(at, 1.2)
	_ring(at + Vector2(10, 4), 0.6)
	if view.is_visible_in_tree():
		Sfx.play("lurk_snap")
		Sfx.buzz(60)
	var l := _snap.label as Label
	if not is_instance_valid(l): return
	var m := ShaderMaterial.new()
	m.shader = Keep.res("res://shaders/card_sink.gdshader") as Shader
	var roll := _test_roll or _rng.randf() < ROLL_P
	_taken = {label = l, mat0 = l.material, mat = m, t = 0.0, hold = _rng.randf_range(UNDER_HOLD.x, UNDER_HOLD.y),
		roll = (TAU * 2.0 * (1.0 if _rng.randf() < 0.5 else -1.0)) if roll else 0.0, at = at}
	m.set_shader_parameter("box", l.size)
	l.material = m
	if roll and view.is_visible_in_tree():
		# a death roll: the water churns, the phone shudders with it
		for i in 4:
			get_tree().create_timer(0.15 + i * 0.22).timeout.connect(func() -> void:
				if is_instance_valid(self): _ring(at + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-6, 6)), 0.8)
				Sfx.buzz(40))

## the taken word: down, under a while, back up wet, dried off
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
		var k := (t - 0.55 - hold) / 0.9
		sink = 1.0 - smoothstep(0.0, 1.0, k)
		wet = 1.0
		if not _taken.get("rose", false):
			_taken.rose = true
			_ring(_taken.at as Vector2, 0.6)
			if view.is_visible_in_tree(): Sfx.play("lurk_rise")
	else:
		wet = 1.0 - clampf((t - 1.45 - hold) / 3.0, 0.0, 1.0)
	m.set_shader_parameter("box", l.size)
	m.set_shader_parameter("sink", sink)
	m.set_shader_parameter("roll", float(_taken.roll))
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("now", _t)
	if t >= 4.45 + hold: _give_back()

func _give_back(now := false) -> void:
	if _taken.is_empty(): return
	var l := _taken.label as Label
	if is_instance_valid(l): l.material = _taken.mat0
	_taken = {}

func _ring(at: Vector2, k: float) -> void:
	_rings.append(Vector4(at.x, at.y, _t, k))
	if _rings.size() > 10: _rings.pop_front()

func _send(ps: Vector2) -> void:
	_m.set_shader_parameter("size", ps)
	_m.set_shader_parameter("now", _t)
	_m.set_shader_parameter("head", _pos)
	_m.set_shader_parameter("dir", _dir)
	_m.set_shader_parameter("up", _up)
	_m.set_shader_parameter("speed", clampf(_vel.length() / CHASE, 0.0, 1.0) * _up)
	_m.set_shader_parameter("look", _look)
	_m.set_shader_parameter("lid", 1.0 - absf(_blink / 0.09 - 1.0) if _blink > 0.0 else 0.0)
	_m.set_shader_parameter("dilate", 1.0 if _finger.x >= 0.0 or not _snap.is_empty() else 0.15)
	var rs := PackedVector4Array()
	for i in 10:
		rs.append(_rings[i] if i < _rings.size() else Vector4(0, 0, -99, 0))
	_m.set_shader_parameter("rings", rs)
	if _snap.is_empty():
		_m.set_shader_parameter("snap", Vector4(-999, -999, 9, 0))
	else:
		var at: Vector2 = _snap.at
		_m.set_shader_parameter("snap", Vector4(at.x, at.y, float(_snap.t), 1.0))
		_m.set_shader_parameter("snap_from", _snap.from)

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
	# a tap right on its eyes: it ducks under
	if press > 0 and _state == "drift" and lp.distance_to(_pos) < 22.0:
		_finger = Vector2(-1, -1)
		_sink()
		_ring(_pos, 1.0)
		return
	if press > 0 or _finger.x >= 0.0: _finger = lp
