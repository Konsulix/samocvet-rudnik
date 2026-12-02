class_name CardFox
extends Control
## (2.12) The kitsune fire (the fox skull's legend «foxfire», SpecBeastFx.Wisps) and its card. The fox's spirit is a
## trickster: every time its head of light stands over the skull, its fires fanned out behind it as tails, it plays
## one trick on the card and laughs — a different one each visit, made of the card's own things:
## - «swap»: the weight, the condition and the value fly to one another's places, cold fire trailing;
## - «flip»: a badge or two turn upside down;
## - «name»: the letters of the stone's name run about and settle in another order.
## When the fox goes, it all goes back. A tap on the stone while the fox is here startles it: it is gone at once and
## its trick undone; a tap while it is away calls it (the callouts open from the badges, as the wolf's: Reveal).
## The Sell and Keep buttons it never touches, and nothing of the stone is changed: the figures that fly are copies
## laid over the real ones.
## (Tried the same day and thrown out: fox money — the Value a fortune in gold, coins round it turning to leaves:
## «I don't like the effect by the price».)
## Keys: `fox_tap=S` a tap every S seconds; `fox_trick=swap|flip|name` only this one.

const TRICKS := ["swap", "flip", "name"]
const FLY := 0.6              # a figure's flight, seconds

static var test_trick := ""

var card: Control
var view: SpecView
var info: Control
var price: Label
var stone: Dictionary
var wisps: SpecBeastFx.Wisps
var _on := false              # the fox is here, its trick played
var _trick := ""
var _last := ""
var _t := 0.0
var _at := 0.0                # since the trick began, or since it was undone
var _col := Color(0.55, 0.8, 1.0)
var _vals: Array[Label] = []  # the three figures (weight, condition, value)
var _ghosts := []             # swap: {l: Label (the copy), from: Vector2, to: Vector2, wait}
var _flips: Array[Label] = [] # flip: the badges turned over
var _name_l: Label            # name: the stone's name
var _name0 := ""
var _name1 := ""
var _trail := []              # [pos, born]
var _tap_every := 0.0
var _tap_in := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, price_: Label, fx: String, p: Node3D, s: Dictionary) -> void:
	if fx != "foxfire" or card_.has_meta("fox_card"): return
	var w := _find(p)
	if w == null or w.ghost == null: return
	card_.set_meta("fox_card", true)
	# (a tap on this stone is the fox's: the callouts open from the badges, Reveal)
	p.set_meta("fox_tap", true)
	var cf := CardFox.new()
	cf.card = card_
	cf.view = view_
	cf.info = info_
	cf.price = price_
	cf.stone = s
	cf.wisps = w
	card_.add_child(cf)

static func _find(n: Node) -> SpecBeastFx.Wisps:
	if n is SpecBeastFx.Wisps: return n
	for c in n.get_children():
		var f := _find(c)
		if f: return f
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("fox_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("fox_trick="): test_trick = ar.get_slice("=", 1)
	_tap_in = _tap_every
	if wisps.light: _col = wisps.light.light_color.lerp(Color.WHITE, 0.45)
	# the three figures: the value's own box and its neighbours' (Reveal._stat: a name over a figure)
	var row := price.get_parent().get_parent()
	for c in row.get_children():
		if c.get_child_count() >= 2 and c.get_child(1) is Label: _vals.append(c.get_child(1))
	if is_instance_valid(Reveal._name_l) and card.is_ancestor_of(Reveal._name_l): _name_l = Reveal._name_l
	view.tapped.connect(_tap)
	tree_exiting.connect(_undo_now)

## a tap on the stone: the fox startled if it is here, called if it is not
func _tap() -> void:
	if not is_instance_valid(wisps): return
	if _on:
		wisps.shoo()
		Sfx.buzz(20)
	else:
		wisps.call_fox()

func _here(n: Control) -> Vector2:
	return get_global_transform().affine_inverse() * n.global_position

func _begin() -> void:
	var pool: Array = TRICKS.filter(func(x: String) -> bool: return x != _last)
	if _vals.size() < 2: pool.erase("swap")
	if _name_l == null: pool.erase("name")
	_trick = pool[rng.randi() % pool.size()] if pool.size() else "flip"
	if test_trick != "": _trick = test_trick
	_last = _trick
	_at = 0.0
	match _trick:
		"swap":
			# each figure to another's place: all three round, or two changed over
			var order := range(_vals.size())
			if _vals.size() >= 3 and rng.randf() < 0.6:
				order = [1, 2, 0] if rng.randf() < 0.5 else [2, 0, 1]
			else:
				var a := rng.randi() % _vals.size()
				var b := (a + 1 + rng.randi() % (_vals.size() - 1)) % _vals.size()
				order[a] = b
				order[b] = a
			for i in _vals.size():
				var src := _vals[i]
				var g := src.duplicate(0) as Label
				g.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(g)
				g.size = src.size
				g.position = _here(src)
				var dst := _vals[order[i]]
				# (to the middle of the other's place: the figures are of different widths)
				var to := _here(dst) + Vector2((dst.size.x - src.size.x) * 0.5, 0.0)
				_ghosts.append({l = g, from = g.position, to = to, wait = i * 0.12, src = src})
				src.modulate.a = 0.0
		"flip":
			var chips: Array = info.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return n.has_meta("chip") and (n as Control).is_visible_in_tree())
			chips.shuffle()
			for i in mini(chips.size(), 1 + int(rng.randf() < 0.5)): _flips.append(chips[i])
		"name":
			_name0 = _name_l.text
			_name1 = _scramble(_name0)
	Sfx.play("fox_call")
	Sfx.play("fox_fires")
	Sfx.buzz(18)

## the letters of each word in another order (the spaces stay where they are)
func _scramble(s: String) -> String:
	var words := s.split(" ")
	for w in words.size():
		var ch := []
		for i in words[w].length(): ch.append(words[w][i])
		if ch.size() < 2: continue
		for _try in 6:
			for i in range(ch.size() - 1, 0, -1):
				var j := rng.randi() % (i + 1)
				var tmp: String = ch[i]
				ch[i] = ch[j]
				ch[j] = tmp
			if "".join(ch) != words[w]: break
		words[w] = "".join(ch)
	return " ".join(words)

## everything back at a stroke (the card closing)
func _undo_now() -> void:
	for g: Dictionary in _ghosts:
		if is_instance_valid(g.src): (g.src as Label).modulate.a = 1.0
		if is_instance_valid(g.l): (g.l as Label).queue_free()
	_ghosts.clear()
	for c in _flips:
		if is_instance_valid(c):
			c.rotation = 0.0
			c.scale = Vector2.ONE
	_flips.clear()
	if is_instance_valid(_name_l) and _name0 != "": _name_l.text = _name0
	_name0 = ""

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(wisps) or not is_instance_valid(price) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	_at += dt
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tap()
	var here := shown and wisps.gather > 0.6 and wisps.ghost.level > 0.0
	if here and not _on:
		_on = true
		_begin()
	elif _on and (not here) and (not shown or wisps.gather < 0.5):
		_on = false
		_at = 0.0
		if not shown: _undo_now()
		else: Sfx.play("fox_fires")
	# the trick going on, or going back
	var k := smoothstep(0.0, 1.0, clampf(_at / FLY, 0.0, 1.0))
	match _trick:
		"swap":
			var done := true
			for g: Dictionary in _ghosts:
				var u := smoothstep(0.0, 1.0, clampf((_at - float(g.wait)) / FLY, 0.0, 1.0))
				var f := u if _on else 1.0 - u
				var l: Label = g.l
				# (over one another in an arc, not through)
				var up := sin(f * PI) * 16.0 * (1.0 if (g.to as Vector2).x > (g.from as Vector2).x else -1.0)
				l.position = (g.from as Vector2).lerp(g.to, f) + Vector2(0.0, -up)
				l.pivot_offset = l.size / 2.0
				l.rotation = sin(f * PI) * 0.25 * signf(up)
				if u > 0.02 and u < 0.98 and rng.randf() < 0.6: _trail.append([l.position + l.size / 2.0 + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-4.0, 4.0)), _t])
				if u < 1.0: done = false
			if not _on and done and _ghosts.size(): _undo_now()
		"flip":
			for c in _flips:
				if not is_instance_valid(c): continue
				var f := k if _on else 1.0 - k
				c.pivot_offset = c.size / 2.0
				# (it goes over with a swing past and back)
				c.rotation = PI * f + sin(f * PI) * 0.35 + (sin(_t * 3.0) * 0.04 if _on else 0.0)
				c.scale = Vector2.ONE * (1.0 + 0.12 * sin(f * PI))
			if not _on and _at >= FLY and _flips.size(): _undo_now()
		"name":
			if is_instance_valid(_name_l) and _name0 != "":
				if _at < FLY:
					# the letters run about
					if int(_at / 0.07) != int((_at - dt) / 0.07): _name_l.text = _scramble(_name0)
				else:
					_name_l.text = _name1 if _on else _name0
					if not _on: _name0 = ""
	_trail = _trail.filter(func(p: Array) -> bool: return _t - float(p[1]) < 0.5)
	queue_redraw()

func _draw() -> void:
	# the cold fire a flying figure leaves
	for p: Array in _trail:
		var a := 1.0 - (_t - float(p[1])) / 0.5
		draw_circle(p[0], 3.0 + 7.0 * (1.0 - a), Color(_col.r, _col.g, _col.b, 0.22 * a))
		draw_circle(p[0], 1.6, Color(1.0, 1.0, 1.0, 0.5 * a))
