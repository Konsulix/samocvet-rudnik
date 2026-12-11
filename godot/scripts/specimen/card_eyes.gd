class_name CardEyes
extends Control
## (11.12) The watching eyes (SpecSkullFx._watching) and their card: the card grows eyes. Decided with the user: many
## restless eyes, as the Kraken's on the board — uneasy, a little creepy; drawn by a shader, never over the words;
## with sounds; a whisper and the great eye from the start.
##  - the card opens eyes one by one: in the dark round the stone and in the slate
##    between the panel's words (shaders/card_eyes.gdshader) — the skull's own kind of eye (a man's burning, a bird's
##    black, a beast's amber);
##  - each is restless, its own way: darts, bursts of quick darts, a roll round, a squint, a blink. Now and then they
##    all freeze and stare at you together, a heartbeat — and go back to their own business;
##  - a finger on the card: they follow it, the far ones a little late. Tap one: it flinches shut — and two open near
##    it. Reach for Sell: all of them turn on the button and narrow;
##  - a whisper: now and then a word of the panel is something else for a blink («It sees you»);
##  - leave the card be (no touch, 15 s): the eyes close, the card goes dark, one great eye opens over the panel,
##    looks, stares at you, and shuts.

const MAX := 24
const WANT := 15                 # how many it grows to
const WHISPERS := ["It sees you", "Don't", "Look closer", "Stay", "Not yet", "Behind you", "Closer"]
const WHISPERS_OF := {human = ["Mine", "Who are you"], bird = ["Nevermore"], beast = ["Hungry", "Run"]}
const IDLE_GREAT := 15.0

static var test_great := 0.0     # test key (-- eyes_great=S): the great eye after S s, whatever

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var look_d: Dictionary
var _top: ColorRect
var _slate: ColorRect
var _eyes: Array = []            # of Dictionary
var _age := 0.0
var _next_born := 1.2
var _stare_at := 0.0
var _stare_until := -1.0
var _finger := Vector2(-1, -1)
var _finger_t := -10.0
var _sell: Button
var _sell_on := false
var _idle := 0.0
var _great := {}                 # the great eye's turn
var _great_cool := 0.0
var _whisper_at := 0.0
var _whisper := {}
var _spawns: Array = []          # [when, near point]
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("eyes_great="): test_great = float(ar.get_slice("=", 1))
	_stare_at = _rng.randf_range(7.0, 11.0)
	_whisper_at = _rng.randf_range(9.0, 15.0)
	_top = _piece(0, self)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	_slate = _piece(1, hold)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(hold): hold.queue_free()
		_unwhisper()
		if is_instance_valid(_sell): _sell.rotation = 0.0)

func _piece(part: int, host: Control) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_eyes.gdshader")
	m.set_shader_parameter("part", part)
	var c: Color = look_d.get("col", Color(1, 0.3, 0.1))
	m.set_shader_parameter("iris", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("glow", float(look_d.get("glow", 1.0)))
	m.set_shader_parameter("pupil", {"slit": 0, "round": 1, "bar": 2}.get(String(look_d.get("pupil", "slit")), 0))
	m.set_shader_parameter("bird", 1 if look_d.get("bird", false) else 0)
	r.material = m
	host.add_child(r)
	return r

func _kind() -> String:
	if look_d.get("bird", false): return "bird"
	return "human" if float(look_d.get("glow", 0.0)) > 2.0 else "beast"

# ---------------------------------------------------------------- where the card is

func _to_card(global: Vector2) -> Vector2:
	return card.get_global_transform().affine_inverse() * global

func _rect_of(c: Control) -> Rect2:
	return card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

## the stone on the card, as it stands now (its meshes' boxes)
func _stone_rect() -> Rect2:
	var cam := view.studio.cam
	var kk := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var r := Rect2()
	var first := true
	for m in find.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var bx := mi.global_transform * mi.get_aabb()
		if bx.size.length() > 50.0: continue
		for i in 8:
			var w := bx.get_endpoint(i)
			if cam.is_position_behind(w): continue
			var pt := _to_card(view.get_global_transform() * (cam.unproject_position(w) * kk))
			if first: r = Rect2(pt, Vector2.ZERO); first = false
			else: r = r.expand(pt)
	return r

## what an eye may not cover: the words and buttons of the panel, the name, the close cross
func _blocked() -> Array:
	var out := []
	for n in info.find_children("*", "", true, false):
		if not (n is Label or n is Button or n is TextureRect) or not (n as Control).is_visible_in_tree(): continue
		var c := n as Control
		if c.size.x > card.size.x * 0.9 and c.size.y > 60.0: continue
		out.append(_rect_of(c).grow(5.0))
	return out

## a place for a new eye: its spot, half-width, tilt, layer; or {} (none fits)
func _place(near := Vector2(-1, -1)) -> Dictionary:
	var win := _rect_of(view)
	var ig := _rect_of(info)
	var stone := _stone_rect().grow(8.0)
	var blocked := _blocked()
	for tries in 60:
		var where := _rng.randf()
		var pt: Vector2
		var r: float
		var ang := _rng.randf_range(-0.3, 0.3)
		var layer := 0
		if near.x >= 0.0:
			pt = near + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(22.0, 55.0)
			r = _rng.randf_range(7.0, 14.0)
			layer = 1 if ig.has_point(pt) else 0
		elif where < 0.78:
			# in the dark round the stone (below the name, clear of the cross)
			r = _rng.randf_range(11.0, 30.0)
			pt = Vector2(_rng.randf_range(win.position.x + 12.0 + r * 1.2, win.end.x - 12.0 - r * 1.2), _rng.randf_range(win.position.y + Reveal.TITLE_H, ig.position.y - 14.0))
		else:
			# the slate between the words
			pt = Vector2(_rng.randf_range(ig.position.x + 16.0, ig.end.x - 16.0), _rng.randf_range(ig.position.y + 14.0, ig.end.y - 12.0))
			r = _rng.randf_range(6.0, 12.0)
			layer = 1
		var box := Rect2(pt - Vector2(r, r * 0.8) * 1.15, Vector2(r * 2.0, r * 1.6) * 1.15)
		if layer == 1 and not ig.grow(-6.0).encloses(box): continue
		if layer == 0 and r > 6.0 and (box.intersects(stone) or box.end.y > ig.position.y - 4.0): continue
		var bad := false
		for b: Rect2 in blocked:
			if b.intersects(box): bad = true; break
		if bad: continue
		for e: Dictionary in _eyes:
			if (e.p as Vector2).distance_to(pt) < (r + float(e.r)) * 1.15 + 3.0: bad = true; break
		if bad: continue
		return {p = pt, r = r, ang = ang, layer = layer}
	return {}

func _born(near := Vector2(-1, -1), sound := true) -> void:
	if _eyes.size() >= MAX: return
	var pl := _place(near)
	if pl.is_empty(): return
	pl.merge({open = 0.0, open_to = 1.0, look = Vector2.ZERO, look_to = Vector2.ZERO, next = 0.5, burst = 0, roll_until = -1.0,
		roll_a = 0.0, blink_at = _age + _rng.randf_range(1.0, 4.0), squint = 0.0, squint_until = -1.0, flinch = 0.0,
		dil = 1.0, seed = _rng.randf(), shut = false, born = _age})
	_eyes.append(pl)
	if sound: Sfx.play("eye_open")

# ---------------------------------------------------------------- touch

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree(): return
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
	if press and _great.is_empty():
		for e: Dictionary in _eyes:
			if e.shut or float(e.open) < 0.4: continue
			var d := (cp - (e.p as Vector2)) / float(e.r)
			if absf(d.x) < 1.1 and absf(d.y) < 0.8:
				# it flinches shut — and two open near it
				e.shut = true
				e.open_to = 0.0
				e.flinch = 1.0
				Sfx.play("eye_shut")
				Sfx.buzz(14)
				_spawns.append([_age + _rng.randf_range(1.4, 2.2), e.p])
				_spawns.append([_age + _rng.randf_range(2.0, 3.0), e.p])
				get_viewport().set_input_as_handled()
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
	if l.text.is_valid_float() or l.text.replace(",", "").is_valid_int(): w = "Do not sell me" if _rng.randf() < 0.5 else w
	_whisper = {label = l, was = l.text, said = w, t = 0.0, col = l.get_theme_color("font_color")}
	Sfx.play("eye_whisper")
	# all of them glance at it
	var at := _rect_of(l).get_center()
	for e: Dictionary in _eyes: _aim(e, at, true)

func _unwhisper() -> void:
	if _whisper.is_empty(): return
	var l: Label = _whisper.label
	if is_instance_valid(l) and l.text == _whisper.said: l.text = _whisper.was
	if is_instance_valid(l): l.remove_theme_color_override("font_color")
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
		if l.text != _whisper.said and (l.text == _whisper.was): l.text = _whisper.said
		l.add_theme_color_override("font_color", Color(0.85, 0.2, 0.15))
	else:
		if l.text == _whisper.said: l.text = _whisper.was
		l.remove_theme_color_override("font_color")
	if tt > 1.1: _unwhisper()

# ---------------------------------------------------------------- living

## look at a point of the card from this eye
func _aim(e: Dictionary, at: Vector2, now := false) -> void:
	var d := (at - (e.p as Vector2)).rotated(-float(e.ang))
	var v := d / (d.length() + 70.0) * 1.6
	e.look_to = v.limit_length(1.0)
	if now: e.next = _age + _rng.randf_range(0.6, 1.0)

func _restless(e: Dictionary, dt: float) -> void:
	if _age >= float(e.roll_until) and _age >= float(e.next):
		var pick := _rng.randf()
		if int(e.burst) > 0:
			e.burst = int(e.burst) - 1
			e.next = _age + _rng.randf_range(0.07, 0.16)
		elif pick < 0.12:
			e.roll_until = _age + _rng.randf_range(0.7, 1.3)
			e.roll_a = _rng.randf() * TAU
			e.next = e.roll_until
		elif pick < 0.4:
			e.burst = _rng.randi_range(2, 4)
			e.next = _age + 0.1
		else:
			e.next = _age + _rng.randf_range(0.25, 1.4)
		e.look_to = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).limit_length(1.0)
	if _age < float(e.roll_until):
		e.roll_a = float(e.roll_a) + dt * 9.0
		e.look_to = Vector2.from_angle(float(e.roll_a))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(find):
		queue_free()
		return
	if not view.is_visible_in_tree(): return
	_age += dt
	_idle += dt
	_great_cool = maxf(0.0, _great_cool - dt)
	_sell_button()
	# new eyes, one by one, ever more of them
	if _great.is_empty() and _age >= _next_born and _eyes.filter(func(e: Dictionary) -> bool: return not e.shut).size() < WANT:
		_born()
		_next_born = _age + _rng.randf_range(0.5, 1.6) * (0.6 if _age < 8.0 else 1.4)
	for s: Array in _spawns.duplicate():
		if _age >= float(s[0]):
			_spawns.erase(s)
			_born(s[1])
	# all at once: freeze, stare at you
	if _great.is_empty() and _age >= _stare_at:
		_stare_until = _age + _rng.randf_range(1.6, 2.4)
		_stare_at = _stare_until + _rng.randf_range(9.0, 15.0)
		Sfx.play("eye_stare")
		Sfx.buzz(10)
	var staring := _age < _stare_until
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
	if sell and is_instance_valid(_sell):
		_sell.pivot_offset = _sell.size / 2.0
		_sell.rotation = sin(_age * 47.0) * 0.012
	elif is_instance_valid(_sell) and _sell.rotation != 0.0:
		_sell.rotation = 0.0
	var dark := 0.0
	var great_e := {}
	if not _great.is_empty():
		dark = _great_tick(dt)
		great_e = _great.get("eye", {})
	for e: Dictionary in _eyes:
		var dist := 0.0
		if staring:
			e.look_to = Vector2.ZERO
			e.dil = lerpf(float(e.dil), 1.55, 1.0 - exp(-dt * 10.0))
		elif sell:
			_aim(e, sell_at)
			e.squint = lerpf(float(e.squint), 0.75, 1.0 - exp(-dt * 8.0))
			e.dil = lerpf(float(e.dil), 0.7, 1.0 - exp(-dt * 6.0))
		elif finger:
			dist = (e.p as Vector2).distance_to(_finger)
			_aim(e, _finger)
			e.dil = lerpf(float(e.dil), 0.8, 1.0 - exp(-dt * 6.0))
		else:
			_restless(e, dt)
			e.dil = lerpf(float(e.dil), 1.0, 1.0 - exp(-dt * 3.0))
			if _age >= float(e.squint_until) + 3.0 and _rng.randf() < dt * 0.12:
				e.squint_until = _age + _rng.randf_range(0.6, 1.4)
		if not sell:
			e.squint = lerpf(float(e.squint), 0.55 if _age < float(e.squint_until) else 0.0, 1.0 - exp(-dt * 8.0))
		# a dart is fast, then it holds still; the far ones follow a finger a little late
		var spd := 28.0 if not finger else 30.0 / (1.0 + dist / 90.0)
		e.look = (e.look as Vector2).lerp(e.look_to, 1.0 - exp(-dt * spd))
		# the lids: opening slow and wet, a blink now and then (sometimes a double), shut when hit
		var to: float = e.open_to
		if not e.shut and _age >= float(e.blink_at) + 0.2:
			e.blink_at = _age + (0.25 if _rng.randf() < 0.2 else _rng.randf_range(2.0, 6.0))
			if _rng.randf() < 0.15: Sfx.play("eye_blink")
		var b := _age - float(e.blink_at)
		if not staring and b >= 0.0 and b < 0.2: to = minf(to, absf(b - 0.1) / 0.1)
		var rate := 2.2 if float(e.open) < to else 26.0
		if e.shut: rate = 30.0
		e.open = move_toward(float(e.open), to, dt * rate)
		e.flinch = maxf(0.0, float(e.flinch) - dt * 2.0)
	# the shut and gone
	_eyes = _eyes.filter(func(e: Dictionary) -> bool: return not (e.shut and float(e.open) <= 0.0 and float(e.flinch) <= 0.0))
	_send(dark, great_e)

## the great eye: the small ones close, the card goes dark, one eye opens over the panel, looks about, stares, shuts.
## Returns how dark the card is.
func _great_tick(dt: float) -> float:
	var g := _great
	g.t = float(g.t) + dt
	var tt: float = g.t
	if not g.has("closed"):
		g.closed = true
		var i := 0
		for e: Dictionary in _eyes:
			e.blink_at = _age + 1000.0
			e.shut_at = _age + i * 0.07
			i += 1
	for e: Dictionary in _eyes:
		if e.has("shut_at") and _age >= float(e.shut_at):
			e.shut = true
			e.open_to = 0.0
	if tt > 1.3 and not g.has("eye"):
		var ig := _rect_of(info)
		var r := ig.size.x * 0.4
		g.eye = {p = Vector2(ig.get_center().x, ig.position.y + minf(ig.size.y * 0.42, r * 0.75)), r = r, ang = 0.0, layer = 0, open = 0.0,
			look = Vector2.ZERO, dil = 1.0, seed = _rng.randf(), squint = 0.0, flinch = 0.0}
		Sfx.play("eye_great")
		Sfx.buzz(40)
	var dark := clampf(tt / 1.2, 0.0, 1.0) * 0.6
	if g.has("eye"):
		var ge: Dictionary = g.eye
		var u := tt - 1.3
		# opens slowly; looks about, slow and heavy; stares at you, wide; shuts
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
		if u > 7.0:
			dark *= clampf(1.0 - (u - 7.0) / 1.0, 0.0, 1.0)
		if u > 8.0:
			_great = {}
			_great_cool = 40.0
			_idle = 0.0
			_next_born = _age + 0.8
			return 0.0
	return dark

func _send(dark: float, great_e: Dictionary) -> void:
	var all: Array = _eyes.duplicate()
	if not great_e.is_empty(): all.append(great_e)
	var ep := PackedVector4Array()
	var es := PackedVector4Array()
	var ex := PackedVector4Array()
	for e: Dictionary in all:
		var p: Vector2 = e.p
		var lk: Vector2 = e.look
		ep.append(Vector4(p.x, p.y, float(e.r), float(e.ang)))
		es.append(Vector4(float(e.open), lk.x, lk.y, float(e.dil)))
		ex.append(Vector4(float(e.layer), float(e.seed), float(e.squint), float(e.flinch)))
	while ep.size() < MAX + 1:
		ep.append(Vector4.ZERO)
		es.append(Vector4.ZERO)
		ex.append(Vector4.ZERO)
	for r: ColorRect in [_top, _slate]:
		r.position = ((r.get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
		r.size = card.size
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("n", mini(all.size(), MAX + 1))
		m.set_shader_parameter("ep", ep)
		m.set_shader_parameter("es", es)
		m.set_shader_parameter("ex", ex)
		m.set_shader_parameter("dark", dark)
		m.set_shader_parameter("t", _age)
