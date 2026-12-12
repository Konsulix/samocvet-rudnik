class_name CardDen
extends Control
## (12.12) The cave bear's den (a beast skull's legend «den», SpecBeastFx.Denner) and its card:
## - the panel's slate is a cave wall (card_den_wall.gdshader: a scan of rock, its relief lit per pixel by two torches
##   flickering at the panel's top corners, a damp sheen, the dark of the cave below); the words and badges throw
##   shadows from the torches (card_ff_shadow, as the candles' card);
## - the torches: a wrapped stick, a real flame (the candles' card_candle_flame), smoke, sparks; they duck in a draught;
## - on the wall, what the old hunters painted (the bear walks, its legs drawn twice, as in Chauvet; hunters with
##   spears; rows of dots) — drawn to a texture the shader soaks into the rock in patchy ochre (a sheet of real
##   paintings drawn by GPT is to replace them: art/cave_paintings/);
## - the bear comes out of the dark now and then and at a tap on the stone: a growl, the torches ducking; its paw
##   rakes the wall — four gouges cut into it (lit on one wall, shadowed on the other, fresh pale stone; flowstone
##   crusting them white), chips of rock flying, the card knocked; a third tap on the stone and it strikes at once;
## - a finger on the wall leaves a hand sprayed round in ochre; and the bear answers it — beside your hand, its paw;
##   a finger held on the wall: its eyes light in the dark over the stone, it growls low, the paintings stir.
## Keys: `den_every=S` the first coming after S s (then every 14–20 s), `den_tap=S`, `den_hand=x,y` a hand at 3 s
## (panel points).

const FIRST := 4.0
const EVERY := Vector2(14.0, 20.0)
const GOUGE_LIFE := 26.0
const OCHRE := Color(0.62, 0.16, 0.07)
const CHAR := Color(0.12, 0.08, 0.06)
const REACH := 0.85           # a torch's reach, of the panel's width

var card: Control
var view: SpecView
var info: Control
var bear: SpecBeastFx.Denner
var _wall: ColorRect          # the cave wall, in the panel: over its slate, under its words
var _paint_vp: SubViewport    # the paintings, drawn to a texture the wall soaks in
var _paint: Control
var _bbc: BackBufferCopy
var _shadow: ColorRect        # the words' shadows from the torches
var _sticks: Control          # the torches' sticks, their smoke, the flying chips (over the card)
var _flames: ColorRect        # the flames (added)
var _glow: Control            # sparks, the warmth on the brass (added)
var _t := 0.0
var _next := FIRST
var _tap_every := 0.0
var _tap_in := 0.0
var _taps := []               # times of the last taps on the stone
var _dip := 0.0               # the torches ducking in a draught
var _figs := []               # {kind, p, s, flip, seed, col}: panel space
var _hands := []              # {p, ang, s, age, kind, seed}: panel space
var _gouges := []             # {a, b, w, age}: panel space
var _chips := []              # {p, v, rot, w, age, life, pts}: card space
var _sparks := []             # {p, v, age, life}: card space
var _smoke := []              # {p, v, r, age, life}: card space
var _jolt := -1.0             # the card knocked by the strike
var _hold := -1.0             # how long a finger has been on the wall
var _answer := []             # [time, panel point]: the bear's paw to come beside a hand
var _test_hand := Vector2(-1, -1)
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "den" or card_.has_meta("den_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Denner)
	if found.is_empty(): return
	card_.set_meta("den_card", true)
	p.set_meta("den_tap", true)
	var cd := CardDen.new()
	cd.card = card_
	cd.view = view_
	cd.info = info_
	cd.bear = found[0]
	card_.add_child(cd)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("den_every="): _next = float(ar.get_slice("=", 1))
		if ar.begins_with("den_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("den_hand="):
			var xy := ar.get_slice("=", 1).split(",")
			_test_hand = Vector2(float(xy[0]), float(xy[1]))
	_tap_in = _tap_every
	# the paintings' texture
	_paint_vp = SubViewport.new()
	_paint_vp.transparent_bg = true
	_paint_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_paint_vp.size = Vector2i(64, 64)
	add_child(_paint_vp)
	_paint = Control.new()
	_paint.draw.connect(_draw_paintings)
	_paint_vp.add_child(_paint)
	# the wall
	_wall = ColorRect.new()
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/card_den_wall.gdshader")
	wm.set_shader_parameter("rock_d", load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
	wm.set_shader_parameter("rock_n", load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
	wm.set_shader_parameter("paint", _paint_vp.get_texture())
	_wall.material = wm
	info.add_child(_wall)
	info.move_child(_wall, mini(1, info.get_child_count() - 1))
	# (the panel is a container: when it lays out its children it puts the wall inside its margins — a strip of slate
	# was left at each side, and the words' shadows stopped at the wall's edge; it goes back over the whole panel)
	if info is Container: (info as Container).sort_children.connect(_place_wall)
	# over the card: the words' shadows, the sticks and smoke, the flames, the sparks
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = _rect_of(preload("res://shaders/card_ff_shadow.gdshader"))
	(_shadow.material as ShaderMaterial).set_shader_parameter("ff_col", Color(1.0, 0.6, 0.3))
	(_shadow.material as ShaderMaterial).set_shader_parameter("top", 2)
	(_shadow.material as ShaderMaterial).set_shader_parameter("k", 0.85)
	(_shadow.material as ShaderMaterial).set_shader_parameter("by_min", 1.0)
	(_shadow.material as ShaderMaterial).set_shader_parameter("held_on", 0.0)
	_sticks = Control.new()
	_sticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticks.draw.connect(_draw_sticks)
	add_child(_sticks)
	_flames = _rect_of(preload("res://shaders/card_candle_flame.gdshader"))
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	bear.growled.connect(_growled)
	bear.clawed.connect(_clawed)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)
	_lay_paintings.call_deferred()

func _place_wall() -> void:
	if is_instance_valid(_wall) and is_instance_valid(info):
		_wall.position = Vector2.ZERO
		_wall.size = info.size

func _rect_of(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	return r

func _rest() -> void:
	if is_instance_valid(_wall): _wall.queue_free()
	if is_instance_valid(card): card.rotation = 0.0

## the paintings on the wall: a bear or two, hunters with spears, rows of dots — spread over the panel
func _lay_paintings() -> void:
	var w := info.size.x
	var h := info.size.y
	_figs.clear()
	_figs.append({kind = "bear", p = Vector2(w * rng.randf_range(0.3, 0.5), h * rng.randf_range(0.34, 0.48)), s = clampf(w * 0.13, 32.0, 50.0), flip = rng.randf() < 0.5, seed = rng.randf(), col = OCHRE})
	if w > 260.0:
		_figs.append({kind = "bear", p = Vector2(w * rng.randf_range(0.72, 0.86), h * rng.randf_range(0.6, 0.76)), s = clampf(w * 0.08, 22.0, 34.0), flip = rng.randf() < 0.5, seed = rng.randf(), col = CHAR})
	for i in rng.randi_range(2, 3):
		_figs.append({kind = "hunter", p = Vector2(w * rng.randf_range(0.06, 0.94), h * rng.randf_range(0.6, 0.9)), s = rng.randf_range(18.0, 25.0), flip = rng.randf() < 0.5, seed = rng.randf(), col = OCHRE if rng.randf() < 0.6 else CHAR})
	for i in 2:
		_figs.append({kind = "dots", p = Vector2(w * rng.randf_range(0.1, 0.75), h * rng.randf_range(0.2, 0.9)), s = rng.randf_range(4.0, 6.0), flip = false, seed = rng.randf(), col = OCHRE})

## a tap on the stone: it comes; a third tap in a row and it strikes at once
func _call() -> void:
	if not is_instance_valid(bear): return
	_taps.append(_t)
	_taps = _taps.filter(func(x: float) -> bool: return _t - x < 4.0)
	if bear.come():
		_next = rng.randf_range(EVERY.x, EVERY.y)
	elif _taps.size() >= 3:
		bear.pounce()

func _growled() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_growl")
	Sfx.buzz(40)
	_dip = 1.0

func _panel_off() -> Vector2:
	return get_global_transform().affine_inverse() * info.get_global_rect().position

## its paw rakes the wall: four gouges cut into it, chips flying, the card knocked
func _clawed() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_claw")
	Sfx.buzz(120)
	_jolt = 0.0
	var w := info.size.x
	var h := info.size.y
	var dir := Vector2(rng.randf_range(-0.45, 0.45), 1.0).normalized()
	var across := Vector2(-dir.y, dir.x)
	var mid := Vector2(w * rng.randf_range(0.3, 0.7), h * 0.5)
	var ln := h * rng.randf_range(0.7, 0.9)
	for i in 4:
		var o := across * (float(i) - 1.5) * 15.0 + dir * absf(float(i) - 1.5) * 6.0
		var ll := ln * (0.8 + 0.2 * sin(float(i) * 1.7 + 0.4))
		_gouges.append({a = mid + o - dir * ll * 0.5, b = mid + o + dir * ll * 0.5, w = rng.randf_range(3.4, 4.6), age = -0.05 * i})
	while _gouges.size() > 12: _gouges.pop_front()
	var off := _panel_off()
	for i in 22:
		var at := off + mid + across * rng.randf_range(-30.0, 30.0) + dir * rng.randf_range(-ln * 0.45, ln * 0.45)
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 5)
		var sz := rng.randf_range(1.6, 4.2)
		for k in n:
			pts.append(Vector2.from_angle(TAU * k / n + rng.randf_range(-0.3, 0.3)) * sz * rng.randf_range(0.6, 1.2))
		_chips.append({p = at, v = Vector2(rng.randf_range(-120.0, 120.0), rng.randf_range(-220.0, -40.0)), rot = rng.randf() * TAU, w = rng.randf_range(-12.0, 12.0), age = 0.0, life = rng.randf_range(0.7, 1.3), pts = pts})
	for i in 14:
		_sparks.append({p = off + mid + across * rng.randf_range(-24.0, 24.0), v = Vector2(rng.randf_range(-160.0, 160.0), rng.randf_range(-200.0, -30.0)), age = 0.0, life = rng.randf_range(0.3, 0.7)})

## a hand on the wall: sprayed round in ochre; the bear answers with its paw beside it
func _hand_at(p: Vector2, by_bear := false) -> void:
	_hands.append({p = p, ang = rng.randf_range(-0.45, 0.45), s = rng.randf_range(14.0, 18.0) * (1.15 if by_bear else 1.0), age = 0.0, kind = 1.0 if by_bear else 0.0, seed = rng.randf()})
	while _hands.size() > 10: _hands.pop_front()
	if by_bear:
		Sfx.play("bear_growl")
		Sfx.buzz(30)
	else:
		Sfx.buzz(12)
		# (it answers — a little after, beside your hand, toward the middle of the wall)
		if bear.at < 0.0 and rng.randf() < 0.85:
			var side := 1.0 if p.x < info.size.x * 0.5 else -1.0
			var q := p + Vector2(side * rng.randf_range(34.0, 46.0), rng.randf_range(-10.0, 10.0))
			q.x = clampf(q.x, 18.0, info.size.x - 18.0)
			q.y = clampf(q.y, 18.0, info.size.y - 18.0)
			_answer.append([_t + rng.randf_range(1.0, 1.6), q])

func _on_button(pos: Vector2) -> bool:
	for n in info.find_children("*", "BaseButton", true, false):
		if (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_point(pos): return true
	return false

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var pos := Vector2.ZERO
	var press := 0
	if e is InputEventScreenTouch:
		pos = (e as InputEventScreenTouch).position
		press = 1 if (e as InputEventScreenTouch).pressed else -1
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (e as InputEventMouseButton).position
		press = 1 if (e as InputEventMouseButton).pressed else -1
	else: return
	if press < 0:
		_hold = -1.0
		return
	if not info.get_global_rect().has_point(pos) or _on_button(pos): return
	_hand_at(info.get_global_transform().affine_inverse() * pos)
	_hold = 0.0

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(bear) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	if _test_hand.x >= 0.0 and _t > 3.0:
		_hand_at(_test_hand)
		_test_hand = Vector2(-1, -1)
	if shown and bear.at < 0.0:
		_next -= dt
		if _next <= 0.0: _call()
	# a finger held on the wall: its eyes light in the dark, it growls low, the paintings stir
	if _hold >= 0.0: _hold += dt
	var watch := smoothstep(0.6, 1.4, _hold) if _hold >= 0.0 else 0.0
	bear.lurk = move_toward(bear.lurk, watch, dt * 1.5)
	if watch > 0.9 and shown and rng.randf() < dt / 3.0: Sfx.play("bear_growl")
	for a: Array in _answer.duplicate():
		if _t >= float(a[0]):
			_answer.erase(a)
			if shown: _hand_at(a[1], true)
	_dip = maxf(0.0, _dip - dt * 0.8)
	# the card knocked by the strike, and steadying
	if _jolt >= 0.0:
		_jolt += dt
		card.pivot_offset = card.size * 0.5
		card.rotation = 0.03 * exp(-_jolt * 6.0) * sin(_jolt * 38.0)
		if _jolt > 1.0:
			_jolt = -1.0
			card.rotation = 0.0
	for g: Dictionary in _gouges: g.age = float(g.age) + dt
	_gouges = _gouges.filter(func(g: Dictionary) -> bool: return float(g.age) < GOUGE_LIFE)
	for hd: Dictionary in _hands: hd.age = float(hd.age) + dt
	_hands = _hands.filter(func(hd: Dictionary) -> bool: return float(hd.age) < 70.0)
	for c: Dictionary in _chips:
		c.age = float(c.age) + dt
		c.v = (c.v as Vector2) + Vector2(0, 520.0) * dt
		c.p = (c.p as Vector2) + (c.v as Vector2) * dt
		c.rot = float(c.rot) + float(c.w) * dt
	_chips = _chips.filter(func(c: Dictionary) -> bool: return float(c.age) < float(c.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) + Vector2(0, -30.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	# smoke and sparks off the torches
	var off := _panel_off()
	for i in 2:
		var tp := off + _torch_pos(i)
		if shown and rng.randf() < dt * 3.5:
			_smoke.append({p = tp + Vector2(0, -14), v = Vector2(rng.randf_range(-6.0, 6.0) + (_dip * 30.0 * (1.0 if i == 0 else -1.0)), rng.randf_range(-26.0, -14.0)), r = rng.randf_range(4.0, 7.0), age = 0.0, life = rng.randf_range(1.8, 2.8)})
		if shown and rng.randf() < dt * 2.0:
			_sparks.append({p = tp + Vector2(0, -10), v = Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-70.0, -30.0)), age = 0.0, life = rng.randf_range(0.6, 1.2)})
	for s: Dictionary in _smoke:
		s.age = float(s.age) + dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
		s.r = float(s.r) + dt * 7.0
	_smoke = _smoke.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	_drive(shown, watch)

## the torches' flicker: ~0.6..1, each its own, ducking in a draught
func _flame(i: int) -> float:
	var f := 0.84 + 0.09 * sin(_t * 7.3 + i * 2.1) + 0.05 * sin(_t * 17.9 + i * 0.7) + 0.03 * sin(_t * 31.0 + i * 1.3)
	return f * (1.0 - 0.45 * _dip * (0.6 + 0.4 * sin(_t * 23.0 + i)))

## where a torch's flame stands: the panel's top corners, a little in
func _torch_pos(i: int) -> Vector2:
	return Vector2(18.0 if i == 0 else info.size.x - 18.0, 30.0)

func _drive(shown: bool, watch: float) -> void:
	var off := _panel_off()
	var w := info.size.x
	# the wall
	_wall.position = Vector2.ZERO
	_wall.size = info.size
	_wall.visible = shown
	var vs := Vector2i(maxi(8, int(info.size.x * 2.0)), maxi(8, int(info.size.y * 2.0)))
	if _paint_vp.size != vs: _paint_vp.size = vs
	_paint.size = info.size * 2.0
	_paint.queue_redraw()
	var wm := _wall.material as ShaderMaterial
	wm.set_shader_parameter("area", info.size)
	wm.set_shader_parameter("now", _t)
	wm.set_shader_parameter("alive", watch)
	var ta: Array[Vector4] = []
	for i in 2:
		var tp := _torch_pos(i)
		ta.append(Vector4(tp.x, tp.y - 8.0, w * REACH, _flame(i) * 1.15))
	wm.set_shader_parameter("torch", ta)
	var ga: Array[Vector4] = []
	var gb: Array[Vector4] = []
	for g: Dictionary in _gouges:
		ga.append(Vector4((g.a as Vector2).x, (g.a as Vector2).y, (g.b as Vector2).x, (g.b as Vector2).y))
		gb.append(Vector4(float(g.w), maxf(0.0, float(g.age)), clampf(float(g.age) / 0.12, 0.0, 1.0), 0.0))
	var ng := ga.size()
	while ga.size() < 12:
		ga.append(Vector4.ZERO)
		gb.append(Vector4.ZERO)
	wm.set_shader_parameter("gouge", ga)
	wm.set_shader_parameter("gouge2", gb)
	wm.set_shader_parameter("ng", ng)
	var ha: Array[Vector4] = []
	var hb: Array[Vector4] = []
	for hd: Dictionary in _hands:
		ha.append(Vector4((hd.p as Vector2).x, (hd.p as Vector2).y, float(hd.ang), float(hd.s)))
		hb.append(Vector4(float(hd.age), float(hd.kind), float(hd.seed), smoothstep(0.0, 0.45, float(hd.age))))
	var nh := ha.size()
	while ha.size() < 10:
		ha.append(Vector4.ZERO)
		hb.append(Vector4.ZERO)
	wm.set_shader_parameter("hand", ha)
	wm.set_shader_parameter("hand2", hb)
	wm.set_shader_parameter("nh", nh)
	# the words' shadows from the torches
	var la: Array[Vector4] = []
	for i in 2:
		var tp := off + _torch_pos(i) + Vector2(0, -8)
		la.append(Vector4(tp.x, tp.y, w * 0.5, _flame(i)))
	while la.size() < 16: la.append(Vector4.ZERO)
	var sm := _shadow.material as ShaderMaterial
	_shadow.position = off
	_shadow.size = info.size
	sm.set_shader_parameter("org", off)
	sm.set_shader_parameter("area", info.size)
	sm.set_shader_parameter("lights", la)
	sm.set_shader_parameter("nl", 2)
	_shadow.visible = shown
	_bbc.visible = shown
	# the flames
	var fl: Array[Vector4] = []
	var fl2: Array[Vector2] = []
	for i in 2:
		var tp := off + _torch_pos(i)
		var lean := sin(_t * 2.3 + i * 1.7) * 1.5 + _dip * 7.0 * (1.0 if i == 0 else -1.0)
		fl.append(Vector4(tp.x, tp.y, 17.0 * _flame(i), 1.0))
		fl2.append(Vector2(lean, 0.31 + i * 0.4))
	while fl.size() < 16:
		fl.append(Vector4.ZERO)
		fl2.append(Vector2.ZERO)
	var fm := _flames.material as ShaderMaterial
	_flames.position = Vector2.ZERO
	_flames.size = card.size
	fm.set_shader_parameter("card", card.size)
	fm.set_shader_parameter("fl", fl)
	fm.set_shader_parameter("fl2", fl2)
	fm.set_shader_parameter("nf", 2)
	fm.set_shader_parameter("now", _t)
	_flames.visible = shown
	_sticks.size = size
	_glow.size = size
	_sticks.queue_redraw()
	_glow.queue_redraw()

## the paintings, to the wall's texture (2 px a point): full pigment, the wall soaks it in patchily
func _draw_paintings() -> void:
	var alive := smoothstep(0.6, 1.4, _hold) if _hold >= 0.0 else 0.0
	var step := int(_t * lerpf(1.4, 6.0, alive) + 0.6 * sin(_t * 2.6)) % 2
	for f: Dictionary in _figs:
		var p: Vector2 = (f.p as Vector2) * 2.0
		var s := float(f.s) * 2.0
		var col: Color = f.col
		match String(f.kind):
			"bear": _draw_bear(p, s, bool(f.flip), step, col)
			"hunter": _draw_hunter(p, s, bool(f.flip), col)
			"dots": _draw_dots(p, s, float(f.seed), col)

## a bear as the cave painters drew it: an outline, the body only washed in; its legs in two poses (it walks)
func _draw_bear(p: Vector2, s: float, flip: bool, step: int, col: Color) -> void:
	var fx := -1.0 if flip else 1.0
	var body := [Vector2(-1.0, 0.1), Vector2(-0.95, -0.25), Vector2(-0.6, -0.45), Vector2(-0.15, -0.6), Vector2(0.2, -0.55),
		Vector2(0.55, -0.42), Vector2(0.78, -0.3), Vector2(0.98, -0.18), Vector2(1.1, -0.05), Vector2(1.02, 0.08),
		Vector2(0.75, 0.12), Vector2(0.55, 0.25), Vector2(0.0, 0.3), Vector2(-0.55, 0.28), Vector2(-0.9, 0.25)]
	var pts := PackedVector2Array()
	for q: Vector2 in body: pts.append(p + Vector2(q.x * fx, q.y) * s)
	_paint.draw_colored_polygon(pts, Color(col, 0.45))
	var ring := pts.duplicate()
	ring.append(pts[0])
	_paint.draw_polyline(ring, col, maxf(2.0, s * 0.07), true)
	_paint.draw_circle(p + Vector2(0.72 * fx, -0.38) * s, s * 0.08, col)
	var legs := [[-0.75, -0.6], [-0.45, -0.3], [0.35, 0.55], [0.6, 0.8]] if step == 0 else [[-0.75, -0.9], [-0.45, -0.15], [0.35, 0.2], [0.6, 0.95]]
	for lg: Array in legs:
		_paint.draw_line(p + Vector2(float(lg[0]) * fx, 0.22) * s, p + Vector2(float(lg[1]) * fx, 0.8) * s, col, s * 0.13, true)

func _draw_hunter(p: Vector2, s: float, flip: bool, col: Color) -> void:
	var fx := -1.0 if flip else 1.0
	_paint.draw_circle(p + Vector2(0, -0.95) * s, s * 0.15, col)
	_paint.draw_line(p + Vector2(0, -0.8) * s, p + Vector2(0, -0.1) * s, col, s * 0.12, true)
	_paint.draw_line(p + Vector2(0, -0.1) * s, p + Vector2(-0.3 * fx, 0.5) * s, col, s * 0.11, true)
	_paint.draw_line(p + Vector2(0, -0.1) * s, p + Vector2(0.3 * fx, 0.5) * s, col, s * 0.11, true)
	_paint.draw_line(p + Vector2(0, -0.6) * s, p + Vector2(0.5 * fx, -0.5) * s, col, s * 0.1, true)
	_paint.draw_line(p + Vector2(0.1 * fx, -0.2) * s, p + Vector2(1.1 * fx, -1.0) * s, col, s * 0.07, true)

func _draw_dots(p: Vector2, s: float, sd: float, col: Color) -> void:
	for i in 7:
		_paint.draw_circle(p + Vector2(float(i) * s * 1.9, sin(float(i) * 1.3 + sd * 9.0) * s * 0.6), s * 0.5, col)

## the torches' sticks (wrapped, charred at the top), their smoke, the chips of rock flying
func _draw_sticks() -> void:
	var off := _panel_off()
	for i in 2:
		var tp := off + _torch_pos(i)
		var dirx := -1.0 if i == 0 else 1.0
		var foot := tp + Vector2(dirx * 7.0, 34.0)
		_sticks.draw_line(tp + Vector2(0, 2), foot, Color(0.22, 0.13, 0.07), 4.0, true)
		_sticks.draw_line(tp + Vector2(0, 2), foot, Color(0.4, 0.26, 0.14, 0.6), 1.5, true)
		# the wrapping, charred
		for k in 3:
			var c := tp + Vector2(dirx * 0.6 * k, 3.0 + k * 3.0)
			_sticks.draw_line(c + Vector2(-3.2, 0), c + Vector2(3.2, 1.2), Color(0.14, 0.09, 0.06), 2.2, true)
	for s: Dictionary in _smoke:
		var k := float(s.age) / float(s.life)
		_sticks.draw_circle(s.p, float(s.r), Color(0.16, 0.13, 0.12, 0.22 * (1.0 - k) * smoothstep(0.0, 0.15, k)))
	for c: Dictionary in _chips:
		var k := 1.0 - float(c.age) / float(c.life)
		var pts := PackedVector2Array()
		for q: Vector2 in c.pts as PackedVector2Array: pts.append((c.p as Vector2) + q.rotated(float(c.rot)))
		_sticks.draw_colored_polygon(pts, Color(0.55, 0.47, 0.38, k))

func _draw_glow() -> void:
	var off := _panel_off()
	# the fire's warmth on the brass round the torches
	for i in 2:
		var tp := off + _torch_pos(i) + Vector2(0, -6)
		var f := _flame(i)
		_glow.draw_circle(tp, 34.0 * f, Color(1.0, 0.45, 0.12, 0.08 * f))
		_glow.draw_circle(tp, 16.0 * f, Color(1.0, 0.55, 0.18, 0.12 * f))
	for s: Dictionary in _sparks:
		var k := 1.0 - float(s.age) / float(s.life)
		_glow.draw_circle(s.p, 1.4, Color(1.0, 0.7, 0.3, k))
		_glow.draw_circle(s.p, 3.5, Color(1.0, 0.45, 0.12, 0.25 * k))
