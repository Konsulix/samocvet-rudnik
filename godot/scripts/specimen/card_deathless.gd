class_name CardDeathless
extends Control
## (12.12) Deathless (a human skull's legend: it falls to shards every seven seconds and gathers itself again —
## SpecSkullFx.Shatter) and its card. Now and then the card falls apart with it: the letters of the name one by
## one, the figures, the badges, the buttons come off and drop, knock, bounce and lie in a heap at the bottom of the
## panel; the frame, the window and the slate stay, empty. When the skull rises, the heap rises too — the last to
## fall first, the buttons last — each piece lit as it flies home by the light that runs along the skull's cracks.
## And sometimes it gathers itself not quite right: two letters of the name changed over, a figure askew, a badge
## upside down, a button off its place — and a moment later it all clicks into place.
## Not every round of the skull: the first about 20 s after the card opens, then every ~28 s; a tap on the skull and
## it falls at once (the skull with it). While the card lies in a heap its buttons are not pressed. The ✕ stays.
## Everything that falls is a picture of itself taken off the screen: the real labels and buttons stay where they
## are, hidden, and come back when the pieces are home.
## Keys: `dl_every=S` the card falls every S seconds (the first after S); `dl_tap=S` a tap every S seconds;
## `dl_glitch=swap|tilt|flip|shift|none` this wrong assembly every time.

const FIRST := 20.0           # the first fall, after the card opens (s)
const EVERY := 28.0           # and then
const G := 2600.0             # gravity, pt/s²
const RISE := 0.7             # one piece's flight home
const RISE_ALL := 1.25        # the whole heap's rising, from the first piece's start to the last's
const GLITCH_P := 0.5         # how often it gathers itself wrong
const HOLD_WRONG := 0.9       # the wrong assembly stands this long, then clicks right
const SNAP := 0.18
const LIFE := Color(0.45, 1.0, 0.75)   # bone.gdshader life_col: the light along the cracks

static var test_glitch := ""

var card: Control
var view: SpecView
var info: Control
var shatter: Node
var _box: Control              # the falling copies
var _glow: Control             # the light over the pieces as they fly home (additive)
var _pieces := []              # {node, size, home, aim, aim_r, pile, pile_r, delay, dur, land, rise_at, src, kind}
var _hidden := []              # [node, modulate.a, mouse_filter]
var _state := "whole"          # whole · falling · down · rising · wrong · snapping
var _st := 0.0                 # since the state began
var _since := 0.0              # since the last fall (or the card opened)
var _armed := false
var _next := FIRST
var _prev_t := -1.0
var _glitch := ""
var _clacks := 0.0
var _tap_every := 0.0
var _tap_in := 0.0
var _motes := []               # [pos, vel, born]
var _t := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "deathless" or card_.has_meta("deathless_card"): return
	var sh := _find(p)
	if sh == null: return
	card_.set_meta("deathless_card", true)
	# (a tap on this skull is its: the callouts open from the badges, Reveal)
	p.set_meta("deathless_tap", true)
	var c := CardDeathless.new()
	c.card = card_
	c.view = view_
	c.info = info_
	c.shatter = sh
	card_.add_child(c)

static func _find(n: Node) -> Node:
	if n is SpecSkullFx.Shatter: return n
	for c in n.get_children():
		var f := _find(c)
		if f: return f
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 6
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dl_every="):
			_next = float(ar.get_slice("=", 1))
		if ar.begins_with("dl_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("dl_glitch="): test_glitch = ar.get_slice("=", 1)
	_tap_in = _tap_every
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	view.tapped.connect(_tap)
	tree_exiting.connect(_restore)

func _every() -> float:
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dl_every="): return float(ar.get_slice("=", 1))
	return EVERY

## a tap on the skull: it falls now, and the card with it (if the skull is down already, at its next fall)
func _tap() -> void:
	if _state != "whole": return
	_armed = true
	var st := float(shatter.get("t"))
	if st > 2.95 and st < 5.2:
		shatter.set("t", 5.2)
		_prev_t = 5.2
	Sfx.buzz(14)

# ---------------------------------------------------------------- the fall

func _fall() -> void:
	_state = "falling"
	_since = 0.0
	_next = _every()
	_pieces.clear()
	var to_me := get_global_transform().affine_inverse()
	# the name, letter by letter (a copy of the label for each letter, the real one hidden)
	var nl := Reveal._name_l
	if is_instance_valid(nl) and card.is_ancestor_of(nl) and nl.is_visible_in_tree() and nl.text.strip_edges() != "":
		var font := nl.get_theme_font("font")
		var fs := nl.get_theme_font_size("font_size")
		var fh := font.get_height(fs)
		var clip := Rect2(nl.get_global_rect())
		var par := nl.get_parent() as Control
		if par and par.clip_contents: clip = clip.intersection(par.get_global_rect())
		var ox := 0.0
		if nl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: ox = (nl.size.x - font.get_string_size(nl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5
		var oy := 0.0
		if nl.vertical_alignment == VERTICAL_ALIGNMENT_CENTER: oy = (nl.size.y - fh) * 0.5
		elif nl.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM: oy = nl.size.y - fh
		for i in nl.text.length():
			var ch := nl.text[i]
			if ch == " ": continue
			var x0 := ox + font.get_string_size(nl.text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var lr := Rect2(x0, oy, w, fh)
			var g := Rect2(nl.get_global_transform() * lr.position, lr.size)
			if not clip.intersects(g): continue
			var l := nl.duplicate(Node.DUPLICATE_SCRIPTS) as Label
			l.text = ch
			l.clip_text = false
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			l.custom_minimum_size = Vector2.ZERO
			l.size = lr.size
			_add(l, to_me * g.get_center(), lr.size, "letter", null)
		_hide(nl)
	# the panel: its words, figures, badges and buttons (a button's own label goes with it)
	var items: Array = info.find_children("*", "Control", true, false).filter(func(n: Node) -> bool:
		if not (n is Label or n is BaseButton): return false
		if not (n as Control).is_visible_in_tree(): return false
		var up := n.get_parent()
		while up and up != info:
			if up is BaseButton: return false
			up = up.get_parent()
		return (n as Control).size.x > 2.0 and (n is BaseButton or (n as Label).text.strip_edges() != ""))
	for n: Control in items:
		var kind := "button" if n is BaseButton else ("chip" if n.has_meta("chip") else "word")
		var cp := n.duplicate(Node.DUPLICATE_SCRIPTS) as Control
		cp.size = n.size
		# (a kit button draws its coin from its draw signal, which a copy does not carry)
		if cp is Button: cp.draw.connect(func() -> void: Kit._coin_in(cp as Button))
		# a word falls as wide as its letters, not as its cell (a figure's cell is a third of the panel)
		var box := Rect2(Vector2.ZERO, n.size) if n is BaseButton else _text_box(n as Label)
		_add(cp, to_me * (n.get_global_transform() * box.get_center()), box.size, kind, n, -box.position)
		_hide(n)
	if _pieces.is_empty():
		_state = "whole"
		return
	_heap()
	Sfx.play("dl_fall")
	Sfx.buzz(30)
	_st = 0.0

func _add(copy: Control, home: Vector2, sz: Vector2, kind: String, src: Node, off := Vector2.ZERO) -> void:
	# the copy in a holder that turns about its middle
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size = sz
	h.pivot_offset = sz * 0.5
	h.position = home - sz * 0.5
	_quiet(copy)
	copy.position = off
	h.add_child(copy)
	_box.add_child(h)
	_pieces.append({node = h, size = sz, home = home, aim = home, aim_r = 0.0, pile = home, pile_r = 0.0,
		delay = 0.0, dur = 0.5, rise_at = 0.0, kind = kind, src = src, landed = false, pos = home, rot = 0.0, lit = 0.0, heap_i = 0})

## where a label's text stands in it (one line: its width by the font, placed by its alignment)
static func _text_box(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if font == null or l.get_line_count() > 1: return Rect2(Vector2.ZERO, l.size)
	var tw := minf(l.size.x, font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0)
	var th := minf(l.size.y, font.get_height(fs) + 2.0)
	var x := 0.0
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: x = (l.size.x - tw) * 0.5
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: x = l.size.x - tw
	var y := 0.0
	if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER: y = (l.size.y - th) * 0.5
	elif l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM: y = l.size.y - th
	return Rect2(x, y, tw, th)

static func _quiet(n: Node) -> void:
	if n is Control: (n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if n is BaseButton: (n as BaseButton).focus_mode = Control.FOCUS_NONE
	for c in n.get_children(): _quiet(c)

func _hide(n: Control) -> void:
	_hidden.append([n, n.modulate.a, n.mouse_filter])
	n.modulate.a = 0.0
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _restore() -> void:
	for h: Array in _hidden:
		var n: Control = h[0]
		if not is_instance_valid(n): continue
		n.modulate.a = float(h[1])
		n.mouse_filter = h[2]
	_hidden.clear()
	for p: Dictionary in _pieces:
		if is_instance_valid(p.node): (p.node as Node).queue_free()
	_pieces.clear()

## where each piece comes to lie: a heap at the bottom of the panel, the lowest things first (they land first),
## each on what is already there (a height map in 2-pt columns), turned as it fell
func _heap() -> void:
	var ir := get_global_transform().affine_inverse() * info.get_global_rect()
	var left := ir.position.x + 14.0
	var right := ir.end.x - 14.0
	var floor_y := ir.end.y - 10.0
	var cols := PackedFloat32Array()
	cols.resize(int((right - left) / 2.0) + 1)
	var order := range(_pieces.size())
	order.sort_custom(func(a: int, b: int) -> bool: return (_pieces[a].home as Vector2).y > (_pieces[b].home as Vector2).y)
	for oi in order.size():
		var p: Dictionary = _pieces[order[oi]]
		var sz: Vector2 = p.size
		var rr := 0.0
		match String(p.kind):
			"button": rr = rng.randf_range(-0.14, 0.14)
			"letter": rr = rng.randf_range(-PI, PI)
			_: rr = rng.randf_range(-0.55, 0.55) + (PI if rng.randf() < 0.15 else 0.0)
		var ex := (absf(sz.x * cos(rr)) + absf(sz.y * sin(rr))) * 0.5
		var ey := (absf(sz.x * sin(rr)) + absf(sz.y * cos(rr))) * 0.5
		var x := clampf(lerpf((p.home as Vector2).x, rng.randf_range(left, right), 0.65), left + ex, maxf(left + ex, right - ex))
		var c0 := clampi(int((x - ex - left) / 2.0), 0, cols.size() - 1)
		var c1 := clampi(int((x + ex - left) / 2.0), 0, cols.size() - 1)
		var top := 0.0
		for c in range(c0, c1 + 1): top = maxf(top, cols[c])
		for c in range(c0, c1 + 1): cols[c] = top + ey * 2.0 * (0.6 if String(p.kind) == "button" else (0.3 if String(p.kind) == "letter" else 0.4))
		p.pile = Vector2(x, floor_y - top - ey)
		p.pile_r = rr
		# a tremble, then it lets go: the lower things first, a little out of step
		p.delay = 0.08 + float(oi) / float(order.size()) * 0.35 + rng.randf() * 0.12
		var dist := maxf(4.0, (p.pile as Vector2).y - (p.home as Vector2).y)
		p.dur = sqrt(2.0 * dist / G) + 0.05
		p.rise_at = 0.0
		p.heap_i = oi
	_clacks = 0.0

# ---------------------------------------------------------------- the rising

func _rise() -> void:
	_state = "rising"
	_st = 0.0
	# the last to fall first: the top of the heap leaves first, the buttons last
	var n := _pieces.size()
	for p: Dictionary in _pieces:
		var k := 1.0 - float(p.heap_i) / maxf(1.0, float(n - 1))
		p.rise_at = k * (RISE_ALL - RISE) * (1.0 if n > 1 else 0.0) + rng.randf() * 0.06
		p.aim = p.home
		p.aim_r = 0.0
	_glitch = ""
	if test_glitch != "":
		_glitch = "" if test_glitch == "none" else test_glitch
	elif rng.randf() < GLITCH_P:
		_glitch = ["swap", "tilt", "flip", "shift"][rng.randi() % 4]
	_apply_glitch()
	Sfx.play("dl_mend")

func _apply_glitch() -> void:
	var by := func(kind: Array) -> Array: return _pieces.filter(func(p: Dictionary) -> bool: return String(p.kind) in kind)
	match _glitch:
		"swap":
			var ls: Array = by.call(["letter"])
			# two letters that are not the same letter, near one another
			var tries := 0
			while ls.size() >= 2 and tries < 20:
				tries += 1
				var i := rng.randi() % (ls.size() - 1)
				var a: Dictionary = ls[i]
				var b: Dictionary = ls[i + 1]
				if (a.size as Vector2).is_equal_approx(b.size) and tries < 12: continue
				var ah: Vector2 = a.home
				a.aim = Vector2((b.home as Vector2).x, ah.y)
				b.aim = Vector2(ah.x, (b.home as Vector2).y)
				return
			_glitch = "tilt"
			_apply_glitch()
		"tilt":
			var ws: Array = by.call(["word", "chip"])
			if ws.is_empty():
				_glitch = ""
				return
			var w: Dictionary = ws[rng.randi() % ws.size()]
			w.aim_r = rng.randf_range(0.18, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
			w.aim = (w.home as Vector2) + Vector2(rng.randf_range(-5.0, 5.0), 4.0)
		"flip":
			var cs: Array = by.call(["chip"])
			if cs.is_empty(): cs = by.call(["word"])
			if cs.is_empty():
				_glitch = ""
				return
			(cs[rng.randi() % cs.size()] as Dictionary).aim_r = PI
		"shift":
			var bs: Array = by.call(["button"])
			if bs.is_empty():
				_glitch = "tilt"
				_apply_glitch()
				return
			var b2: Dictionary = bs[rng.randi() % bs.size()]
			b2.aim = (b2.home as Vector2) + Vector2(rng.randf_range(9.0, 14.0) * (1.0 if rng.randf() < 0.5 else -1.0), -3.0)
			b2.aim_r = rng.randf_range(-0.07, 0.07)

func _done() -> void:
	_restore()
	_state = "whole"
	_st = 0.0

# ---------------------------------------------------------------- each frame

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(card) or not is_instance_valid(info) or not is_instance_valid(shatter):
		queue_free()
		return
	_t += dt
	_st += dt
	var shown := view.is_visible_in_tree()
	if not shown:
		if _state != "whole": _done()
		_prev_t = -1.0
		return
	if _tap_every > 0.0 and _state == "whole":
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tap()
	_since += dt
	if _since >= _next and _state == "whole": _armed = true
	# the skull's own round: it falls at 5.3 s, starts to rise at 1.2 s of the next round
	var st := float(shatter.get("t"))
	if _prev_t >= 0.0:
		var crossed_fall := _prev_t < 5.3 and st >= 5.3
		var crossed_rise := (_prev_t < 1.2 and st >= 1.2) or (_prev_t > st and st >= 1.2)
		if crossed_fall and _armed and _state == "whole":
			_armed = false
			_fall()
		elif crossed_rise and _state == "down":
			_rise()
	_prev_t = st
	match _state:
		"falling": _drive_fall()
		"down": _drive_down()
		"rising": _drive_rise()
		"wrong":
			_drive_still()
			if _st >= HOLD_WRONG:
				_state = "snapping"
				_st = 0.0
				Sfx.play("dl_snap")
				Sfx.buzz(12)
		"snapping": _drive_snap()
	_motes = _motes.filter(func(m: Array) -> bool: return _t - float(m[2]) < 0.9)
	for m: Array in _motes:
		m[0] = (m[0] as Vector2) + (m[1] as Vector2) * dt
		m[1] = (m[1] as Vector2) * (1.0 - 1.5 * dt)
	_place()
	queue_redraw()
	_glow.queue_redraw()

func _drive_fall() -> void:
	if _st < 0.0: return
	var all_down := true
	for p: Dictionary in _pieces:
		var tt := _st - float(p.delay)
		var home: Vector2 = p.home
		var pile: Vector2 = p.pile
		if tt < 0.0:
			# it trembles before it lets go
			var k := clampf(1.0 + tt / 0.25, 0.0, 1.0)
			p.pos = home + Vector2(sin(_t * 61.0 + home.x) * 1.2, cos(_t * 53.0 + home.y) * 0.8) * k
			p.rot = sin(_t * 47.0 + home.x) * 0.03 * k
			all_down = false
			continue
		var dur: float = p.dur
		if tt < dur:
			var u := tt / dur
			p.pos = Vector2(lerpf(home.x, pile.x, u), home.y + 0.5 * G * tt * tt * ((pile.y - home.y) / maxf(1.0, 0.5 * G * dur * dur)))
			p.rot = lerpf(0.0, float(p.pile_r), u * u)
			all_down = false
			continue
		if not p.landed:
			p.landed = true
			_clacks += 1.0
			# (one knock for every few that land, or it is a rattle of a hundred)
			if int(_clacks) % 3 == 1: Sfx.play("dl_clack")
			for i in 3: _motes.append([pile + Vector2(rng.randf_range(-6.0, 6.0), 2.0), Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-40.0, -10.0)), _t, true])
		# one small bounce, a wobble, and it lies
		var b := tt - dur
		var hop := maxf(0.0, sin(clampf(b / 0.2, 0.0, 1.0) * PI)) * minf(10.0, (pile.y - home.y) * 0.05)
		p.pos = pile - Vector2(0.0, hop)
		p.rot = float(p.pile_r) + sin(b * 30.0) * 0.08 * maxf(0.0, 1.0 - b / 0.3)
		if b < 0.3: all_down = false
	if all_down:
		_state = "down"
		_st = 0.0

func _drive_down() -> void:
	for p: Dictionary in _pieces:
		p.pos = p.pile
		p.rot = p.pile_r

func _drive_still() -> void:
	for p: Dictionary in _pieces:
		p.pos = p.aim
		p.rot = p.aim_r
		p.lit = maxf(0.0, float(p.lit) - get_process_delta_time() * 1.5)

func _drive_rise() -> void:
	var all_home := true
	for p: Dictionary in _pieces:
		var tt := _st - float(p.rise_at)
		var pile: Vector2 = p.pile
		var aim: Vector2 = p.aim
		if tt < 0.0:
			# a shiver in the heap before it goes
			var k := clampf(1.0 + tt / 0.3, 0.0, 1.0)
			p.pos = pile + Vector2(sin(_t * 70.0 + pile.x) * 1.0, 0.0) * k
			p.rot = p.pile_r
			p.lit = 0.3 * k
			all_home = false
			continue
		var u := clampf(tt / RISE, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 3.0)
		var arc := sin(u * PI) * -26.0
		p.pos = pile.lerp(aim, e) + Vector2(sin(u * PI) * 8.0 * signf(aim.x - pile.x), arc)
		# the shortest way round to its own turn
		var from := float(p.pile_r)
		var to := float(p.aim_r)
		var d := wrapf(to - from, -PI, PI)
		p.rot = from + d * e
		p.lit = sin(u * PI) * 1.0 + (1.0 - u) * 0.3
		if u >= 1.0:
			p.lit = maxf(0.0, 1.0 - (tt - RISE) / 0.4)
			p.rot = to
			if tt < RISE + 0.4: all_home = false
		else:
			all_home = false
			if rng.randf() < 0.25: _motes.append([p.pos + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-4.0, 4.0)), Vector2(0.0, -20.0), _t, false])
	if all_home:
		if _glitch != "":
			_state = "wrong"
			_st = 0.0
		else:
			_done()

func _drive_snap() -> void:
	var u := clampf(_st / SNAP, 0.0, 1.0)
	# back to its place with a little overshoot
	var e := 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
	for p: Dictionary in _pieces:
		var aim: Vector2 = p.aim
		var home: Vector2 = p.home
		if aim == home and is_zero_approx(float(p.aim_r)): continue
		p.pos = aim.lerp(home, e)
		p.rot = lerpf(float(p.aim_r), 0.0, e)
		p.lit = 0.8 * (1.0 - u)
	if u >= 1.0:
		_done()

func _place() -> void:
	for p: Dictionary in _pieces:
		var h := p.node as Control
		if not is_instance_valid(h): continue
		var sz: Vector2 = p.size
		h.position = (p.pos as Vector2) - sz * 0.5
		h.rotation = float(p.rot)
		var l := float(p.lit)
		# lit by the light along the skull's cracks as it flies home
		h.modulate = Color(1.0 + 0.18 * l * LIFE.r, 1.0 + 0.4 * l * LIFE.g, 1.0 + 0.28 * l * LIFE.b)

func _draw() -> void:
	# bone dust where a piece knocked down
	for m: Array in _motes:
		if not bool(m[3]): continue
		var a := 1.0 - (_t - float(m[2])) / 0.9
		draw_circle(m[0], 1.2 + 2.2 * (1.0 - a), Color(0.86, 0.82, 0.72, 0.45 * a))

func _draw_glow() -> void:
	for p: Dictionary in _pieces:
		var l := float(p.lit)
		if l <= 0.01: continue
		# a soft light round it
		var sz: Vector2 = p.size
		var r := maxf(sz.x, sz.y) * 0.5 + 6.0
		for k in 3:
			_glow.draw_circle(p.pos, r * (1.0 - 0.25 * k), Color(LIFE.r, LIFE.g, LIFE.b) * (0.05 * l))
	for m: Array in _motes:
		if bool(m[3]): continue
		var a := 1.0 - (_t - float(m[2])) / 0.9
		_glow.draw_circle(m[0], 1.4 + 1.6 * (1.0 - a), Color(LIFE.r, LIFE.g, LIFE.b) * (0.5 * a))
