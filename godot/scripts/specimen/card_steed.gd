class_name CardSteed
extends Control
## (2.12) The horse's breath (a beast skull's legend «breath», SpecBeastFx.Steed — the steed of the tales: flame from
## its nostrils, and it comes when called) and its card.
## - the card breathes with the skull (the same four-second breath): on each breath out steam spills over the foot of
##   the stone's window onto the panel, drifts over its slate under the words and thins away; the ember in its throat
##   warms the brass of the frame as it draws breath;
## - the steed comes — at a tap on the stone, and by itself every so often: hooves from far off, nearer, the card
##   trembling in their time; its head gathers out of the steam, is thrown up, it neighs; it blows fire, and a gust
##   of hot steam and sparks sweeps the panel — the figures and badges lean away from it and swing back; then it is
##   steam again and its hooves go away (the callouts open from the badges, as the other beasts': Reveal).
## Keys: `steed_tap=S` a call every S seconds, `steed_every=S`.

const FIRST := 4.0
const EVERY := Vector2(15.0, 21.0)

var card: Control
var view: SpecView
var info: Control
var steed: SpecBeastFx.Steed
var _in: Control              # the steam, in the panel: over its slate, under its words
var _glow: Control            # the warmth on the brass, the fire's light: added
var _puffs := []              # {p, v, r, grow, age, life, hot}
var _sparks := []             # {p, v, age, life}
var _t := 0.0
var _next := FIRST
var _spawn := 0.0
var _beat := 0.0
var _trem := 0.0
var _trem_v := 0.0
var _gust := -1.0             # the gust over the panel: seconds since it blew
var _gust_dir := 1.0
var _lean := []               # [Control, x (0..1 across the panel), k]
var _warm := 0.0
var _tap_every := 0.0
var _tap_in := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "breath" or card_.has_meta("steed_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Steed)
	if found.is_empty(): return
	card_.set_meta("steed_card", true)
	p.set_meta("steed_tap", true)
	var cs := CardSteed.new()
	cs.card = card_
	cs.view = view_
	cs.info = info_
	cs.steed = found[0]
	card_.add_child(cs)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("steed_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("steed_every="): _next = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	_in = Control.new()
	_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_in.clip_contents = true
	info.add_child(_in)
	info.move_child(_in, mini(1, info.get_child_count() - 1))
	_in.draw.connect(_draw_steam)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	steed.neighed.connect(func() -> void:
		if view.is_visible_in_tree():
			Sfx.play("steed_neigh")
			Sfx.buzz(40))
	steed.blew.connect(_blow)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)

func _rest() -> void:
	if is_instance_valid(_in): _in.queue_free()
	if is_instance_valid(card):
		card.rotation = 0.0
	for l: Array in _lean:
		if is_instance_valid(l[0]): (l[0] as Control).rotation = 0.0

## a tap on the stone: the steed is called
func _call() -> void:
	if is_instance_valid(steed) and steed.come(): _next = rng.randf_range(EVERY.x, EVERY.y)

## where the skull's nose is over the panel (a point of the info panel's top edge)
func _nose_x() -> float:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(steed.global_transform * steed.nose) * k)
	return clampf((info.get_global_transform().affine_inverse() * g).x, info.size.x * 0.15, info.size.x * 0.85)

func _puff(at: Vector2, vel: Vector2, r: float, life: float, hot := 0.0) -> void:
	_puffs.append({p = at, v = vel, r = r, grow = rng.randf_range(14.0, 26.0), age = 0.0, life = life, hot = hot, seed = rng.randf()})

## it blows: fire in the stone's window, and a gust of hot steam and sparks over the panel
func _blow() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("steed_blow")
	Sfx.buzz(70)
	_gust = 0.0
	var nx := _nose_x()
	_gust_dir = 1.0 if nx < info.size.x * 0.5 else -1.0
	_warm = 1.0
	for i in 34:
		var y := rng.randf_range(4.0, info.size.y * 0.8)
		_puff(Vector2(nx + rng.randf_range(-30.0, 30.0), y - 20.0), Vector2(_gust_dir * rng.randf_range(120.0, 330.0), rng.randf_range(10.0, 60.0)), rng.randf_range(12.0, 24.0), rng.randf_range(0.9, 1.7), rng.randf_range(0.3, 1.0))
	for i in 26:
		_sparks.append({p = Vector2(nx, rng.randf_range(0.0, info.size.y * 0.5)), v = Vector2(_gust_dir * rng.randf_range(160.0, 420.0), rng.randf_range(-40.0, 120.0)), age = 0.0, life = rng.randf_range(0.5, 1.2)})
	# what leans away from it: the figures and the badges, each as the gust reaches it
	_lean.clear()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		var x := (info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()).x
		_lean.append([l, x, rng.randf_range(0.7, 1.3)])

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(steed) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	_in.position = Vector2.ZERO
	_in.size = info.size
	_glow.size = size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	if shown and steed.at < 0.0:
		_next -= dt
		if _next <= 0.0: _call()
	# the breath (the skull's own clock: out in the first third): steam over the window's foot onto the panel
	var ph := fmod(Time.get_ticks_msec() / 1000.0 / 4.0, 1.0)
	var out := smoothstep(0.05, 0.15, ph) * (1.0 - smoothstep(0.38, 0.5, ph))
	var inhale := smoothstep(0.35, 0.85, ph) * (1.0 - smoothstep(0.92, 1.0, ph))
	if shown:
		_spawn += dt * out * 14.0
		while _spawn >= 1.0:
			_spawn -= 1.0
			_puff(Vector2(_nose_x() + rng.randf_range(-26.0, 26.0), -8.0), Vector2(rng.randf_range(-16.0, 16.0), rng.randf_range(12.0, 30.0)), rng.randf_range(10.0, 18.0), rng.randf_range(2.2, 3.6))
	_warm = move_toward(_warm, 0.0, dt * 0.7)
	for q: Dictionary in _puffs:
		q.age = float(q.age) + dt
		q.v = (q.v as Vector2) * (1.0 - 1.6 * dt) + Vector2(sin(_t * 1.3 + float(q.seed) * 9.0) * 8.0, -3.0) * dt
		q.p = (q.p as Vector2) + (q.v as Vector2) * dt
		q.r = float(q.r) + float(q.grow) * dt
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) * (1.0 - 1.2 * dt) + Vector2(0, 90.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	# its hooves: a gallop's three beats and a pause, far off and near; the card trembles in their time
	if shown and steed.gallop > 0.03:
		_beat -= dt
		if _beat <= 0.0:
			var step := int(_t * 100.0) % 3
			_beat = [0.13, 0.13, 0.3][_hoof_i % 3]
			_hoof_i += 1
			Sfx.play("steed_hoof" if steed.gallop > 0.55 else "steed_hoof_far")
			_trem_v += (1.0 if _hoof_i % 2 == 0 else -1.0) * 0.16 * steed.gallop
			if steed.gallop > 0.5: Sfx.buzz(int(10 + 14 * steed.gallop))
	var steps := maxi(1, int(ceil(dt / 0.008)))
	for i in steps:
		var h := dt / steps
		_trem_v += (-_trem * 520.0 - _trem_v * 16.0) * h
		_trem += _trem_v * h
	if absf(_trem) < 0.0001 and absf(_trem_v) < 0.001:
		_trem = 0.0
		_trem_v = 0.0
	if card.scale.is_equal_approx(Vector2.ONE):
		card.pivot_offset = Vector2(card.size.x * 0.5, card.size.y)
		card.rotation = _trem
	# the gust: a front running over the panel; what it reaches leans away and swings back
	if _gust >= 0.0:
		_gust += dt
		var front := _gust * 520.0
		var nx := _nose_x()
		var all_done := _gust > 2.4
		for l: Array in _lean:
			if not is_instance_valid(l[0]): continue
			var c: Control = l[0]
			var far := (float(l[1]) - nx) * _gust_dir
			var since := (front - maxf(0.0, far)) / 520.0
			var lean := 0.0
			if since > 0.0: lean = sin(since * 9.0) * exp(-since * 3.2) * 0.22 * float(l[2])
			c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
			c.rotation = lean * _gust_dir
		if all_done:
			for l: Array in _lean:
				if is_instance_valid(l[0]): (l[0] as Control).rotation = 0.0
			_lean.clear()
			_gust = -1.0
	_breath_k = inhale
	_in.queue_redraw()
	_glow.queue_redraw()

var _hoof_i := 0
var _breath_k := 0.0

## the steam in the panel: soft puffs, pale, a hot one orange while it is young
func _draw_steam() -> void:
	var tex := FxLayer.puff()
	for q: Dictionary in _puffs:
		var f := float(q.age) / float(q.life)
		var a := smoothstep(0.0, 0.12, f) * (1.0 - f) * 0.34
		var r := float(q.r)
		var hot := float(q.hot) * (1.0 - smoothstep(0.0, 0.5, f))
		var col := Color(0.86, 0.88, 0.9).lerp(Color(1.0, 0.6, 0.25), hot)
		_in.draw_texture_rect(tex, Rect2((q.p as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r, col.g, col.b, a * (1.0 + hot)))

## the warmth: the brass of the frame and the band glowing as it draws breath, blazing as it blows; the sparks
func _draw_glow() -> void:
	var k := 0.05 + 0.1 * _breath_k + 0.5 * _warm
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(int(Reveal.CARD_PAD))
	sb.set_corner_radius_all(int(Reveal.CARD_R))
	sb.border_color = Color(1.0, 0.42, 0.1, k)
	sb.border_blend = false
	_glow.draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var top := (get_global_transform().affine_inverse() * info.get_global_rect().position).y
	_glow.draw_rect(Rect2(Reveal.CARD_PAD, top - 2.0, size.x - Reveal.CARD_PAD * 2.0, 5.0), Color(1.0, 0.42, 0.1, k))
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	for s: Dictionary in _sparks:
		var f := float(s.age) / float(s.life)
		var p := off + (s.p as Vector2)
		_glow.draw_circle(p, 3.2 * (1.0 - f) + 0.6, Color(1.0, 0.55, 0.12, 0.5 * (1.0 - f)))
		_glow.draw_circle(p, 1.1, Color(1.0, 0.9, 0.6, 0.9 * (1.0 - f)))
