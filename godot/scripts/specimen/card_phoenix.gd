class_name CardPhoenix
extends Control
## (11.12) The phoenix's card (decided with the user: it burns and rises again with the skull; its cycle 28 s). On
## the skull's own clock (SpecBeastFx.Flare): while it smoulders, ember feathers drift down out of the stone onto the
## panel, burn out there into little heaps of ash, and the words they fall on warm; at its blaze two great wings of
## fire unfold from behind it, wider than the card, beat once and fold away into sparks (shaders/card_phx_fire); the
## panel's slate goes under ash (shaders/card_phx_ash: on the slate, never on the words), the brass sooty; at its
## rebirth the ash lifts away and flies up as sparks back into the stone, the words flash warm, the brass clean. A
## finger drawn over the ash blows it off; a tap on the skull while it smoulders sets it ablaze at once.

const MARGIN := 90.0            # the layer reaches past the card on every side (the wings are wider than it)
const FEATHER_PT := 24.0

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var flare: SpecBeastFx.Flare

var _fire: ColorRect
var _fm: ShaderMaterial
var _ash: ColorRect
var _am: ShaderMaterial
var _hold: Control
var _rng := RandomNumberGenerator.new()
var _feathers: Array = []       # {p, v, ang, spin, state, landed, t}
var _spots: Array = []          # [pos, radius, k]
var _blown: Array = []          # Vector4: x, y, r, when
var _next_f := 0.0
var _last_ph := 0.0
var _flashed := false
var _blazed := false
var _words0 := {}
var _t := 0.0

static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Flare)
	if found.is_empty(): return
	var cp := CardPhoenix.new()
	cp.card = card_
	cp.view = view_
	cp.info = info_
	cp.find = p
	cp.flare = found[0]
	card_.add_child(cp)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("phx_at="): flare.t = float(ar.get_slice("=", 1))
	# the ash: in the panel, over its slate, under its words
	_hold = Control.new()
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_hold)
	info.move_child(_hold, mini(1, info.get_child_count() - 1))
	tree_exiting.connect(func() -> void:
		if is_instance_valid(_hold): _hold.queue_free()
		_restore_words())
	_ash = ColorRect.new()
	_ash.color = Color.WHITE
	_ash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_am = ShaderMaterial.new()
	_am.shader = preload("res://shaders/card_phx_ash.gdshader")
	_ash.material = _am
	_hold.add_child(_ash)
	# the fire: over the whole card and past it
	_fire = ColorRect.new()
	_fire.color = Color.WHITE
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fm = ShaderMaterial.new()
	_fm.shader = preload("res://shaders/card_phx_fire.gdshader")
	_fm.set_shader_parameter("corner", Reveal.CARD_R)
	_fm.set_shader_parameter("fsize", FEATHER_PT)
	_fire.material = _fm
	add_child(_fire)

## a point of the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

func _info_rect() -> Rect2:
	return card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)

func _process(dt: float) -> void:
	if not is_instance_valid(flare) or not is_instance_valid(info): return
	_t += dt
	var ph := flare.ph()
	if ph < _last_ph:
		# a new round: all clean again
		_flashed = false
		_blazed = false
		_spots.clear()
		_blown.clear()
	_last_ph = ph
	# this layer over the card, MARGIN past it all round (the card lays its children in its margins: undo that)
	var off := Vector2(MARGIN, MARGIN)
	_fire.position = -position - off
	_fire.size = card.size + off * 2.0
	var ir := _info_rect()
	_ash.position = _hold.get_global_transform().affine_inverse() * info.global_position
	_ash.size = info.size
	var head := _proj(find.to_global(flare.head)) if is_instance_valid(view.studio) else card.size * Vector2(0.5, 0.35)
	var org := head + off
	_feathers_tick(dt, ph, head, ir)
	# the blaze: wings open (14–14.8), beat once (14.8–16.2), fold away into sparks (16.2–17)
	var wk := smoothstep(14.0, 14.8, ph) * (1.0 - smoothstep(16.6, 17.2, ph))
	var flap := smoothstep(14.8, 16.2, ph)
	var fade := smoothstep(16.1, 17.0, ph)
	if ph >= 13.9 and not _blazed:
		_blazed = true
		Sfx.play("yaga_blaze")
		Sfx.buzz(80)
	# the ash over the slate and the soot on the brass, from the blaze until the rebirth
	var ash := smoothstep(15.6, 17.4, ph) * (1.0 - smoothstep(20.0, 23.0, ph))
	var rise := clampf((ph - 20.0) / 3.5, 0.0, 1.0)
	if ph >= 21.2 and not _flashed:
		_flashed = true
		_flash_words()
		Sfx.play("candle_light")
	_fm.set_shader_parameter("size", _fire.size)
	_fm.set_shader_parameter("org", org)
	_fm.set_shader_parameter("span", card.size.x * 0.72)
	_fm.set_shader_parameter("wing_k", wk)
	_fm.set_shader_parameter("flap", flap)
	_fm.set_shader_parameter("fade", fade)
	_fm.set_shader_parameter("now", _t)
	_fm.set_shader_parameter("card_r", Vector4(off.x, off.y, card.size.x, card.size.y))
	_fm.set_shader_parameter("soot", ash * 0.9)
	_fm.set_shader_parameter("panel", Vector4(ir.position.x + off.x, ir.position.y + off.y, ir.size.x, ir.size.y))
	_fm.set_shader_parameter("rise", rise if ph >= 20.0 and ph < 24.0 else -1.0)
	var fa := PackedVector4Array()
	fa.resize(12)
	for i in 12:
		fa[i] = Vector4(0, 0, 0, -1)
		if i < _feathers.size():
			var f: Dictionary = _feathers[i]
			var fp: Vector2 = f.p
			fa[i] = Vector4(fp.x + off.x, fp.y + off.y, float(f.ang), float(f.state))
	_fm.set_shader_parameter("feat", fa)
	_am.set_shader_parameter("size", info.size)
	_am.set_shader_parameter("ash", ash)
	_am.set_shader_parameter("rise", smoothstep(0.0, 1.0, rise) if ph >= 20.0 else 0.0)
	_am.set_shader_parameter("now", _t)
	_am.set_shader_parameter("ember", smoothstep(16.0, 17.0, ph) * (1.0 - smoothstep(19.0, 20.5, ph)) + 0.4)
	var sa := PackedVector4Array()
	sa.resize(12)
	for i in 12:
		sa[i] = Vector4(0, 0, 1, 0)
		if i < _spots.size():
			var s: Array = _spots[i]
			var sp: Vector2 = s[0]
			sa[i] = Vector4(sp.x, sp.y, float(s[1]), float(s[2]) * (1.0 - (smoothstep(20.0, 23.0, ph) if ph >= 20.0 else 0.0)))
	_am.set_shader_parameter("spots", sa)
	var ba := PackedVector4Array()
	ba.resize(16)
	for i in 16:
		ba[i] = Vector4(0, 0, 1, -1)
		if i < _blown.size(): ba[i] = _blown[i]
	_am.set_shader_parameter("blown", ba)

## the ember feathers: from the skull while it smoulders (4–13 s), drifting down, swaying, onto the panel; there
## they burn out (4 s) into ash (2.5 s), leaving a little heap of it; the words they fall on warm a while
func _feathers_tick(dt: float, ph: float, head: Vector2, ir: Rect2) -> void:
	if ph >= 4.0 and ph < 13.0 and _t >= _next_f and _feathers.size() < 12:
		_next_f = _t + _rng.randf_range(0.8, 1.5)
		_feathers.append({p = head + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-10, 20)), v = Vector2(_rng.randf_range(-12, 12), 18.0),
			ang = _rng.randf() * TAU, spin = _rng.randf_range(-1.5, 1.5), state = 0.0, landed = false, t = 0.0, ph = _rng.randf() * TAU,
			land_y = _rng.randf_range(ir.position.y + 14.0, ir.end.y - 70.0)})
	var keep := []
	for f: Dictionary in _feathers:
		f.t = float(f.t) + dt
		if not f.landed:
			# falling as a feather falls: swaying side to side, turning, slow
			var sway := sin(float(f.t) * 2.2 + float(f.ph))
			var v: Vector2 = f.v
			f.p = (f.p as Vector2) + Vector2(v.x + sway * 28.0, v.y * (0.75 + 0.35 * absf(sway))) * dt
			f.ang = float(f.ang) + float(f.spin) * dt * (0.4 + absf(sway))
			f.state = minf(0.35, float(f.t) * 0.05)
			if (f.p as Vector2).y >= float(f.land_y):
				f.landed = true
				f.t = 0.0
				_warm_near(f.p as Vector2)
		else:
			f.state = minf(1.0, 0.35 + float(f.t) / 4.0 * 0.65) if float(f.t) < 4.0 else 1.0 + minf(1.0, (float(f.t) - 4.0) / 2.5)
			if float(f.t) >= 4.0 and not f.has("heap"):
				f.heap = true
				var at := (f.p as Vector2) - ir.position
				_spots.append([at, FEATHER_PT * 0.75, 1.0])
				if _spots.size() > 12: _spots.remove_at(0)
		if float(f.state) < 2.0: keep.append(f)
	_feathers = keep

## a feather landed: the words near it warm, and cool back
func _warm_near(cp: Vector2) -> void:
	for l in info.find_children("*", "Label", true, false):
		var lb := l as Label
		if not lb.is_visible_in_tree(): continue
		var r := card.get_global_transform().affine_inverse() * lb.get_global_rect()
		if r.grow(10.0).has_point(cp):
			if not _words0.has(lb): _words0[lb] = lb.self_modulate
			var tw := lb.create_tween()
			tw.tween_property(lb, "self_modulate", Color(1.35, 0.8, 0.45), 0.35)
			tw.tween_property(lb, "self_modulate", _words0[lb] as Color, 2.5)

## the rebirth: every word flashes warm and comes back
func _flash_words() -> void:
	for l in info.find_children("*", "Label", true, false):
		var lb := l as Label
		if not lb.is_visible_in_tree(): continue
		if not _words0.has(lb): _words0[lb] = lb.self_modulate
		var tw := lb.create_tween()
		tw.tween_property(lb, "self_modulate", Color(1.6, 1.15, 0.6), 0.25).set_delay(_rng.randf_range(0.0, 0.4))
		tw.tween_property(lb, "self_modulate", _words0[lb] as Color, 1.2)

func _restore_words() -> void:
	for lb: Label in _words0:
		if is_instance_valid(lb): lb.self_modulate = _words0[lb]

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var pos := Vector2(-1, -1)
	var press := false
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		pos = (ev as InputEventScreenTouch).position
		press = true
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
		press = true
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
	elif ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		pos = (ev as InputEventMouseMotion).position
	if pos.x < 0.0: return
	var g := get_viewport().get_canvas_transform().affine_inverse() * pos
	var ph := flare.ph()
	# a tap on the skull while it smoulders: ablaze now
	if press and view.get_global_rect().has_point(g) and not info.get_global_rect().has_point(g) and ph < 13.0:
		flare.ignite()
		return
	# a finger over the ash: it blows off
	if info.get_global_rect().has_point(g) and ph > 15.5 and ph < 21.0:
		var lp := info.get_global_transform().affine_inverse() * g
		if _blown.is_empty() or Vector2((_blown[_blown.size() - 1] as Vector4).x, (_blown[_blown.size() - 1] as Vector4).y).distance_to(lp) > 10.0:
			_blown.append(Vector4(lp.x, lp.y, 22.0, _t))
			if _blown.size() > 16: _blown.remove_at(0)
