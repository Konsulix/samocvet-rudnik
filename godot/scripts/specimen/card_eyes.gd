class_name CardEyes
extends Control
## (11.12) The watching eyes (SpecSkullFx._watching) and their card: the card breaks out in eyes. Decided with the user:
## many restless eyes, as the Kraken's on the board — uneasy, a little creepy; a shader; sounds; the whisper and the
## great eye. First try: lone eyes in the card's free places — «stuck on, a scattered mess». Now (asked: «clusters,
## in the corners, never mind what's under them — a trypophobe's nightmare»):
##  - clusters of eyes packed close, a great one in the middle, smaller and smaller out to the edge, near round — in
##    three or four parts of the card (its corners, its sides), over whatever is there; each cluster opens from its
##    middle out, one eye after another, faster and faster (shaders/card_eyes.gdshader, an eye a quad of a MultiMesh);
##  - each eye restless, its own way: darts, bursts of quick darts, a roll round, a squint, a blink; a cluster now and
##    then blinks in a wave out from its middle. Now and then they all freeze and stare at you together;
##  - a finger on the card: they follow it, the far ones late. Touch a cluster: it blinks away from the finger in a
##    wave. Reach for Sell: all of them turn on the button and narrow;
##  - a whisper: now and then a word of the panel is something else for a blink («It sees you»);
##  - leave the card be (no touch, 15 s): the clusters shut, the card goes dark, one great eye opens over the panel,
##    looks, stares at you, and shuts.

const CAP := 240                 # instances in the MultiMesh
const QUAD := 2.7                # the eye's quad, in its half-widths (shaders/card_eyes.gdshader)
const WHISPERS := ["It sees you", "Don't", "Look closer", "Stay", "Not yet", "Behind you", "Closer"]
const WHISPERS_OF := {human = ["Mine", "Who are you"], bird = ["Nevermore"], beast = ["Hungry", "Run"]}
const IDLE_GREAT := 15.0

static var test_great := 0.0     # test key (-- eyes_great=S): the great eye after S s, whatever
static var test_fast := false    # test key (-- eyes_fast): every cluster grown at once

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var look_d: Dictionary
var _mmi: MultiMeshInstance2D
var _mm: MultiMesh
var _dark: ColorRect
var _clusters: Array = []        # {c, r, start, eyes (indices, from the middle out), shown}
var _eyes: Array = []            # of Dictionary
var _age := 0.0
var _stare_at := 0.0
var _stare_until := -1.0
var _finger := Vector2(-1, -1)
var _finger_t := -10.0
var _sell: Button
var _sell_on := false
var _idle := 0.0
var _great := {}
var _great_cool := 0.0
var _whisper_at := 0.0
var _whisper := {}
var _open_snd := 0.0
var _rng := RandomNumberGenerator.new()

## p: the built find; only one with the watching eyes
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	# (the skull may stand under the find's root: its own node carries the mark, as Yaga's)
	var h: Node3D = p if p.has_meta("watching") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("watching"):
				h = n as Node3D
				break
	if h == null: return
	var ce := CardEyes.new()
	ce.card = card_
	ce.view = view_
	ce.info = info_
	ce.find = p
	ce.look_d = h.get_meta("watching")
	card_.add_child(ce)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("eyes_great="): test_great = float(ar.get_slice("=", 1))
		if ar == "eyes_fast": test_fast = true
	_stare_at = _rng.randf_range(8.0, 12.0)
	_whisper_at = _rng.randf_range(9.0, 15.0)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _quad()
	_mm.instance_count = CAP
	_mm.visible_instance_count = 0
	_mmi = MultiMeshInstance2D.new()
	_mmi.multimesh = _mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_eyes.gdshader")
	var c: Color = look_d.get("col", Color(1, 0.3, 0.1))
	m.set_shader_parameter("iris", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("glow", float(look_d.get("glow", 1.0)))
	m.set_shader_parameter("pupil", {"slit": 0, "round": 1, "bar": 2}.get(String(look_d.get("pupil", "slit")), 0))
	m.set_shader_parameter("bird", 1 if look_d.get("bird", false) else 0)
	_mmi.material = m
	add_child(_mmi)
	tree_exiting.connect(func() -> void:
		_unwhisper()
		if is_instance_valid(_sell): _sell.rotation = 0.0)
	# (the clusters are planned once the card is laid out)
	get_tree().create_timer(0.3).timeout.connect(_plan)

## a unit quad, its UVs the 2D way up (a QuadMesh is y-up: the eye came out upside down)
func _quad() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var h := QUAD * 0.5
	a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return am

func _kind() -> String:
	if look_d.get("bird", false): return "bird"
	return "human" if float(look_d.get("glow", 0.0)) > 2.0 else "beast"

func _to_card(global: Vector2) -> Vector2:
	return card.get_global_transform().affine_inverse() * global

func _rect_of(c: Control) -> Rect2:
	return card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

# ---------------------------------------------------------------- the clusters

## three or four clusters in the card's corners and on its sides, each packed with eyes: a great one in the middle,
## smaller and smaller out to the edge
func _plan() -> void:
	if not is_instance_valid(card) or not is_instance_valid(view) or not is_instance_valid(info): return
	var W := card.size.x
	var H := card.size.y
	var win := _rect_of(view)
	var ig := _rect_of(info)
	# (the close cross stays clear: the card must still shut)
	var keep_out := []
	for b in card.find_children("*", "Button", true, false):
		if not info.is_ancestor_of(b): keep_out.append(_rect_of(b as Control).grow(6.0))
	var corners := [Vector2(26, 96), Vector2(W - 26, 110), Vector2(26, H - 30), Vector2(W - 26, H - 30)]
	var sides := [Vector2(22, win.get_center().y + 20.0), Vector2(W - 22, win.get_center().y - 30.0),
		Vector2(ig.position.x + 40.0, ig.position.y + 4.0), Vector2(ig.end.x - 40.0, ig.position.y + 4.0)]
	corners.shuffle()
	sides.shuffle()
	var spots := [corners[0], corners[1], sides[0]]
	if _rng.randf() < 0.7: spots.append(corners[2])
	if _rng.randf() < 0.4: spots.append(sides[1])
	var t0 := 0.8
	for sp: Vector2 in spots:
		var R := _rng.randf_range(48.0, 82.0)
		var c := sp + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-10, 10))
		var cl := {c = c, r = R, start = 0.0 if test_fast else t0, eyes = [], shown = 0, next = 0.0, wave_at = _rng.randf_range(4.0, 9.0)}
		t0 += _rng.randf_range(1.6, 3.4)
		_pack(cl, W, H, keep_out)
		_clusters.append(cl)

func _pack(cl: Dictionary, W: float, H: float, keep_out: Array) -> void:
	var c: Vector2 = cl.c
	var R: float = cl.r
	var big := R * _rng.randf_range(0.17, 0.24)
	var mine := []
	# (packed tight: each new eye as big as its place allows, up to the size its distance from the middle wants — the
	# first try took a size and kept it only where it fitted, and left the gaps empty)
	for k in 2600:
		if _eyes.size() >= CAP - 2: break
		var d := sqrt(_rng.randf()) if k > 0 else 0.0
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * d * R
		var want := lerpf(big, 3.6, pow(d, 0.7)) * _rng.randf_range(0.85, 1.12)
		if k == 0: want = big * 1.15
		var r := want
		r = minf(r, minf(minf(p.x - 3.0, p.y - 3.0), minf(W - 3.0 - p.x, H - 3.0 - p.y)))
		for ko: Rect2 in keep_out:
			if ko.has_point(p): r = 0.0
		if r < 3.2: continue
		for e: Dictionary in _eyes:
			var gap := (e.p as Vector2).distance_to(p) / 1.04 - float(e.r) - 0.6
			if gap < r:
				r = gap
				if r < 3.2: break
		if r < 3.2 or r < want * 0.6: continue
		var e := {p = p, r = r, ang = _rng.randf_range(-0.5, 0.5), round = clampf(_rng.randf_range(0.55, 1.0) - (0.25 if r > 9.0 else 0.0), 0.2, 1.0),
			d = d + _rng.randf_range(0.0, 0.08), open = 0.0, open_to = 0.0, look = Vector2.ZERO, look_to = Vector2.ZERO,
			next = 0.5, burst = 0, roll_until = -1.0, roll_a = 0.0, blink_at = 1000.0, blink_len = 0.2, squint = 0.0,
			squint_until = -1.0, flinch = 0.0, dil = 1.0, seed = _rng.randf(), shut_until = -1.0, grow = 0.0}
		_eyes.append(e)
		mine.append(_eyes.size() - 1)
	mine.sort_custom(func(a: int, b: int) -> bool: return float(_eyes[a].d) < float(_eyes[b].d))
	cl.eyes = mine

## the cluster's next eyes open: from its middle out, faster and faster
func _grow(dt: float) -> void:
	if not _great.is_empty(): return
	for cl: Dictionary in _clusters:
		if _age < float(cl.start) or int(cl.shown) >= (cl.eyes as Array).size(): continue
		cl.next = float(cl.next) - dt
		while float(cl.next) <= 0.0 and int(cl.shown) < (cl.eyes as Array).size():
			var e: Dictionary = _eyes[cl.eyes[cl.shown]]
			e.open_to = 1.0
			e.blink_at = _age + _rng.randf_range(1.5, 5.0)
			cl.shown = int(cl.shown) + 1
			cl.next = float(cl.next) + (0.0 if test_fast else maxf(0.03, 0.42 * pow(0.9, float(cl.shown))))
			if _age - _open_snd > 0.22:
				_open_snd = _age
				Sfx.play("eye_open")

## a cluster blinks in a wave out from a point
func _wave(cl: Dictionary, from: Vector2, shut := 0.16) -> void:
	for i: int in cl.eyes:
		var e: Dictionary = _eyes[i]
		if float(e.open_to) <= 0.0: continue
		e.blink_at = _age + (e.p as Vector2).distance_to(from) / 160.0
		e.blink_len = shut

# ---------------------------------------------------------------- touch

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(card): return
	var pos := Vector2(-1, -1)
	var press := false
	if ev is InputEventScreenTouch:
		pos = (ev as InputEventScreenTouch).position
		press = (ev as InputEventScreenTouch).pressed
		if not press: _finger_t = _age - 0.6
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT: return
		pos = mb.position
		press = mb.pressed
	elif ev is InputEventMouseMotion:
		pos = (ev as InputEventMouseMotion).position
	if pos.x < 0.0: return
	_idle = 0.0
	var cp := _to_card(get_viewport().get_canvas_transform().affine_inverse() * pos)
	if not Rect2(Vector2.ZERO, card.size).has_point(cp): return
	_finger = cp
	_finger_t = _age
	# touched a cluster: it blinks away from the finger in a wave, and the eyes under it flinch shut a while
	if press and _great.is_empty():
		for cl: Dictionary in _clusters:
			if (cl.c as Vector2).distance_to(cp) < float(cl.r) * 1.1 and int(cl.shown) > 0:
				_wave(cl, cp, 0.3)
				for i: int in cl.eyes:
					var e: Dictionary = _eyes[i]
					if (e.p as Vector2).distance_to(cp) < float(e.r) + 14.0 and float(e.open_to) > 0.0:
						e.shut_until = _age + 1.4
						e.flinch = 1.0
				Sfx.play("eye_shut")
				Sfx.buzz(14)
				break

func _sell_button() -> Button:
	if is_instance_valid(_sell): return _sell
	for b in info.find_children("*", "Button", true, false):
		var bt := b as Button
		if bt.text.begins_with("Sell"):
			_sell = bt
			bt.button_down.connect(func() -> void: _sell_on = true)
			bt.button_up.connect(func() -> void: _sell_on = false)
			bt.mouse_entered.connect(func() -> void: _sell_on = true)
			bt.mouse_exited.connect(func() -> void: _sell_on = false)
			return bt
	return null

# ---------------------------------------------------------------- the whisper

func _whisper_now() -> void:
	var labels := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.text.length() >= 3 and not l.get_parent() is Button: labels.append(l)
	if labels.is_empty(): return
	var l: Label = labels[_rng.randi() % labels.size()]
	var pool: Array = WHISPERS + (WHISPERS_OF.get(_kind(), []) as Array)
	var w: String = pool[_rng.randi() % pool.size()]
	if l.text.replace(",", "").replace(".", "").is_valid_int() and _rng.randf() < 0.5: w = "Do not sell me"
	_whisper = {label = l, was = l.text, said = w, t = 0.0}
	Sfx.play("eye_whisper")
	# all of them glance at it
	var at := _rect_of(l).get_center()
	for e: Dictionary in _eyes: _aim(e, at, true)

func _unwhisper() -> void:
	if _whisper.is_empty(): return
	var l: Label = _whisper.label
	if is_instance_valid(l):
		if l.text == _whisper.said: l.text = _whisper.was
		l.remove_theme_color_override("font_color")
	_whisper = {}

func _whisper_tick(dt: float) -> void:
	if _whisper.is_empty(): return
	var l: Label = _whisper.label
	if not is_instance_valid(l):
		_whisper = {}
		return
	_whisper.t = float(_whisper.t) + dt
	var tt: float = _whisper.t
	# it flickers in and out, three times, then holds a moment and is gone
	var on := tt < 1.1 and (tt > 0.6 or fmod(tt, 0.16) < 0.09)
	if on:
		if l.text == _whisper.was: l.text = _whisper.said
		l.add_theme_color_override("font_color", Color(0.85, 0.2, 0.15))
	else:
		if l.text == _whisper.said: l.text = _whisper.was
		l.remove_theme_color_override("font_color")
	if tt > 1.1: _unwhisper()

# ---------------------------------------------------------------- living

## look at a point of the card from this eye
func _aim(e: Dictionary, at: Vector2, now := false) -> void:
	var d := (at - (e.p as Vector2)).rotated(-float(e.ang))
	e.look_to = (d / (d.length() + 60.0) * 1.6).limit_length(1.0)
	if now: e.next = _age + _rng.randf_range(0.6, 1.0)

func _restless(e: Dictionary, dt: float) -> void:
	if _age >= float(e.roll_until) and _age >= float(e.next):
		var pick := _rng.randf()
		if int(e.burst) > 0:
			e.burst = int(e.burst) - 1
			e.next = _age + _rng.randf_range(0.07, 0.16)
		elif pick < 0.1:
			e.roll_until = _age + _rng.randf_range(0.7, 1.3)
			e.roll_a = _rng.randf() * TAU
			e.next = e.roll_until
		elif pick < 0.4:
			e.burst = _rng.randi_range(2, 4)
			e.next = _age + 0.1
		else:
			e.next = _age + _rng.randf_range(0.25, 1.6)
		e.look_to = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).limit_length(1.0)
	if _age < float(e.roll_until):
		e.roll_a = float(e.roll_a) + dt * 9.0
		e.look_to = Vector2.from_angle(float(e.roll_a))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(find) or not is_instance_valid(card):
		queue_free()
		return
	if not view.is_visible_in_tree(): return
	# over the whole card (as the heart's vessels: a child of the card, laid out inside its padding)
	position = ((get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
	size = card.size
	_dark.size = card.size
	_age += dt
	_idle += dt
	_great_cool = maxf(0.0, _great_cool - dt)
	_sell_button()
	_grow(dt)
	# all at once: freeze, stare at you
	if _great.is_empty() and _age >= _stare_at:
		_stare_until = _age + _rng.randf_range(1.6, 2.4)
		_stare_at = _stare_until + _rng.randf_range(9.0, 15.0)
		Sfx.play("eye_stare")
		Sfx.buzz(10)
	var staring := _age < _stare_until
	# a cluster blinks in a wave out from its middle, now and then
	for cl: Dictionary in _clusters:
		if _great.is_empty() and _age >= float(cl.wave_at) and int(cl.shown) > 3:
			cl.wave_at = _age + _rng.randf_range(5.0, 11.0)
			if not staring: _wave(cl, cl.c)
	# the whisper
	if _great.is_empty() and _age >= _whisper_at:
		_whisper_now()
		_whisper_at = _age + _rng.randf_range(16.0, 28.0)
	_whisper_tick(dt)
	# left alone long enough: the great eye
	if _great.is_empty() and _great_cool <= 0.0 and (_idle >= IDLE_GREAT or (test_great > 0.0 and _age >= test_great)):
		test_great = 0.0
		_great = {t = 0.0}
	var finger := _age - _finger_t < 0.8
	var sell := _sell_on and is_instance_valid(_sell)
	var sell_at := _rect_of(_sell).get_center() if sell else Vector2.ZERO
	if sell:
		_sell.pivot_offset = _sell.size / 2.0
		_sell.rotation = sin(_age * 47.0) * 0.012
	elif is_instance_valid(_sell) and _sell.rotation != 0.0:
		_sell.rotation = 0.0
	var dark := 0.0
	if not _great.is_empty(): dark = _great_tick(dt)
	_dark.color = Color(0, 0, 0, dark)
	for e: Dictionary in _eyes:
		if float(e.open_to) <= 0.0 and float(e.grow) <= 0.0: continue
		var dist := 0.0
		if staring:
			e.look_to = Vector2.ZERO
			e.dil = lerpf(float(e.dil), 1.6, 1.0 - exp(-dt * 10.0))
		elif sell:
			_aim(e, sell_at)
			e.squint = lerpf(float(e.squint), 0.7, 1.0 - exp(-dt * 8.0))
			e.dil = lerpf(float(e.dil), 0.7, 1.0 - exp(-dt * 6.0))
		elif finger:
			dist = (e.p as Vector2).distance_to(_finger)
			_aim(e, _finger)
			e.dil = lerpf(float(e.dil), 0.8, 1.0 - exp(-dt * 6.0))
		else:
			_restless(e, dt)
			e.dil = lerpf(float(e.dil), 1.0, 1.0 - exp(-dt * 3.0))
			if _age >= float(e.squint_until) + 3.0 and _rng.randf() < dt * 0.08:
				e.squint_until = _age + _rng.randf_range(0.6, 1.4)
		if not sell:
			e.squint = lerpf(float(e.squint), 0.55 if _age < float(e.squint_until) else 0.0, 1.0 - exp(-dt * 8.0))
		var spd := 28.0 if not finger else 30.0 / (1.0 + dist / 90.0)
		e.look = (e.look as Vector2).lerp(e.look_to, 1.0 - exp(-dt * spd))
		# the lids: opening wet, a blink now and then, a wave, shut a while when touched
		var to: float = e.open_to
		var bl: float = e.blink_len
		if float(e.open_to) > 0.0 and _age >= float(e.blink_at) + bl:
			e.blink_at = _age + (0.25 if _rng.randf() < 0.15 else _rng.randf_range(2.5, 8.0))
			e.blink_len = 0.2
			bl = 0.2
		var b := _age - float(e.blink_at)
		if not staring and b >= 0.0 and b < bl: to = minf(to, absf(b - bl * 0.5) / (bl * 0.5))
		if _age < float(e.shut_until): to = 0.0
		var rate := 3.0 if float(e.open) < to else 22.0
		e.open = move_toward(float(e.open), to, dt * rate)
		# a new eye swells out as it opens
		e.grow = move_toward(float(e.grow), 1.0 if float(e.open_to) > 0.0 else 0.0, dt * 3.0)
		e.flinch = maxf(0.0, float(e.flinch) - dt * 1.5)
	_send()

## the great eye: the clusters shut, the card goes dark, one eye opens over the panel, looks about, stares, shuts, and
## the clusters open again, each from its middle. Returns how dark the card is.
func _great_tick(dt: float) -> float:
	var g := _great
	g.t = float(g.t) + dt
	var tt: float = g.t
	if not g.has("shut"):
		g.shut = true
		for e: Dictionary in _eyes:
			e.shut_until = _age + 1000.0
	if tt > 1.3 and not g.has("eye"):
		var ig := _rect_of(info)
		var r := ig.size.x * 0.36
		g.eye = {p = Vector2(ig.get_center().x, ig.position.y + minf(ig.size.y * 0.45, r * 0.8)), r = r, ang = 0.0, round = 0.7,
			open = 0.0, look = Vector2.ZERO, dil = 1.0, seed = _rng.randf(), squint = 0.0, flinch = 0.0, grow = 1.0}
		Sfx.play("eye_great")
		Sfx.buzz(40)
	var dark := clampf(tt / 1.2, 0.0, 1.0) * 0.6
	if g.has("eye"):
		var ge: Dictionary = g.eye
		var u := tt - 1.3
		ge.open = clampf(u / 1.6, 0.0, 1.0) * (1.0 - clampf((u - 6.2) / 0.8, 0.0, 1.0))
		if u < 4.6:
			ge.look = Vector2(sin(u * 0.9) * 0.8, cos(u * 0.6) * 0.5)
			ge.dil = 1.0
		else:
			ge.look = (ge.look as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-dt * 6.0))
			ge.dil = lerpf(float(ge.dil), 1.7, 1.0 - exp(-dt * 4.0))
		if u > 4.6 and not ge.has("stared"):
			ge.stared = true
			Sfx.play("eye_stare")
			Sfx.buzz(25)
		if u > 7.0: dark *= clampf(1.0 - (u - 7.0) / 1.0, 0.0, 1.0)
		if u > 8.0:
			_great = {}
			_great_cool = 40.0
			_idle = 0.0
			for cl: Dictionary in _clusters:
				for i: int in cl.eyes:
					var e: Dictionary = _eyes[i]
					e.shut_until = _age + 0.3 + (e.p as Vector2).distance_to(cl.c) / 120.0
					e.blink_at = _age + _rng.randf_range(3.0, 7.0)
			return 0.0
	return dark

func _put(i: int, e: Dictionary) -> void:
	var r: float = float(e.r) * lerpf(0.55, 1.0, float(e.grow))
	_mm.set_instance_transform_2d(i, Transform2D(float(e.ang), Vector2(r, r), 0.0, e.p as Vector2))
	var lk: Vector2 = e.look
	_mm.set_instance_color(i, Color(float(e.open), lk.x, lk.y, float(e.dil)))
	_mm.set_instance_custom_data(i, Color(float(e.seed), float(e.squint), float(e.flinch), float(e.round)))

func _send() -> void:
	var n := 0
	for e: Dictionary in _eyes:
		if float(e.grow) <= 0.0 and float(e.open) <= 0.0: continue
		if n >= CAP - 1: break
		_put(n, e)
		n += 1
	if not _great.is_empty() and _great.has("eye"):
		_put(n, _great.eye)
		n += 1
	_mm.visible_instance_count = n
