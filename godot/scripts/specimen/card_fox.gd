class_name CardFox
extends Control
## (2.12) The kitsune fire (the fox skull's legend «foxfire», SpecBeastFx.Wisps) and its card. The fox's spirit is a
## trickster, and it pays in fox money: while its head of light stands over the skull, its fires fanned out behind
## it as tails, the card's Value is bewitched — a fortune, glowing in the fires' cold colour. When the fox goes the
## figure turns back to what the stone is worth, and a leaf drifts down from where the gold was (a kitsune's coins
## are leaves by morning). The stone's real price never changes: Sell says the true one all along.
## A tap on the stone calls the fox at once (the callouts open from the badges, as the wolf's: Reveal); it
## comes with a low bowl note over its fires (a real fox's yowl was tried: «a rasp»).
## Keys: `fox_tap=S` a tap every S seconds.

const FOOL := [9.0, 40.0]     # how many times over the fox's gold is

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
var _leaves := []             # [pos, born, spin, sway, size]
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
		# the fox is here: its gold
		_on = true
		var v := float(stone.get("value", 0)) * rng.randf_range(FOOL[0], FOOL[1])
		_fake = UI.fmt(int(round(v / 10.0) * 10.0))
		price.text = _fake
		Sfx.play("fox_call")
		Sfx.play("fox_fires")
		Sfx.buzz(18)
	elif _on and (not here) and (not shown or wisps.gather < 0.5):
		# gone, and its gold with it: a leaf
		_on = false
		price.text = _real()
		if shown:
			var at: Vector2 = get_global_transform().affine_inverse() * (price.get_global_transform() * (price.size * Vector2(0.5, 0.6)))
			for i in 1 + int(rng.randf() < 0.4):
				_leaves.append([at + Vector2(rng.randf_range(-10.0, 10.0), 0.0), _t + i * 0.18, rng.randf_range(-3.0, 3.0), rng.randf_range(0.0, TAU), rng.randf_range(8.0, 11.0)])
			Sfx.play("price_down")
	# (another hand set the figure meanwhile — the stone weighed, Stones.settle: the gold again while the fox is here)
	if _on and price.text != _fake: price.text = _fake
	_k = move_toward(_k, 1.0 if _on else 0.0, dt / 0.35)
	price.pivot_offset = price.size / 2.0
	price.scale = Vector2.ONE * (1.0 + 0.16 * _k + 0.03 * _k * sin(_t * 5.0))
	price.self_modulate = Color.WHITE.lerp(_col * 1.25, 0.8 * _k)
	_leaves = _leaves.filter(func(l: Array) -> bool: return _t - float(l[1]) < 2.4)
	queue_redraw()

func _draw() -> void:
	# the fox money's light round the figure
	if _k > 0.01 and is_instance_valid(price):
		var c: Vector2 = get_global_transform().affine_inverse() * (price.get_global_transform() * (price.size * 0.5))
		for i in 5:
			var r := 16.0 + i * 7.0
			draw_circle(c, r, Color(_col.r, _col.g, _col.b, 0.05 * _k * (1.0 + 0.3 * sin(_t * 4.0 + i))))
	# the leaves: a dry leaf turning as it falls, swaying, gone before the panel's foot
	for l: Array in _leaves:
		var age := _t - float(l[1])
		if age < 0.0: continue
		var u := age / 2.4
		var p: Vector2 = (l[0] as Vector2) + Vector2(sin(age * 2.6 + float(l[3])) * 16.0, 14.0 + age * 34.0 + age * age * 6.0)
		var ang := sin(age * 2.6 + float(l[3]) + 1.2) * 0.9 + float(l[2]) * age * 0.4
		var a := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.7, 1.0, u))
		var sz := float(l[4])
		# (seen edge-on now and then as it turns)
		var flat := 0.35 + 0.65 * absf(cos(age * 3.1 + float(l[3])))
		var pts := PackedVector2Array()
		for i in 12:
			var th := TAU * float(i) / 12.0
			# a leaf's outline: pointed at the tip, round at the stalk
			var rr := sz * (0.62 + 0.38 * cos(th)) * (1.0 - 0.25 * pow(absf(sin(th)), 3.0))
			pts.append(p + Vector2(cos(th) * rr, sin(th) * rr * 0.52 * flat).rotated(ang))
		draw_colored_polygon(pts, Color(0.62, 0.42, 0.14, a))
		var tip := p + Vector2(sz, 0.0).rotated(ang)
		var stalk := p + Vector2(-sz * 0.55, 0.0).rotated(ang)
		draw_line(stalk + (stalk - tip) * 0.25, tip, Color(0.32, 0.2, 0.06, a), 1.0, true)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.36, 0.22, 0.07, a * 0.8), 1.0, true)
