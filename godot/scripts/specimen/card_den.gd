class_name CardDen
extends Control
## (12.12) The cave bear's den (a beast skull's legend «den», SpecBeastFx.Denner) and its card:
## - the panel's slate is a cave wall by torchlight: two torches at its top corners, their light flickering, and in
##   it, in red ochre, what the old hunters drew — a bear (its legs drawn twice, so it walks as the light shakes, as
##   in Chauvet), hunters with spears, rows of dots; the brass of the frame warm with the fire;
## - the bear comes out of the dark (by itself now and then, at a tap on the stone): a growl, the torches dip as in
##   a draught; then its paw rakes the card — four gouges across the slate, dust and grit, the words jolted, a
##   heavy buzz; the gouges stay, pale with fresh-scraped stone, and slowly crust over white (flowstone) and fade;
## - a finger on the wall leaves its hand: an ochre stencil sprayed round it, as in the caves; held there a while,
##   the paintings come alive — the bear walks quicker and brighter.
## Keys: `den_every=S` the first coming after S s (then every 14–20 s), `den_tap=S`.

const FIRST := 4.0
const EVERY := Vector2(14.0, 20.0)
const GOUGE_LIFE := 26.0
const OCHRE := Color(0.72, 0.24, 0.1)

var card: Control
var view: SpecView
var info: Control
var bear: SpecBeastFx.Denner
var _wall: Control            # the cave wall in the panel: over its slate, under its words
var _glow: Control            # the torches' light, sparks, dust: added light over the card
var _t := 0.0
var _next := FIRST
var _tap_every := 0.0
var _tap_in := 0.0
var _dip := 0.0               # the torches ducking in a draught (the growl)
var _figs := []               # {kind, p, s, flip, seed}: the paintings, panel space
var _hands := []              # {p, ang, s, dots: PackedVector2Array, age}
var _gouges := []             # {a, b, w, age}: panel space
var _dust := []               # {p, v, age, life, r}: card space
var _jolts := []              # [Control, age, k]
var _hold := -1.0             # how long a finger has been on the wall
var _hold_at := Vector2.ZERO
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
	_tap_in = _tap_every
	_wall = Control.new()
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wall.clip_contents = true
	info.add_child(_wall)
	info.move_child(_wall, mini(1, info.get_child_count() - 1))
	_wall.draw.connect(_draw_wall)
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

func _rest() -> void:
	if is_instance_valid(_wall): _wall.queue_free()
	for j: Array in _jolts:
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0

## the paintings on the wall: a bear or two, hunters with spears, rows of dots — spread over the panel
func _lay_paintings() -> void:
	var w := info.size.x
	var h := info.size.y
	_figs.clear()
	var bx := w * rng.randf_range(0.28, 0.5)
	_figs.append({kind = "bear", p = Vector2(bx, h * rng.randf_range(0.34, 0.5)), s = clampf(w * 0.12, 30.0, 48.0), flip = rng.randf() < 0.5, seed = rng.randf()})
	if w > 260.0 and rng.randf() < 0.6:
		_figs.append({kind = "bear", p = Vector2(w * rng.randf_range(0.7, 0.85), h * rng.randf_range(0.62, 0.78)), s = clampf(w * 0.08, 22.0, 34.0), flip = rng.randf() < 0.5, seed = rng.randf()})
	for i in rng.randi_range(2, 3):
		_figs.append({kind = "hunter", p = Vector2(w * rng.randf_range(0.06, 0.94), h * rng.randf_range(0.55, 0.9)), s = rng.randf_range(20.0, 28.0), flip = rng.randf() < 0.5, seed = rng.randf()})
	for i in 2:
		_figs.append({kind = "dots", p = Vector2(w * rng.randf_range(0.1, 0.9), h * rng.randf_range(0.15, 0.9)), s = rng.randf_range(5.0, 7.0), flip = false, seed = rng.randf()})

## a tap on the stone: it comes
func _call() -> void:
	if is_instance_valid(bear) and bear.come(): _next = rng.randf_range(EVERY.x, EVERY.y)

func _growled() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_growl")
	Sfx.buzz(40)
	_dip = 1.0

## its paw rakes the card: four gouges across the slate, dust, the words jolted
func _clawed() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_claw")
	Sfx.buzz(110)
	var w := info.size.x
	var h := info.size.y
	var dir := Vector2(rng.randf_range(-0.35, 0.35), 1.0).normalized()
	var across := Vector2(-dir.y, dir.x)
	var mid := Vector2(w * rng.randf_range(0.3, 0.7), h * 0.45)
	var ln := h * rng.randf_range(0.6, 0.8)
	for i in 4:
		var o := across * (float(i) - 1.5) * 17.0
		var ll := ln * (0.85 + 0.15 * sin(float(i) * 1.7))
		_gouges.append({a = mid + o - dir * ll * 0.5, b = mid + o + dir * ll * 0.5, w = rng.randf_range(3.6, 5.2), age = -0.04 * i})
	while _gouges.size() > 12: _gouges.pop_front()
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	for i in 26:
		var p := off + mid + across * rng.randf_range(-34.0, 34.0) + dir * rng.randf_range(-ln * 0.5, ln * 0.5)
		_dust.append({p = p, v = Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-90.0, -10.0)), age = 0.0, life = rng.randf_range(0.6, 1.4), r = rng.randf_range(1.2, 3.0)})
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		var c := info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
		if absf((c - mid).dot(across)) < 70.0:
			l.pivot_offset = l.size * 0.5
			_jolts.append([l, 0.0, rng.randf_range(-1.0, 1.0)])

## a hand, as the old painters left it: an ochre spray round a hand laid on the wall (palm and five fingers)
func _hand_at(p: Vector2) -> void:
	var ang := rng.randf_range(-0.5, 0.5)
	var s := rng.randf_range(15.0, 19.0)
	var dots := PackedVector2Array()
	var tries := 0
	while dots.size() < 260 and tries < 4000:
		tries += 1
		var q := Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.6, 1.6))
		var d := _hand_sd(q)
		# the spray: thick by the hand's edge, thinning out from it; none on the hand itself
		if d < 0.04: continue
		if rng.randf() > exp(-d * 3.2): continue
		dots.append(q)
	_hands.append({p = p, ang = ang, s = s, dots = dots, age = 0.0})
	while _hands.size() > 6: _hands.pop_front()
	Sfx.buzz(12)

## distance from a hand (unit: a palm 1 across; fingers up, -y)
static func _hand_sd(q: Vector2) -> float:
	var d := (q / Vector2(0.55, 0.62)).length() - 1.0
	d *= 0.55
	var tips := [Vector2(-0.62, -0.2), Vector2(-0.3, -1.55), Vector2(0.0, -1.7), Vector2(0.3, -1.6), Vector2(0.55, -1.3)]
	var roots := [Vector2(-0.42, 0.15), Vector2(-0.28, -0.45), Vector2(0.0, -0.5), Vector2(0.26, -0.48), Vector2(0.45, -0.38)]
	for i in 5:
		var a: Vector2 = roots[i]
		var b: Vector2 = tips[i]
		var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		d = minf(d, (q - a.lerp(b, t)).length() - 0.13)
	return d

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
	if not info.get_global_rect().has_point(pos): return
	for n in info.find_children("*", "BaseButton", true, false):
		if (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_point(pos): return
	var ip := info.get_global_transform().affine_inverse() * pos
	_hand_at(ip)
	_hold = 0.0
	_hold_at = ip

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(bear) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	_glow.size = size
	_wall.position = Vector2.ZERO
	_wall.size = info.size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	if shown and bear.at < 0.0:
		_next -= dt
		if _next <= 0.0: _call()
	if _hold >= 0.0: _hold += dt
	_dip = maxf(0.0, _dip - dt * 0.8)
	for g: Dictionary in _gouges: g.age = float(g.age) + dt
	_gouges = _gouges.filter(func(g: Dictionary) -> bool: return float(g.age) < GOUGE_LIFE)
	for hd: Dictionary in _hands: hd.age = float(hd.age) + dt
	_hands = _hands.filter(func(hd: Dictionary) -> bool: return float(hd.age) < 70.0)
	for d: Dictionary in _dust:
		d.age = float(d.age) + dt
		d.v = (d.v as Vector2) + Vector2(0, 260.0) * dt
		d.p = (d.p as Vector2) + (d.v as Vector2) * dt
	_dust = _dust.filter(func(d: Dictionary) -> bool: return float(d.age) < float(d.life))
	for j: Array in _jolts:
		j[1] = float(j[1]) + dt
		var l := j[0] as Control
		if is_instance_valid(l): l.rotation = float(j[2]) * 0.14 * exp(-float(j[1]) * 5.0) * sin(float(j[1]) * 30.0)
	_jolts = _jolts.filter(func(j: Array) -> bool:
		if float(j[1]) < 1.2: return true
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0
		return false)
	_wall.queue_redraw()
	_glow.queue_redraw()

## the torches' flicker: 0.6..1, each its own, ducking in a draught
func _flame(i: int) -> float:
	var f := 0.82 + 0.1 * sin(_t * 7.3 + i * 2.1) + 0.06 * sin(_t * 17.9 + i * 0.7) + 0.04 * sin(_t * 31.0 + i * 1.3)
	return f * (1.0 - 0.45 * _dip * (0.6 + 0.4 * sin(_t * 23.0 + i)))

func _torch_pos(i: int) -> Vector2:
	return Vector2(info.size.x * (0.07 if i == 0 else 0.93), info.size.y * 0.1)

## how lit a point of the wall is (by both torches)
func _lit(p: Vector2) -> float:
	var reach := maxf(info.size.x, info.size.y) * 0.5
	var l := 0.0
	for i in 2:
		l += _flame(i) * exp(-pow(p.distance_to(_torch_pos(i)) / reach, 2.0) * 2.2)
	return clampf(l, 0.0, 1.0)

func _draw_wall() -> void:
	var w := info.size.x
	var h := info.size.y
	# the dark of the cave over the slate, deeper away from the torches (a grid of soft cells)
	var n := 10
	var cw := w / n
	var ch := h / 6.0
	for yy in 6:
		for xx in n:
			var c := Vector2((xx + 0.5) * cw, (yy + 0.5) * ch)
			var lit := _lit(c)
			_wall.draw_rect(Rect2(xx * cw, yy * ch, cw + 0.5, ch + 0.5), Color(0.04, 0.025, 0.015, 0.55 * (1.0 - lit)))
			# the warm of the fire on the rock
			_wall.draw_rect(Rect2(xx * cw, yy * ch, cw + 0.5, ch + 0.5), Color(0.45, 0.22, 0.08, 0.16 * lit))
	# the paintings, as lit as the wall where they are; alive (walking quicker, brighter) while a finger is held
	var alive := smoothstep(0.4, 1.2, _hold) if _hold >= 0.0 else 0.0
	var step := int(_t * lerpf(1.6, 7.0, alive) + 0.5 * sin(_t * 3.0)) % 2
	for f: Dictionary in _figs:
		var p: Vector2 = f.p
		# (faded on the rock: the words over them must read)
		var a := 0.24 + 0.34 * _lit(p) + 0.22 * alive
		var col := Color(OCHRE, clampf(a, 0.0, 0.7))
		match String(f.kind):
			"bear": _draw_bear(p, float(f.s), bool(f.flip), step, col)
			"hunter": _draw_hunter(p, float(f.s), bool(f.flip), col)
			"dots": _draw_dots(p, float(f.s), float(f.seed), col)
	# the hand stencils
	for hd: Dictionary in _hands:
		var k := clampf(float(hd.age) / 0.25, 0.0, 1.0) * (1.0 - smoothstep(55.0, 70.0, float(hd.age)))
		var hp: Vector2 = hd.p
		var col := Color(OCHRE, (0.35 + 0.45 * _lit(hp)) * k)
		for q in hd.dots as PackedVector2Array:
			_wall.draw_circle(hp + (q * float(hd.s)).rotated(float(hd.ang)), 0.9, col)
	# the gouges: dark furrows, a pale scraped lip, then flowstone crusting over them
	for g: Dictionary in _gouges:
		var age := float(g.age)
		if age <= 0.0: continue
		var k := clampf(age / 0.12, 0.0, 1.0)
		var a: Vector2 = g.a
		var b: Vector2 = a.lerp(g.b, k)
		var fade := 1.0 - smoothstep(GOUGE_LIFE - 6.0, GOUGE_LIFE, age)
		var crust := smoothstep(6.0, 18.0, age)
		var gw := float(g.w)
		_taper(a, b, gw * 1.3, Color(0.03, 0.02, 0.015, 0.85 * fade * (1.0 - crust * 0.6)))
		var nn := (b - a).normalized().orthogonal()
		_taper(a + nn * gw * 0.8, b + nn * gw * 0.8, gw * 0.4, Color(0.82, 0.76, 0.66, 0.5 * fade * (1.0 - crust)))
		_taper(a, b, gw * 1.1, Color(0.9, 0.88, 0.82, 0.45 * crust * fade))

func _taper(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var m := a.lerp(b, 0.4)
	_wall.draw_colored_polygon(PackedVector2Array([a, m + n * w, b, m - n * w]), c)

## a bear as the cave painters drew it: a heavy back, a hump, a low head; its legs in two poses (it walks)
func _draw_bear(p: Vector2, s: float, flip: bool, step: int, col: Color) -> void:
	var fx := -1.0 if flip else 1.0
	var body := [Vector2(-1.0, 0.1), Vector2(-0.95, -0.25), Vector2(-0.6, -0.45), Vector2(-0.15, -0.6), Vector2(0.2, -0.55),
		Vector2(0.55, -0.42), Vector2(0.78, -0.3), Vector2(0.98, -0.18), Vector2(1.1, -0.05), Vector2(1.02, 0.08),
		Vector2(0.75, 0.12), Vector2(0.55, 0.25), Vector2(0.0, 0.3), Vector2(-0.55, 0.28), Vector2(-0.9, 0.25)]
	var pts := PackedVector2Array()
	for q: Vector2 in body: pts.append(p + Vector2(q.x * fx, q.y) * s)
	# an outline in ochre, the body only washed in (as the painters did: the line first, a little colour after)
	_wall.draw_colored_polygon(pts, Color(col, col.a * 0.35))
	var ring := pts.duplicate()
	ring.append(pts[0])
	_wall.draw_polyline(ring, col, maxf(1.6, s * 0.06), true)
	# the ear, the eye left bare
	_wall.draw_circle(p + Vector2(0.72 * fx, -0.38) * s, s * 0.07, col)
	_wall.draw_circle(p + Vector2(0.86 * fx, -0.16) * s, s * 0.035, Color(0.12, 0.08, 0.06, col.a))
	var legs := [[-0.75, -0.6], [-0.45, -0.3], [0.35, 0.55], [0.6, 0.8]] if step == 0 else [[-0.75, -0.9], [-0.45, -0.15], [0.35, 0.2], [0.6, 0.95]]
	for lg: Array in legs:
		var top := p + Vector2(float(lg[0]) * fx, 0.22) * s
		var foot := p + Vector2(float(lg[1]) * fx, 0.78) * s
		_wall.draw_line(top, foot, col, s * 0.12, true)

func _draw_hunter(p: Vector2, s: float, flip: bool, col: Color) -> void:
	var fx := -1.0 if flip else 1.0
	_wall.draw_circle(p + Vector2(0, -0.95) * s, s * 0.14, col)
	_wall.draw_line(p + Vector2(0, -0.8) * s, p + Vector2(0, -0.1) * s, col, s * 0.1, true)
	_wall.draw_line(p + Vector2(0, -0.1) * s, p + Vector2(-0.3 * fx, 0.5) * s, col, s * 0.09, true)
	_wall.draw_line(p + Vector2(0, -0.1) * s, p + Vector2(0.3 * fx, 0.5) * s, col, s * 0.09, true)
	_wall.draw_line(p + Vector2(0, -0.6) * s, p + Vector2(0.5 * fx, -0.5) * s, col, s * 0.08, true)
	# the spear, raised
	_wall.draw_line(p + Vector2(0.1 * fx, -0.2) * s, p + Vector2(1.1 * fx, -1.0) * s, col, s * 0.06, true)

func _draw_dots(p: Vector2, s: float, sd: float, col: Color) -> void:
	for i in 7:
		var q := p + Vector2(float(i) * s * 1.9, sin(float(i) * 1.3 + sd * 9.0) * s * 0.6)
		_wall.draw_circle(q, s * 0.45, col)

func _draw_glow() -> void:
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	# the torches: a flame at each top corner of the panel, its glow on the brass round it
	for i in 2:
		var tp := off + _torch_pos(i) + Vector2(0, -6)
		var f := _flame(i)
		_glow.draw_circle(tp, 26.0 * f, Color(1.0, 0.45, 0.12, 0.14 * f))
		_glow.draw_circle(tp, 12.0 * f, Color(1.0, 0.62, 0.2, 0.3 * f))
		var lean := Vector2(sin(_t * 5.0 + i) * 2.0, 0) + Vector2(_dip * 6.0 * (1.0 if i == 0 else -1.0), 0)
		var flame := PackedVector2Array([tp + Vector2(-5, 2), tp + lean + Vector2(0, -16.0 * f), tp + Vector2(5, 2)])
		_glow.draw_colored_polygon(flame, Color(1.0, 0.75, 0.35, 0.75))
		_glow.draw_circle(tp + Vector2(0, -2), 3.0, Color(1.0, 0.95, 0.75, 0.8))
	# the fire's warmth on the frame's brass
	var r := Rect2(Vector2.ZERO, size)
	var br := 0.1 * (_flame(0) + _flame(1)) * 0.5
	for i in 3:
		_glow.draw_rect(r.grow(-3.0 - i * 3.0), Color(1.0, 0.5, 0.18, br * (0.5 - i * 0.14)), false, 3.0)
	for d: Dictionary in _dust:
		var k := 1.0 - float(d.age) / float(d.life)
		_glow.draw_circle(d.p, float(d.r), Color(0.9, 0.78, 0.6, 0.6 * k))
