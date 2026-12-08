class_name CardAmber
extends Control
## (2.12; 7.12 made anew) The triceratops's amber drop (a beast skull's legend «amberdrop», SpecBeastFx.Thaw) and its
## card: time stopped in the drop — and now and then it is let go, and pulled back.
## - the amber melts off the skull, by itself every so often (SpecBeastFx.Thaw: the resin sinks onto the bone and
##   clings to it, hangs under it as a heavy bag, and is drawn out in drips — a thread, a bead at its end, that parts
##   and falls). The camera closes in on the skull as it comes bare (SpecView.lean);
## - the beads that fall out of the window's foot land on the panel and run down it: drops of the same resin
##   (card_amber_splat.gdshader — each a lens: the panel's words are bent in it), creeping down in starts, a wet
##   track behind; the first, the heavy one, lands with all its weight — the card takes it;
## - the skull shakes the resin off like a wet beast: the card rattles with it, and two or three drops are thrown
##   onto the glass before the stone — each lands with a ring of spray, and creeps down the glass;
## - a tap on a drop takes it off (the tap is the drop's);
## - then time is pulled back: everything here is a number of the thaw's own clock (Thaw.tau), so the drops creep
##   back up their tracks and fly home, and the drop is whole again;
## - a tap on the stone is a rap on the amber: it rings; the third rap running melts it
##   (the callouts open from the badges, as the other beasts': Reveal).
## (Before: the resin flooded the panel's top as a layer over its words — beside the golden beads it was a dark stain.)
## Keys: `amber_tap=S` a rap every S seconds, `amber_every=S` the first thaw after S seconds, `amber_hold=S` the
## thaw's clock stands at S (a still of that moment).

const FIRST := 5.0
const EVERY := Vector2(11.0, 17.0)
const DROPS := 16             # the most drops drawn at once (card_amber_splat.gdshader)
const LEAN := 0.85            # how much nearer the camera comes to the bare skull

var card: Control
var view: SpecView
var info: Control
var thaw: SpecBeastFx.Thaw
var _sbb: BackBufferCopy
var _splat: ColorRect
var _t := 0.0
var _next := FIRST
var _raps := 0
var _rap_t := -100.0
var _tap_every := 0.0
var _tap_in := 0.0
var _gobs := []               # thrown onto the glass by the shake: {to, r, seed, t0, fly, slide, ph, floor_y, gone (seconds since it was tapped off; -1), was, hit}
var _runs := []               # fallen onto the panel, running down it: {x, y0, r, seed, t0, len, ph, gone, was, hit}
var _landed := {}             # the drips whose bead has landed
var _called := 1e9            # the thaw's clock when it called (the drops on the card shudder with it)
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "amberdrop" or card_.has_meta("amber_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Thaw)
	if found.is_empty(): return
	card_.set_meta("amber_card", true)
	p.set_meta("amber_tap", true)
	var ca := CardAmber.new()
	ca.card = card_
	ca.view = view_
	ca.info = info_
	ca.thaw = found[0]
	card_.add_child(ca)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("amber_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("amber_every="): _next = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	# (the drops read the screen under them: the stone's window, the panel and its words, copied afresh before them)
	_sbb = BackBufferCopy.new()
	_sbb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_sbb)
	_splat = ColorRect.new()
	_splat.color = Color.WHITE
	_splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/card_amber_splat.gdshader")
	_splat.material = sm
	_splat.visible = false
	add_child(_splat)
	thaw.thawed.connect(_thawed)
	thaw.shook.connect(_shook)
	thaw.called.connect(func() -> void:
		_called = thaw.tau
		if not view.is_visible_in_tree(): return
		Sfx.play("amber_call")
		Sfx.buzz(120)
		_bump(1.012, 0.5))
	thaw.rising.connect(func() -> void:
		if view.is_visible_in_tree(): Sfx.play("amber_rewind"))
	thaw.set_again.connect(func() -> void:
		if not view.is_visible_in_tree(): return
		Sfx.play("amber_set")
		Sfx.buzz(20))
	view.tapped.connect(_rap)

func _exit_tree() -> void:
	if is_instance_valid(view): view.lean = 1.0

## it starts to melt: where the drops it will shake off are going to land is settled now (they are numbers of its clock)
func _thawed() -> void:
	if view.is_visible_in_tree(): Sfx.play("amber_thaw")
	_gobs.clear()
	_runs.clear()
	_landed.clear()
	_called = 1e9
	var from := _stone_pt()
	var ioff := get_global_transform().affine_inverse() * info.get_global_rect().position
	var vr := Rect2(get_global_transform().affine_inverse() * view.get_global_rect().position, view.size)
	var n := 2 + rng.randi() % 2
	for i in n:
		# on the glass before the stone: up and out to the sides of it, clear of the skull itself
		var to := Vector2.ZERO
		for attempt in 12:
			var a := rng.randf_range(-PI * 0.92, -PI * 0.08)
			to = from + Vector2(cos(a) * 1.15, sin(a)) * rng.randf_range(118.0, 172.0)
			to = to.clamp(vr.position + Vector2(34.0, 70.0), Vector2(vr.end.x - 34.0, ioff.y - 60.0))
			if not _gobs.any(func(g: Dictionary) -> bool: return (g.to as Vector2).distance_to(to) < 84.0): break
		_gobs.append({to = to, r = rng.randf_range(14.0, 21.0), seed = rng.randf() * 30.0,
			t0 = SpecBeastFx.Thaw.T_SHAKE + 0.14 + i * 0.13 + (0.2 if i >= 2 else 0.0), fly = rng.randf_range(0.16, 0.22),
			slide = rng.randf_range(4.0, 9.0), ph = rng.randf() * TAU, floor_y = ioff.y - 34.0, gone = -1.0, was = to, hit = false})
	# (8.12, «больше капель на панели»: three beads were all there was) as many again thrown down onto the panel, smaller,
	# landing among its words and creeping down it to its foot
	var m2 := 4 + rng.randi() % 3
	for i in m2:
		var to := Vector2.ZERO
		for attempt in 12:
			# (each to its own stretch of the panel's width: thrown at random they bunched in its middle)
			var fx := (float(i) + 0.5 + rng.randf_range(-0.3, 0.3)) / float(m2)
			to = Vector2(ioff.x + 24.0 + fx * (info.size.x - 48.0), rng.randf_range(ioff.y + 14.0, ioff.y + info.size.y * 0.55))
			if not _gobs.any(func(g: Dictionary) -> bool: return (g.to as Vector2).distance_to(to) < 46.0): break
		_gobs.append({to = to, r = rng.randf_range(7.0, 11.5), seed = rng.randf() * 30.0,
			t0 = SpecBeastFx.Thaw.T_SHAKE + 0.1 + i * 0.07 + rng.randf() * 0.12, fly = rng.randf_range(0.2, 0.28),
			slide = rng.randf_range(7.0, 13.0), ph = rng.randf() * TAU, floor_y = ioff.y + info.size.y - 22.0, gone = -1.0, was = to, hit = false})

## a bead has fallen out of the window's foot (`at`: where, on the card): it lands on the panel's top and runs down
## it. The first is the heavy one — the card takes its weight
func _land(k: int, at: Vector2) -> void:
	var ioff := get_global_transform().affine_inverse() * info.get_global_rect().position
	var big := k == 0
	var x := clampf(at.x, ioff.x + 22.0, ioff.x + info.size.x - 22.0)
	_runs.append({x = x, y0 = ioff.y + 3.0, r = 12.5 if big else rng.randf_range(7.0, 9.0), seed = rng.randf() * 30.0, t0 = thaw.tau,
		len = rng.randf_range(74.0, 104.0) if big else rng.randf_range(26.0, 58.0), ph = rng.randf() * TAU, gone = -1.0, was = Vector2(x, ioff.y), hit = false})
	for s in (2 if big else 1):
		var sx := x + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(13.0, 28.0)
		sx = clampf(sx, ioff.x + 16.0, ioff.x + info.size.x - 16.0)
		_runs.append({x = sx, y0 = ioff.y + 6.0 + rng.randf() * 8.0, r = rng.randf_range(4.0, 6.0), seed = rng.randf() * 30.0, t0 = thaw.tau + 0.05,
			len = rng.randf_range(16.0, 40.0), ph = rng.randf() * TAU, gone = -1.0, was = Vector2(sx, ioff.y), hit = false})
	if not view.is_visible_in_tree(): return
	if big:
		Sfx.play("amber_plop")
		Sfx.buzz(45)
		_bump(0.988, 0.32)
	else:
		Sfx.play("amber_drip")
		Sfx.buzz(12)

## the skull shakes itself: the card rattles with it
func _shook(k: int) -> void:
	if not view.is_visible_in_tree(): return
	if k == 0:
		Sfx.play("amber_shake")
		Sfx.buzz(90)
		if card.scale.is_equal_approx(Vector2.ONE) and is_zero_approx(card.rotation):
			card.pivot_offset = card.size * 0.5
			var tw := card.create_tween()
			tw.tween_method(func(q: float) -> void: card.rotation = 0.011 * (1.0 - q) * (1.0 - q) * sin(q * 36.0), 0.0, 1.0, 0.85)
			tw.tween_callback(func() -> void: card.rotation = 0.0)

## a small swell of the whole card and back (only while nothing else has it)
func _bump(k: float, secs: float) -> void:
	if not card.scale.is_equal_approx(Vector2.ONE): return
	card.pivot_offset = card.size * 0.5
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2(2.0 - k, k), secs * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, secs * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## a point of the stone's own space, on the card
func _on_card(p: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(thaw.global_transform * p) * k))

## where the skull is on the card
func _stone_pt() -> Vector2:
	return _on_card(thaw.c)

## a tap on the stone: a rap on the amber; the third running melts it
func _rap() -> void:
	if not is_instance_valid(thaw) or thaw.dir != 0: return
	Sfx.play("amber_knock")
	Sfx.buzz(18)
	thaw.knock()
	_raps = _raps + 1 if _t - _rap_t < 4.0 else 1
	_rap_t = _t
	if _raps >= 3:
		_raps = 0
		if thaw.wake(): _next = rng.randf_range(EVERY.x, EVERY.y)

## a tap on a drop takes it off (and is the drop's alone: what lies under it is stuck till then)
func _drop_tap(pos: Vector2) -> bool:
	var lp := get_global_transform().affine_inverse() * pos
	for g: Dictionary in _gobs + _runs:
		if float(g.gone) < 0.0 and bool(g.hit) and (g.was as Vector2).distance_to(lp) < float(g.r) * 1.3 + 6.0:
			g.gone = 0.0
			Sfx.play("cham_tongue")
			Sfx.buzz(14)
			return true
	return false

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(thaw) or (_gobs.is_empty() and _runs.is_empty()): return
	if (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and e.is_pressed()) or (e is InputEventScreenTouch and e.is_pressed()):
		if _drop_tap((e as InputEventMouseButton).position if e is InputEventMouseButton else (e as InputEventScreenTouch).position):
			get_viewport().set_input_as_handled()

## the drops, by the thaw's clock. Thrown at the shake, one flies out from the skull (growing: towards the eye),
## strikes the glass and creeps down it in starts; one fallen onto the panel strikes its top and runs down it, slower
## and slower. The clock run back, they do it all backwards. One tapped flies home at once
func _drops_run(dt: float) -> void:
	var tau := thaw.tau
	var home := _stone_pt()
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	for g: Dictionary in _gobs + _runs:
		var x := tau - float(g.t0)
		var r := float(g.r)
		var on_glass := g.has("to")
		var p: Vector2 = g.to if on_glass else Vector2(float(g.x), float(g.y0))
		var tail := p
		var track := 0.0
		var splash := 0.0
		g.hit = false
		if float(g.gone) >= 0.0:
			# tapped off: a quick way home
			g.gone = float(g.gone) + dt
			var q := clampf(float(g.gone) / 0.26, 0.0, 1.0)
			p = (g.was as Vector2).lerp(home, q * q)
			tail = (g.was as Vector2).lerp(home, maxf(0.0, q * q - 0.25 * q))
			r *= (1.0 - 0.6 * q) * (1.0 if q < 1.0 else 0.0)
		elif x <= 0.0 or thaw.dir == 0:
			r = 0.0
		elif on_glass and x < float(g.fly):
			var q := x / float(g.fly)
			var e := 1.0 - (1.0 - q) * (1.0 - q)
			# (no comet: drawn out behind it, it read as one) a round drop, far off and small, growing faster and
			# faster as it comes at the eye
			p = home.lerp(g.to, e) + Vector2(0.0, -26.0 * sin(q * PI))
			tail = p
			r *= 0.18 + 0.82 * q * q * q
		else:
			var ph := float(g.ph)
			var slid := 0.0
			if on_glass:
				var tl := x - float(g.fly)
				# (creeping in starts and stops, never back up)
				slid = minf(float(g.slide) * (tl + 0.6 * (sin(1.7 * tl + ph) - sin(ph)) / 1.7), maxf(0.0, float(g.floor_y) - (g.to as Vector2).y))
				r *= 1.0 + 0.3 * exp(-tl * 9.0) * cos(tl * 24.0)
				track = -minf(slid, 90.0)
				splash = minf(tl * 6.0, 1.0)
			else:
				# (it strikes: wide for a moment, then gathers itself and runs — fast, then slower and slower)
				var u := x + 0.3 * (sin(2.3 * x + ph) - sin(ph)) / 2.3
				slid = float(g.len) * (1.0 - exp(-0.75 * u))
				r *= 1.0 + 0.4 * exp(-x * 7.0) * cos(x * 20.0)
				track = -slid
			p += Vector2(sin(slid * 0.1 + ph) * 1.8, slid)
			tail = p
			g.was = p
			g.hit = true
		# (its call: every drop on the card shudders)
		var sx := tau - _called
		if sx > 0.0 and bool(g.hit): r *= 1.0 + 0.16 * exp(-sx * 4.0) * sin(sx * 34.0 + float(g.ph))
		a.append(Vector4(p.x, p.y, r, float(g.seed)))
		b.append(Vector4(tail.x, tail.y, track, splash))
	_gobs = _gobs.filter(func(g: Dictionary) -> bool: return float(g.gone) < 0.3)
	_runs = _runs.filter(func(g: Dictionary) -> bool: return float(g.gone) < 0.3)
	if thaw.dir == 0:
		_gobs.clear()
		_runs.clear()
	var any := false
	for q: Vector4 in a:
		if q.z > 0.0: any = true
	_splat.visible = any
	if not any: return
	while a.size() < DROPS:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	_splat.position = Vector2.ZERO
	_splat.size = size
	var m := _splat.material as ShaderMaterial
	m.set_shader_parameter("area", size)
	m.set_shader_parameter("n", mini(DROPS, _gobs.size() + _runs.size()))
	m.set_shader_parameter("blob_a", a.slice(0, DROPS))
	m.set_shader_parameter("blob_b", b.slice(0, DROPS))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(thaw) or not is_instance_valid(card):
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
			_rap()
	if shown and thaw.dir == 0 and card.scale.is_equal_approx(Vector2.ONE):
		_next -= dt
		if _next <= 0.0 and thaw.wake(): _next = rng.randf_range(EVERY.x, EVERY.y)
	# the camera closes in on the skull as the drop runs off it (and draws back as time is pulled back)
	view.lean = 1.0 + LEAN * smoothstep(0.6, 2.4, thaw.tau) if thaw.dir != 0 else 1.0
	# the beads that fall: out of the window's foot (behind the panel's top) they land on the panel
	if thaw.dir > 0:
		var top_y := (get_global_transform().affine_inverse() * info.get_global_rect().position).y
		for k in thaw.drips.size():
			if _landed.has(k): continue
			var bd: Array = thaw.bead(k)
			if int(bd[2]) != 2: continue
			var at := _on_card(thaw.drop.transform * (bd[0] as Vector3))
			if at.y < top_y: continue
			_landed[k] = true
			_land(k, at)
	_drops_run(dt)
