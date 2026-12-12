class_name CardRoar
extends Control
## (12.12) The lion's roar (a beast skull's legend «roar», SpecBeastFx.Roarer) and its card:
## - at rest its mane's golden light breathes on the brass of the frame and the panel's ribbon;
## - a tap on the stone: it roars — its head of light thrown forward, and a shock wave goes out from its muzzle
##   over the card: a ring of light, the words and badges bent away as it reaches them (grass in a gust) and
##   springing back, the buttons rattled, the brass humming in rings; a heavy buzz;
## - a second tap while it roars (or just after): a swipe of its paw — three glowing gashes slashed across the card,
##   white-hot at first, cooling to orange and a dark red, then closing up;
## - left alone a while it lies down: its light sinks to a smoulder, a low growl now and then; a tap wakes it.
## Keys: `roar_tap=S` a tap every S seconds (a second one after it — a swipe — if `roar_swipe`).

const SWIPE_IN := 1.6         # how long after a roar a tap is a swipe
const REST_AFTER := 18.0      # seconds untouched before it lies down
const WAVE := 760.0           # the shock wave's pace, pt/s
const GASH_LIFE := 9.0

var card: Control
var view: SpecView
var info: Control
var lion: SpecBeastFx.Roarer
var _in: Control              # the gashes' dark cuts, in the panel: over its slate, under its words
var _mane: ColorRect          # (12.12) its mane: grown in round the stone's window, over the stone, under its name
var _pelt: ColorRect          # (12.12) the panel's slate is its pelt (card_pelt.gdshader), under the cuts and the words
var _strokes := []            # a finger over the pelt: [point in the panel, angle, strength 1 → 0]
var _last_at := Vector2.INF
var _test_stroke := false
var _bristle := 0.0
var _glow: Control            # the mane's light, the wave, the hot edges: added light over the card
var _t := 0.0
var _idle := 0.0
var _wave := -1.0             # seconds since the roar
var _wave_at := Vector2.ZERO  # where it went out from (card space)
var _bend := []               # [Control, its centre in card space, own colour, k]
var _rattle := []             # [Control, rest position]
var _gashes := []             # {a, b, age, w}: card space
var _last_roar := -99.0
var _tap_every := 0.0
var _tap_in := 0.0
var _tap_swipe := false
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "roar" or card_.has_meta("roar_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Roarer)
	if found.is_empty(): return
	card_.set_meta("roar_card", true)
	p.set_meta("roar_tap", true)
	var cr := CardRoar.new()
	cr.card = card_
	cr.view = view_
	cr.info = info_
	cr.lion = found[0]
	card_.add_child(cr)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("roar_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar == "roar_swipe": _tap_swipe = true
		if ar == "pelt_stroke": _test_stroke = true
	_tap_in = _tap_every
	_mane = ColorRect.new()
	_mane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mm := ShaderMaterial.new()
	mm.shader = preload("res://shaders/card_mane.gdshader")
	mm.set_shader_parameter("fur", preload("res://assets/specimen/lion/fur.jpg"))
	mm.set_shader_parameter("seed", rng.randf() * 20.0)
	_mane.material = mm
	view.add_child(_mane)
	view.move_child(_mane, mini(view._img.get_index() + 1, view.get_child_count() - 1))
	_pelt = ColorRect.new()
	_pelt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/card_pelt.gdshader")
	pm.set_shader_parameter("fur", preload("res://assets/specimen/lion/fur.jpg"))
	pm.set_shader_parameter("seed", rng.randf() * 20.0)
	_pelt.material = pm
	info.add_child(_pelt)
	_in = Control.new()
	_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_in)
	info.move_child(_pelt, mini(1, info.get_child_count() - 1))
	info.move_child(_in, mini(2, info.get_child_count() - 1))
	# (12.12: the panel is a container — when it lays its children out it puts these inside its margins, a strip of
	# its slate left at each side until the next frame; they go back over the whole panel right after it)
	if info is Container: (info as Container).sort_children.connect(func() -> void:
		for n: Control in [_in, _pelt]:
			if is_instance_valid(n) and is_instance_valid(info):
				n.position = Vector2.ZERO
				n.size = info.size)
	_in.draw.connect(_draw_cuts)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	lion.roared.connect(_roared)
	view.tapped.connect(_tap)
	tree_exiting.connect(_rest)

func _rest() -> void:
	if is_instance_valid(_in): _in.queue_free()
	if is_instance_valid(_mane): _mane.queue_free()
	if is_instance_valid(_pelt): _pelt.queue_free()
	_unbend()

## the words and the buttons back as they were
func _unbend() -> void:
	for b: Array in _bend:
		if is_instance_valid(b[0]):
			(b[0] as Control).rotation = 0.0
			(b[0] as Control).self_modulate = b[2]
	for r: Array in _rattle:
		if is_instance_valid(r[0]): (r[0] as Control).position = r[1]

## a tap on the stone: a roar — or, while it roars, a swipe of its paw
func _tap() -> void:
	_idle = 0.0
	if not is_instance_valid(lion): return
	if _t - _last_roar < SWIPE_IN and _t - _last_roar > 0.25:
		_swipe()
		return
	if lion.roar(): _last_roar = _t + SpecBeastFx.Roarer.T_ROAR

## a finger over the pelt strokes it, as over velvet: the fur lies the way it went (the touch is not taken — but the
## stack of cards in the inventory does not flip to the next stone on a stroke)
func _input(e: InputEvent) -> void:
	if not is_instance_valid(info) or not info.is_visible_in_tree(): return
	var at := Vector2.INF
	if e is InputEventScreenDrag: at = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0: at = (e as InputEventMouseMotion).position
	elif (e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and not (e as InputEventMouseButton).pressed):
		_last_at = Vector2.INF
		return
	if at == Vector2.INF: return
	var lp := info.get_global_transform_with_canvas().affine_inverse() * at
	if not Rect2(Vector2.ZERO, info.size).has_point(lp):
		_last_at = Vector2.INF
		return
	if _last_at == Vector2.INF:
		_last_at = lp
		return
	var dv := lp - _last_at
	if dv.length() < 6.0: return
	# (along the way it went, a dab every few points)
	var n := int(dv.length() / 8.0) + 1
	for k in n:
		_strokes.append([_last_at + dv * (float(k + 1) / n), dv.angle(), 1.0])
	_last_at = lp
	while _strokes.size() > 48: _strokes.pop_front()
	_idle = 0.0
	Engine.set_meta("card_turn_ms", Time.get_ticks_msec())

## the skull's muzzle on the card (where the wave goes out from)
func _muzzle() -> Vector2:
	var cam := view.studio.cam
	var gh: SpecBeastFx.Ghost = lion.ghost
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(lion.global_transform * gh.nose) * k)
	var c := get_global_transform().affine_inverse() * g
	return Vector2(clampf(c.x, 20.0, size.x - 20.0), clampf(c.y, 20.0, size.y - 20.0))

func _roared() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("lion_roar")
	Sfx.buzz(140)
	_wave = 0.0
	_wave_at = _muzzle()
	_last_roar = _t
	_bristle = 1.0
	# what bends in its wind: the words and the badges; what rattles: the buttons
	_unbend()
	_bend.clear()
	_rattle.clear()
	var inv := get_global_transform().affine_inverse()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		l.pivot_offset = Vector2(l.size.x * 0.5, l.size.y)
		_bend.append([l, inv * l.get_global_rect().get_center(), l.self_modulate, rng.randf_range(0.7, 1.2)])
	for n in info.find_children("*", "BaseButton", true, false):
		var bt := n as Control
		if bt.is_visible_in_tree(): _rattle.append([bt, bt.position])

## a swipe of its paw: three gashes slashed across the card
func _swipe() -> void:
	if not view.is_visible_in_tree(): return
	lion.swipe()
	Sfx.play("lion_swipe")
	Sfx.buzz(70)
	var dir := Vector2(1, 1.25).normalized() if rng.randf() < 0.5 else Vector2(-1, 1.25).normalized()
	var across := Vector2(-dir.y, dir.x)
	var mid := Vector2(size.x * rng.randf_range(0.4, 0.6), size.y * rng.randf_range(0.55, 0.7))
	var ln := size.y * 0.42
	for i in 3:
		var o := across * (float(i) - 1.0) * 26.0 + dir * rng.randf_range(-14.0, 14.0)
		_gashes.append({a = mid + o - dir * ln * 0.5, b = mid + o + dir * ln * 0.5 * rng.randf_range(0.85, 1.0), age = -0.05 * i, w = rng.randf_range(4.5, 6.5)})
	while _gashes.size() > 9: _gashes.pop_front()

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(lion) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	# (a test: a finger drawn across the pelt, left to right in an arc, at 2 s)
	if _test_stroke and _t > 2.0 and _t < 2.8:
		var k := (_t - 2.0) / 0.8
		var p := Vector2(info.size.x * (0.1 + 0.8 * k), info.size.y * (0.55 - 0.25 * sin(k * PI)))
		var p0 := Vector2(info.size.x * (0.1 + 0.8 * (k - 0.02)), info.size.y * (0.55 - 0.25 * sin((k - 0.02) * PI)))
		_strokes.append([p, (p - p0).angle(), 1.0])
		while _strokes.size() > 48: _strokes.pop_front()
	position = Vector2.ZERO
	size = card.size
	_glow.size = size
	_in.position = Vector2.ZERO
	_in.size = info.size
	_mane.position = Vector2.ZERO
	_mane.size = view.size
	_pelt.position = Vector2.ZERO
	_pelt.size = info.size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tap()
			if _tap_swipe:
				get_tree().create_timer(SpecBeastFx.Roarer.T_ROAR + 0.5).timeout.connect(func() -> void:
					if is_instance_valid(self): _tap())
	# left alone, it lies down; a growl now and then while it lies
	_idle += dt
	var lying := smoothstep(REST_AFTER, REST_AFTER + 3.0, _idle)
	lion.rest = lying
	if shown and lying > 0.9 and rng.randf() < dt / 9.0: Sfx.play("lion_growl")
	# the wave going out: the words bend away as it reaches them and spring back
	if _wave >= 0.0:
		_wave += dt
		var front := _wave * WAVE
		for b: Array in _bend:
			var l := b[0] as Control
			if not is_instance_valid(l): continue
			var c: Vector2 = b[1]
			var d := c.distance_to(_wave_at)
			var since := (front - d) / WAVE
			var k := 0.0
			if since > 0.0: k = exp(-since * 3.2) * sin(since * 11.0 + 1.2) * float(b[3])
			var away := signf(c.x - _wave_at.x)
			l.rotation = away * 0.32 * k
			var hot := clampf(absf(k) * 1.4, 0.0, 1.0)
			l.self_modulate = (b[2] as Color).lerp(Color(1.0, 0.85, 0.5), hot * 0.6)
		for r: Array in _rattle:
			var bt := r[0] as Control
			if not is_instance_valid(bt): continue
			var d2 := (get_global_transform().affine_inverse() * bt.get_global_rect().get_center()).distance_to(_wave_at)
			var since2 := (front - d2) / WAVE
			var j := exp(-maxf(since2, 0.0) * 4.0) * (1.0 if since2 > 0.0 else 0.0)
			bt.position = (r[1] as Vector2) + Vector2(sin(_t * 90.0), cos(_t * 77.0)) * 2.6 * j
		if _wave > 2.4:
			_wave = -1.0
			_unbend()
	for g: Dictionary in _gashes: g.age = float(g.age) + dt
	_gashes = _gashes.filter(func(g: Dictionary) -> bool: return float(g.age) < GASH_LIFE)
	# the mane: bristling on the roar and slowly lying back, breathing, settling as it lies down; fingers parting it
	var mm := _mane.material as ShaderMaterial
	_bristle = maxf(0.0, _bristle - dt * 0.55)
	mm.set_shader_parameter("size", view.size)
	# the pelt: its strokes slowly standing up again (a stroke lasts ~6 s), the roar's wave through it
	for st: Array in _strokes: st[2] = float(st[2]) - dt / 6.0
	_strokes = _strokes.filter(func(st: Array) -> bool: return float(st[2]) > 0.0)
	var sp := PackedVector4Array()
	for st: Array in _strokes: sp.append(Vector4((st[0] as Vector2).x, (st[0] as Vector2).y, float(st[1]), smoothstep(0.0, 0.6, float(st[2]))))
	while sp.size() < 48: sp.append(Vector4.ZERO)
	var pm := _pelt.material as ShaderMaterial
	pm.set_shader_parameter("size", info.size)
	pm.set_shader_parameter("strokes", sp)
	pm.set_shader_parameter("stroke_n", _strokes.size())
	pm.set_shader_parameter("wave_at", (info.get_global_transform().affine_inverse() * get_global_transform()) * _wave_at)
	pm.set_shader_parameter("wave_r", _wave * WAVE if _wave >= 0.0 else -1.0)
	pm.set_shader_parameter("wave_k", 1.0 - smoothstep(1.0, 2.2, _wave) if _wave >= 0.0 else 0.0)
	pm.set_shader_parameter("settle", lying)
	mm.set_shader_parameter("bristle", smoothstep(0.0, 0.35, _bristle) * (1.0 - smoothstep(0.35, 1.0, 1.0 - _bristle) * 0.0) * minf(1.0, _bristle * 2.5))
	mm.set_shader_parameter("settle", lying)
	mm.set_shader_parameter("breathe", sin(_t * TAU / 4.0))
	_glow.queue_redraw()
	_in.queue_redraw()

## how much of a gash is drawn yet (a slash: fast), and how it fades as it closes
func _gash_k(g: Dictionary) -> Vector2:
	var age := float(g.age)
	return Vector2(clampf(age / 0.14, 0.0, 1.0), 1.0 - smoothstep(GASH_LIFE - 3.0, GASH_LIFE, age))

## the gashes' dark cuts in the slate (under the words)
func _draw_cuts() -> void:
	var off := info.get_global_transform().affine_inverse() * get_global_transform().origin
	for g: Dictionary in _gashes:
		var k := _gash_k(g)
		if k.x <= 0.0: continue
		var a: Vector2 = off + (g.a as Vector2)
		var b: Vector2 = a.lerp(off + (g.b as Vector2), k.x)
		_slash(_in, a, b, float(g.w) * 1.6, Color(0.04, 0.02, 0.02, 0.85 * k.y))
		# the torn slate's pale lip along one side
		var n := (b - a).normalized().orthogonal()
		_slash(_in, a + n * float(g.w) * 0.9, b + n * float(g.w) * 0.9, float(g.w) * 0.35, Color(0.75, 0.7, 0.62, 0.35 * k.y))

## a tapered stroke: thin at both ends
func _slash(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var m := a.lerp(b, 0.45)
	ci.draw_colored_polygon(PackedVector2Array([a, m + n * w, b, m - n * w]), c)

func _draw_glow() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# the mane's light on the brass: a warm breath round the frame, dimmer as it lies down
	var lie := lion.rest if is_instance_valid(lion) else 0.0
	var br := (0.16 + 0.07 * sin(_t * 1.3)) * lerpf(1.0, 0.35, lie)
	if _wave >= 0.0: br += 0.5 * exp(-_wave * 2.0)
	var gold := Color(1.0, 0.7, 0.25)
	for i in 4:
		var inset := 3.0 + i * 3.0
		_glow.draw_rect(r.grow(-inset), Color(gold, br * (0.55 - i * 0.12)), false, 3.0)
	# the shock wave: a ring of light going out from its muzzle, and a fainter one behind it
	if _wave >= 0.0:
		for j in 2:
			var w2 := _wave - j * 0.16
			if w2 <= 0.0: continue
			var rad := w2 * WAVE
			var fade := exp(-w2 * 1.6)
			_glow.draw_arc(_wave_at, rad, 0.0, TAU, 96, Color(1.0, 0.8, 0.45, 0.55 * fade), 9.0 - j * 3.0, true)
			_glow.draw_arc(_wave_at, rad * 0.97, 0.0, TAU, 96, Color(1.0, 0.6, 0.2, 0.25 * fade), 18.0, true)
	# the gashes' hot edges: white, then orange, then a dull red as they cool
	for g: Dictionary in _gashes:
		var k := _gash_k(g)
		if k.x <= 0.0: continue
		var a: Vector2 = g.a
		var b: Vector2 = a.lerp(g.b, k.x)
		var heat := 1.0 - smoothstep(0.0, 4.0, float(g.age))
		var col := Color(1.0, 0.95, 0.8).lerp(Color(1.0, 0.45, 0.1), smoothstep(0.0, 0.5, 1.0 - heat)).lerp(Color(0.6, 0.08, 0.04), smoothstep(0.5, 1.0, 1.0 - heat))
		_slash(_glow, a, b, float(g.w) * (0.8 + heat), Color(col, (0.35 + 0.65 * heat) * k.y))
		_slash(_glow, a, b, float(g.w) * 3.0, Color(col, 0.18 * heat * k.y))
