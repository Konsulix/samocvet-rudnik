class_name CardFox
extends Control
## (2.12) The kitsune fire (the fox skull's legend «foxfire», SpecBeastFx.Wisps) and its card. The fox's spirit is a
## trickster, and it pays in fox money: while its head of light stands over the skull, its fires fanned out behind
## it as tails, the card's Value is bewitched — a fortune in gold, coins spilling out round the figure and turning
## there. When the fox goes, every coin turns over into a dry leaf, the figure itself bursts into leaves, and they
## drift down the panel: a kitsune's coins are leaves by morning. The stone's real price never changes: Sell says the
## true one all along.
## (2.12, «more leaves — you hardly see them — and the effect is not clear»: it was one small leaf under a blue
## figure. Gold now, as money is; the coins are there to be seen turning into the leaves.)
## A tap on the stone calls the fox at once (the callouts open from the badges, as the wolf's: Reveal); it comes
## calling — a fox far off in a forest (Freesound, CC0).
## Keys: `fox_tap=S` a tap every S seconds.

const FOOL := [9.0, 40.0]     # how many times over the fox's gold is
const COINS := 9
const LEAF_T := 3.4           # a leaf's fall, seconds
const GOLD := Color(1.0, 0.8, 0.3)
const LEAF_COLS := [Color(0.72, 0.46, 0.13), Color(0.6, 0.3, 0.1), Color(0.78, 0.6, 0.2), Color(0.5, 0.4, 0.14), Color(0.66, 0.22, 0.08)]

var card: Control
var view: SpecView
var info: Control
var price: Label
var stone: Dictionary
var wisps: SpecBeastFx.Wisps
var _on := false              # the fox is here: the figure is its gold
var _k := 0.0
var _t := 0.0
var _fake := ""
var _col := Color(0.55, 0.8, 1.0)
var _coins := []              # {to: Vector2 (from the figure's middle), born, ph, r}
var _leaves := []             # {at, born, spin, sway, size, col, fall, drift}
var _tap_every := 0.0
var _tap_in := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, price_: Label, fx: String, p: Node3D, s: Dictionary) -> void:
	if fx != "foxfire" or card_.has_meta("fox_card"): return
	var w := _find(p)
	if w == null or w.ghost == null: return
	card_.set_meta("fox_card", true)
	# (a tap on this stone calls the fox: the callouts open from the badges, Reveal)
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
	_tap_in = _tap_every
	if wisps.light: _col = wisps.light.light_color.lerp(Color.WHITE, 0.45)
	view.tapped.connect(_call)
	tree_exiting.connect(_restore)

func _call() -> void:
	if is_instance_valid(wisps): wisps.call_fox()

func _real() -> String:
	return UI.fmt(int(stone.get("value", 0)))

func _restore() -> void:
	if is_instance_valid(price):
		if _on: price.text = _real()
		price.self_modulate = Color.WHITE
		price.scale = Vector2.ONE

## the figure's middle, here
func _mid() -> Vector2:
	return get_global_transform().affine_inverse() * (price.get_global_transform() * (price.size * 0.5))

func _leaf(at: Vector2, wait: float) -> void:
	_leaves.append({at = at, born = _t + wait, spin = rng.randf_range(-2.5, 2.5), sway = rng.randf_range(0.0, TAU), size = rng.randf_range(9.0, 14.0),
		col = LEAF_COLS[rng.randi() % LEAF_COLS.size()], fall = rng.randf_range(0.8, 1.25), drift = rng.randf_range(-22.0, 22.0)})

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(wisps) or not is_instance_valid(price) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	var here := shown and wisps.gather > 0.6 and wisps.ghost.level > 0.0
	if here and not _on:
		# the fox is here: its gold, coins spilling out round the figure
		_on = true
		var v := float(stone.get("value", 0)) * rng.randf_range(FOOL[0], FOOL[1])
		_fake = UI.fmt(int(round(v / 10.0) * 10.0))
		price.text = _fake
		_coins.clear()
		for i in COINS:
			# (round the figure, not over it: a ring wider than it is high, kept inside the panel)
			var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / COINS
			_coins.append({to = Vector2(cos(a) * rng.randf_range(34.0, 50.0), sin(a) * rng.randf_range(15.0, 24.0) + 2.0), born = _t + i * 0.035,
				ph = rng.randf_range(0.0, TAU), r = rng.randf_range(4.2, 5.6)})
		Sfx.play("fox_call")
		Sfx.play("fox_fires")
		Sfx.play("price_up")
		Sfx.buzz(18)
	elif _on and (not here) and (not shown or wisps.gather < 0.5):
		# gone, and its gold with it: every coin a leaf, and the figure itself bursts into leaves
		_on = false
		price.text = _real()
		if shown:
			var c := _mid()
			for i in _coins.size():
				_leaf(c + (_coins[i].to as Vector2), i * 0.05)
			for i in 6:
				_leaf(c + Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(-6.0, 6.0)), rng.randf_range(0.0, 0.3))
			Sfx.play("price_down")
		_coins.clear()
	# (another hand set the figure meanwhile — the stone weighed, Stones.settle: the gold again while the fox is here)
	if _on and price.text != _fake: price.text = _fake
	_k = move_toward(_k, 1.0 if _on else 0.0, dt / 0.35)
	price.pivot_offset = price.size / 2.0
	price.scale = Vector2.ONE * (1.0 + 0.18 * _k + 0.03 * _k * sin(_t * 5.0))
	price.self_modulate = Color.WHITE.lerp(Color(1.25, 1.1, 0.7), 0.8 * _k)
	_leaves = _leaves.filter(func(l: Dictionary) -> bool: return _t - float(l.born) < LEAF_T)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(price): return
	var c := _mid()
	# the gold's light round the figure, the fires' cold colour at its rim
	if _k > 0.01:
		for i in 5:
			var r := 16.0 + i * 8.0
			var col := GOLD.lerp(_col, float(i) / 4.0)
			draw_circle(c, r, Color(col.r, col.g, col.b, 0.055 * _k * (1.0 + 0.3 * sin(_t * 4.0 + i))))
	# the coins: thrown out from the figure, then hanging there, turning over and over
	for co: Dictionary in _coins:
		var age := _t - float(co.born)
		if age < 0.0: continue
		var out := 1.0 - pow(1.0 - clampf(age / 0.45, 0.0, 1.0), 3.0)
		var at := c + (co.to as Vector2) * out + Vector2(0.0, sin(_t * 2.1 + float(co.ph)) * 2.0 - sin(clampf(age / 0.45, 0.0, 1.0) * PI) * 9.0)
		_coin(at, float(co.r), cos(_t * 3.4 + float(co.ph)))
	# the leaves: dry leaves turning as they fall, swaying, down the whole panel
	var floor_y := size.y - 14.0
	for l: Dictionary in _leaves:
		var age := _t - float(l.born)
		if age < 0.0:
			# (still a coin, about to turn)
			_coin(l.at, 5.0, cos(_t * 3.4 + float(l.sway)))
			continue
		var u := age / LEAF_T
		var sz := float(l.size)
		# (it turns over out of the coin: edge-on first)
		var turn := smoothstep(0.0, 0.08, u)
		var fall_len := maxf(30.0, floor_y - (l.at as Vector2).y) * float(l.fall)
		var p: Vector2 = (l.at as Vector2) + Vector2(sin(age * 2.3 + float(l.sway)) * 20.0 * turn + float(l.drift) * u, fall_len * (0.25 * u + 0.75 * u * u))
		var ang := sin(age * 2.3 + float(l.sway) + 1.2) * 0.9 + float(l.spin) * age * 0.35
		var a := 1.0 - smoothstep(0.78, 1.0, u)
		# (seen edge-on now and then as it turns)
		var flat := (0.3 + 0.7 * absf(cos(age * 2.9 + float(l.sway)))) * turn + 0.08
		var pts := PackedVector2Array()
		for i in 14:
			var th := TAU * float(i) / 14.0
			# a leaf's outline: pointed at the tip, round at the stalk
			var rr := sz * (0.62 + 0.38 * cos(th)) * (1.0 - 0.25 * pow(absf(sin(th)), 3.0))
			pts.append(p + Vector2(cos(th) * rr, sin(th) * rr * 0.55 * flat).rotated(ang))
		var lc: Color = l.col
		draw_colored_polygon(pts, Color(lc.r, lc.g, lc.b, a))
		var tip := p + Vector2(sz, 0.0).rotated(ang)
		var stalk := p + Vector2(-sz * 0.3, 0.0).rotated(ang)
		draw_line(stalk + (stalk - tip) * 0.35, tip, Color(lc.r * 0.5, lc.g * 0.5, lc.b * 0.5, a), 1.2, true)
		# (side veins, when it lies open)
		if flat > 0.5:
			for q: float in [0.2, 0.5]:
				var on := stalk.lerp(tip, q)
				for sgn: float in [-1.0, 1.0]:
					draw_line(on, on + Vector2(sz * 0.28, sgn * sz * 0.2 * flat).rotated(ang), Color(lc.r * 0.55, lc.g * 0.55, lc.b * 0.55, a * 0.8), 1.0, true)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(lc.r * 0.5, lc.g * 0.5, lc.b * 0.5, a * 0.8), 1.0, true)

## a gold coin seen at `face` (1 flat on, 0 edge-on, below 0 its back)
func _coin(at: Vector2, r: float, face: float) -> void:
	var w := maxf(0.14, absf(face))
	var pts := PackedVector2Array()
	for i in 14:
		var th := TAU * float(i) / 14.0
		pts.append(at + Vector2(cos(th) * r * w, sin(th) * r))
	var body := Color(0.98, 0.74, 0.2) if face > 0.0 else Color(0.8, 0.56, 0.14)
	draw_colored_polygon(pts, body)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.5, 0.32, 0.06), 1.0, true)
	if w > 0.4:
		# its rim's inner line and a glint
		var inn := PackedVector2Array()
		for i in 14:
			var th := TAU * float(i) / 14.0
			inn.append(at + Vector2(cos(th) * r * w * 0.68, sin(th) * r * 0.68))
		draw_polyline(inn + PackedVector2Array([inn[0]]), Color(0.62, 0.42, 0.08, 0.8), 1.0, true)
		draw_circle(at + Vector2(-r * 0.3 * w, -r * 0.32), r * 0.2, Color(1.0, 0.97, 0.75, 0.9))
