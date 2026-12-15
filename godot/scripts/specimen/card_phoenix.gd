class_name CardPhoenix
extends Control
## (11.12) The phoenix's card, second go (the user: the first — falling feathers, wings, ash — was rubbish; instead
## the card's brass frame and its panel's slate grown over with the skull's own smouldering feathers; burning, all
## they cover burns through and falls away, the words, buttons and ✕ left hanging; then it all comes back, rewound,
## as the triceratops' amber). The plumage is shaders/card_phx_plume (the skull's feathers of bone.gdshader skin 9, in
## 2D, in its own bird's colours), drawn twice: on the card's frame (over its brass, under its window and panel) and
## in the panel (over its slate, under its words). One clock: the fire runs out from the skull over the card, a
## moment of nothing, and the same clock run back. Every 30–40 s, or at a tap on the skull; the skull itself only
## smoulders and flares with it (its own burning round is held: SpecBeastFx.Flare.held).

const SPEED := 260.0            # the fire's pace (pt/s)
const CATCH := 34.0             # (as the shader)
const EVERY := [30.0, 40.0]
const HOLD := 3.6               # burnt through, nothing: this long
const BACK := 1.7               # the rewind runs this much faster than the fire

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var flare: SpecBeastFx.Flare

var _hosts: Array = []          # [holder, rect, mode]
var _mat0: ShaderMaterial
var _mat1: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _next := 8.0
var _state := ""                # "", "burn", "hold", "back"
var _clock := 0.0
var _end := 0.0                 # the clock when all has burnt
var _hold_t := 0.0
var _rim: Control
var _gone := 0.0               # all burnt: the dark itself fades, the screen behind the card shows through
var _halo: Array = []
var _crackle_at := -9.0
var _embers: Embers
var _amb := 0.0
var _down_at := Vector2(-1, -1)
var _down_t := 0.0
var _down_skull := false
var _touch: Array = []          # where a finger went over the feathers: x, y (card), when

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
	_rng.randomize()
	_next = _rng.randf_range(7.0, 10.0)
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("phx_burn="): _next = float(ar.get_slice("=", 1))
	flare.held = true
	_embers = Embers.new()
	_embers.z_index = 5
	card.add_child.call_deferred(_embers)
	var pal := 2
	if flare.mat: pal = int(flare.mat.get_shader_parameter("feather_pal"))
	var sh := preload("res://shaders/card_phx_plume.gdshader")
	_mat0 = ShaderMaterial.new()
	_mat0.shader = sh
	_mat0.set_shader_parameter("mode", 0)
	_mat1 = ShaderMaterial.new()
	_mat1.shader = sh
	_mat1.set_shader_parameter("mode", 1)
	for m: ShaderMaterial in [_mat0, _mat1]:
		m.set_shader_parameter("corner", Reveal.CARD_R)
		m.set_shader_parameter("info_r", Reveal.INFO_R)
		m.set_shader_parameter("pal", pal)
		m.set_shader_parameter("speed", SPEED)
	# (11.12, the user: the halo behind the stone jumped as the burning card took the window's place) the window's
	# backdrop while it burns is the studio's own, drawn now and then by a camera that sees only it
	if is_instance_valid(view.studio):
		_bgvp = SubViewport.new()
		_bgvp.own_world_3d = false
		_bgvp.world_3d = view.studio.vp.find_world_3d()
		_bgvp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_bgvp)
		_bgcam = Camera3D.new()
		_bgcam.cull_mask = SpecStudio.BACKDROP
		_bgvp.add_child(_bgcam)
		_bgcam.current = true
		_mat0.set_shader_parameter("win_tex", _bgvp.get_texture())
		# (14.12) the studio drawn see-through from the start: switched over at the blaze it had its buffers made anew
		# — a 40 ms stall right as the fire caught (its sky covers it all the while, so nothing shows of it)
		view.studio.vp.transparent_bg = true
	_host(card, 0, _mat0, 0)
	_host(info, 1, _mat1, 1)
	_rim = card.get_node_or_null("InfoRim")
	# (11.12, the user: the brass ribbon over the panel under feathers too, as the rest of the frame — not hidden: its
	# own shape is the mask of a feather layer laid on it)
	if _rim:
		_rim.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var m2 := ShaderMaterial.new()
		m2.shader = sh
		m2.set_shader_parameter("mode", 2)
		m2.set_shader_parameter("corner", Reveal.CARD_R)
		m2.set_shader_parameter("info_r", Reveal.INFO_R)
		m2.set_shader_parameter("pal", pal)
		m2.set_shader_parameter("speed", SPEED)
		_host(_rim, 0, m2, 2)
	var holder := card.get_parent()
	if holder:
		for h in holder.get_children():
			if h != card and h is CanvasItem and h.has_meta("halo"): _halo.append(h)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(flare): flare.held = false
		if is_instance_valid(_rim):
			_rim.modulate.a = 1.0
			_rim.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
		_set_gone(0.0))

func _host(host: Control, at: int, m: ShaderMaterial, mode: int) -> void:
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hold)
	host.move_child(hold, mini(at, host.get_child_count() - 1))
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = m
	hold.add_child(r)
	_hosts.append([hold, r, mode])
	tree_exiting.connect(func() -> void: if is_instance_valid(hold): hold.queue_free())

func _to_card(c: Control) -> Rect2:
	return card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

## a point of the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

func _process(dt: float) -> void:
	if not is_instance_valid(flare) or not is_instance_valid(info) or not is_instance_valid(view): return
	_t += dt
	var org := _proj(find.to_global(flare.head)) if is_instance_valid(view.studio) else card.size * Vector2(0.5, 0.35)
	# how far the fire must run to have burnt it all: to the card's furthest corner, and through
	var far := 0.0
	for c: Vector2 in [Vector2.ZERO, Vector2(card.size.x, 0), Vector2(0, card.size.y), card.size]:
		far = maxf(far, org.distance_to(c))
	_end = (far + 25.0 + CATCH * 2.6) / SPEED
	# keep the backdrop's picture fresh while all is quiet (the camera may have zoomed, the light dimmed)
	if _state == "" and _bgvp and _t - _bg_at > 1.5:
		_bg_at = _t
		_bg_shot()
	match _state:
		"":
			if _t >= _next:
				_state = "burn"
				_clock = 0.0
				# (11.12, the user: no dark stage — the feathers lay bare the clear at once) the card itself hides under
				# its plumage, which stands in for it whole (the window's backdrop too); the fire burns that through to
				# the screen behind
				_set_gone(1.0)
				Sfx.play("yaga_blaze")
				Sfx.buzz(70)
		"burn":
			_clock += dt
			if _clock >= _end:
				_state = "hold"
				_hold_t = 0.0
		"hold":
			_hold_t += dt
			if _hold_t >= HOLD:
				_state = "back"
				Sfx.play("amber_rewind")
		"back":
			_clock -= dt * BACK
			if _clock <= 0.0:
				_clock = 0.0
				_set_gone(0.0)
				_state = ""
				_next = _t + _rng.randf_range(EVERY[0], EVERY[1])
	var burning := _state != ""
	# the skull flares as the fire leaves it, and as it comes home
	var fl := 0.0
	if burning: fl = clampf(1.0 - _clock / 0.8, 0.0, 1.0)
	# (11.12, the user: the skull's own feathers never burnt) they burn on the card's clock — from its beak back over
	# its head as the fire leaves it, its bone charred and glowing while the card is gone (bright alone in the air),
	# and back again as the clock runs home
	flare.burn_drive = lerpf(1.15, -0.2, smoothstep(0.0, 1.1, _clock)) if burning else 2.0
	var alone := 0.0
	if _state == "hold": alone = smoothstep(0.0, 0.5, _hold_t) * (1.0 - smoothstep(HOLD - 0.4, HOLD, _hold_t))
	if flare.mat: flare.mat.set_shader_parameter("ember_flare", fl * 0.8 + alone * 0.9)
	var reach := _clock * SPEED - 20.0 if burning else -1.0
	# the panel's brass ribbon goes as the fire passes over it, and comes back with the rest
	if is_instance_valid(_rim):
		var ir := _to_card(info)
		var rd := org.distance_to(Vector2(ir.get_center().x, ir.position.y))
		# the ribbon, under its own feathers, goes as the fire passes over it, and comes back with the rest
		_rim.modulate.a = 1.0 - (smoothstep(rd, rd + CATCH * 2.0, reach) if burning else 0.0)
	var win := _to_card(view)
	var pan := _to_card(info)
	_spawn_embers(dt, win, org, reach)
	# (14.12) a finger's trace older than the shader's 4 s is nothing: dropped, so the shader runs only over live ones
	while not _touch.is_empty() and _t - (_touch[0] as Vector4).z > 4.5: _touch.remove_at(0)
	for h: Array in _hosts:
		var hold: Control = h[0]
		var r: ColorRect = h[1]
		var host := hold.get_parent() as Control
		# (a container lays its children in its margins: the rect back over the whole of its host)
		if host == _rim:
			r.position = hold.get_global_transform().affine_inverse() * card.global_position
			r.size = card.size
		else:
			r.position = hold.get_global_transform().affine_inverse() * host.global_position
			r.size = host.size
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("size", r.size)
		m.set_shader_parameter("pos", Vector2.ZERO if host == _rim else _to_card(host).position)
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("win", Vector4(win.position.x, win.position.y, win.size.x, win.size.y))
		m.set_shader_parameter("pan", Vector4(pan.position.x, pan.position.y, pan.size.x, pan.size.y))
		m.set_shader_parameter("org", org)
		m.set_shader_parameter("burn", reach)
		m.set_shader_parameter("clock", _clock)
		m.set_shader_parameter("flare", fl)
		m.set_shader_parameter("live", _gone > 0.5)
		var tp := PackedVector4Array()
		tp.resize(16)
		for i in 16:
			tp[i] = Vector4(-999, -999, -99, 0)
			if i < _touch.size(): tp[i] = _touch[i]
		m.set_shader_parameter("touch", tp)
		m.set_shader_parameter("touch_n", _touch.size())
		m.set_shader_parameter("now_t", _t)

func _set_gone(g: float) -> void:
	_gone = g
	var a := 1.0 - g
	if is_instance_valid(card): card.self_modulate.a = a
	# (the panel's rounded shape is the mask its words are cut by: it stays; the slate drawn in it fades)
	if is_instance_valid(info) and info.get_child_count() > 0:
		var sl := info.get_child(0) as CanvasItem
		if sl and sl.get_child_count() == 0: sl.modulate.a = a
	# (11.12, the user: the stone's window hung on as a dark box) its backdrop goes too — the studio drawn clear, the
	# skull alone in the air; the shade under its name fades
	_window_clear(g > 0.0)
	if is_instance_valid(view):
		for c in view.get_children():
			if c is TextureRect and (c as TextureRect).texture is GradientTexture2D: (c as CanvasItem).modulate.a = a
	# (the glow round the card: it fades as the fire leaves, and comes back with it)
	for h: CanvasItem in _halo:
		if is_instance_valid(h): h.create_tween().tween_property(h, "modulate:a", a, 0.6 if g > 0.0 else 0.4)

var _clear := false
var _bgvp: SubViewport           # the studio's backdrop alone (its haze and sky, no find), the same camera
var _bgcam: Camera3D
var _bg_at := -99.0
var _bg_key: Array = []
var _bg_mode := Environment.BG_SKY
var _cull := 0
func _bg_shot() -> void:
	var st := view.studio
	if not is_instance_valid(st) or not st.cam: return
	# (14.12) nothing changed since the last picture — the camera, the light — nothing to draw (a new Environment each
	# 1.5 s made the backdrop's own sky and light be set up again, and the whole studio redrawn, for the same picture)
	var e := st.env
	var key := [st.vp.size, st.vp.msaa_3d, st.cam.global_transform, st.cam.fov, st.cam.h_offset, st.cam.v_offset,
		e.background_mode, e.background_color, e.background_energy_multiplier, e.ambient_light_color, e.ambient_light_energy,
		e.ambient_light_sky_contribution, e.tonemap_exposure, e.tonemap_white, e.glow_enabled, e.glow_intensity, e.fog_enabled,
		e.adjustment_enabled, e.adjustment_brightness, e.glow_hdr_threshold, e.glow_bloom, e.sky,
		st._haze.get_shader_parameter("haze") if st._haze else null]
	if key == _bg_key: return
	_bg_key = key
	_bgvp.size = st.vp.size
	_bgvp.msaa_3d = st.vp.msaa_3d
	_bgcam.global_transform = st.cam.global_transform
	_bgcam.fov = st.cam.fov
	_bgcam.near = st.cam.near
	_bgcam.far = st.cam.far
	_bgcam.h_offset = st.cam.h_offset
	_bgcam.v_offset = st.cam.v_offset
	# (its own copy of the studio's light and sky: the studio's is made clear while it burns)
	_bgcam.environment = st.env.duplicate() as Environment
	_bgvp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _window_clear(on: bool) -> void:
	if on == _clear or not is_instance_valid(view) or not is_instance_valid(view.studio): return
	_clear = on
	var st := view.studio
	if on:
		_bg_mode = st.env.background_mode
		_cull = st.cam.cull_mask
		st.env.background_mode = Environment.BG_CLEAR_COLOR
		st.cam.cull_mask = _cull & ~SpecStudio.BACKDROP
	else:
		st.env.background_mode = _bg_mode
		st.cam.cull_mask = _cull

func _feathered(p: Vector2, win: Rect2) -> bool:
	if not Rect2(Vector2.ZERO, card.size).grow(-3.0).has_point(p): return false
	return not win.grow(-6.0).has_point(p) or p.y > _to_card(info).position.y - 8.0

func _spawn_embers(dt: float, win: Rect2, org: Vector2, reach: float) -> void:
	if not is_instance_valid(_embers): return
	# off the smouldering feathers, all the time (not off what has burnt)
	_amb += dt * 22.0
	while _amb >= 1.0:
		_amb -= 1.0
		# (11.12, the user: off the frame too, its top as well — the panel's area outweighed the thin frame) half
		# off the frame's brass round the window, half off the panel
		var p: Vector2
		if _rng.randf() < 0.55:
			var per := 2.0 * (win.size.x + win.size.y)
			var u := _rng.randf() * per
			var band := _rng.randf_range(1.0, maxf(3.0, win.position.x - 1.0))
			if u < win.size.x: p = Vector2(win.position.x + u, win.position.y - band)
			elif u < win.size.x + win.size.y: p = Vector2(win.end.x + band, win.position.y + u - win.size.x)
			elif u < 2.0 * win.size.x + win.size.y: p = Vector2(win.position.x + u - win.size.x - win.size.y, win.end.y)
			else: p = Vector2(win.position.x - band, win.position.y + u - 2.0 * win.size.x - win.size.y)
		else:
			var pr := _to_card(info)
			p = Vector2(pr.position.x + _rng.randf() * pr.size.x, pr.position.y + _rng.randf() * pr.size.y)
		if not _feathered(p, win): continue
		if reach > 0.0 and org.distance_to(p) < reach: continue
		if _state == "hold": continue
		_embers.add(p, Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-30, -10)), _rng.randf_range(1.6, 3.2), _rng.randf_range(1.4, 2.8))
	# off the fire's front while it burns: thick
	if _state == "burn" and reach > 0.0:
		for i in int(dt * 140.0) + 1:
			var a := _rng.randf() * TAU
			var p := org + Vector2(cos(a), sin(a)) * (reach + _rng.randf_range(-10.0, 20.0))
			if not _feathered(p, win): continue
			_embers.add(p, Vector2(cos(a), sin(a)) * _rng.randf_range(10, 40) + Vector2(0, -_rng.randf_range(30, 80)), _rng.randf_range(0.8, 1.8), _rng.randf_range(1.6, 3.6))

func _burst(p: Vector2, n: int) -> void:
	if not is_instance_valid(_embers): return
	# the flash where the finger went
	_embers.add(p, Vector2.ZERO, 0.35, 9.0)
	for i in n:
		var a := _rng.randf_range(-PI * 0.95, -PI * 0.05)
		_embers.add(p + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-6, 6)), Vector2(cos(a), sin(a)) * _rng.randf_range(40, 130), _rng.randf_range(0.7, 1.9), _rng.randf_range(1.4, 3.4))

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or _state != "": return
	var pos := Vector2(-1, -1)
	var press := false
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		pos = (ev as InputEventScreenTouch).position
		press = true
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
		press = true
	elif ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		pos = (ev as InputEventMouseMotion).position
	if ev is InputEventScreenTouch and not (ev as InputEventScreenTouch).pressed: pos = (ev as InputEventScreenTouch).position
	if ev is InputEventMouseButton and not (ev as InputEventMouseButton).pressed: pos = (ev as InputEventMouseButton).position
	if pos.x < 0.0: return
	var g := get_viewport().get_canvas_transform().affine_inverse() * pos
	var cp := card.get_global_transform().affine_inverse() * g
	var win := _to_card(view)
	# a tap on the skull — a real tap, not a turn of the stone: down and up again, close, quick — it all goes up now
	var release := (ev is InputEventScreenTouch and not (ev as InputEventScreenTouch).pressed) or (ev is InputEventMouseButton and not (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	var in_skull := win.has_point(cp) and not info.get_global_rect().has_point(g)
	if press:
		_down_at = pos
		_down_t = _t
		_down_skull = in_skull
	if release:
		if _down_skull and _down_at.distance_to(pos) < 12.0 and _t - _down_t < 0.35: _next = _t
		_down_skull = false
		return
	if in_skull: return
	# (11.12, the user) a finger over the feathers: they flare up under it, smoulder down after
	if _feathered(cp, win) and (_touch.is_empty() or Vector2((_touch[_touch.size() - 1] as Vector4).x, (_touch[_touch.size() - 1] as Vector4).y).distance_to(cp) > 12.0 or press):
		# (a fast drag skips: fill the gap so the line burns whole)
		if not press and not _touch.is_empty():
			var lt: Vector4 = _touch[_touch.size() - 1]
			var lp := Vector2(lt.x, lt.y)
			var n := mini(4, int(lp.distance_to(cp) / 18.0))
			for j in range(1, n):
				var q := lp.lerp(cp, float(j) / n)
				_touch.append(Vector4(q.x, q.y, _t, 0))
		_touch.append(Vector4(cp.x, cp.y, _t, 0))
		while _touch.size() > 16: _touch.remove_at(0)
		_burst(cp, 10 if press else 6)
		if _t - _crackle_at > 0.18:
			_crackle_at = _t
			Sfx.play("candle_take")
			Sfx.buzz(8)

## (11.12, the user: the card should give off heat and embers as the skull does; a finger's sparks were sticks) soft
## glowing embers, the skull's own: they rise off the feathers all the time, pour off the fire's front as it burns,
## and burst out where a finger goes over the feathers
class Embers extends Node2D:
	var ps: Array = []            # [pos, vel, age, life, size, seed]
	var tex: Texture2D
	func _ready() -> void:
		tex = FxLayer.puff()
		material = FxLayer.add_material()
	func add(p: Vector2, v: Vector2, life: float, sz: float) -> void:
		if ps.size() > 260: return
		ps.append([p, v, 0.0, life, sz, randf() * 10.0])
	func _process(dt: float) -> void:
		var i := 0
		while i < ps.size():
			var e: Array = ps[i]
			e[2] = float(e[2]) + dt
			if float(e[2]) >= float(e[3]):
				ps.remove_at(i)
				continue
			var sd: float = e[5]
			var a: float = e[2]
			# rising, drifting side to side, slowing
			var v: Vector2 = e[1]
			v = v * pow(0.35, dt) + Vector2(sin(a * 3.0 + sd) * 30.0, -22.0) * dt
			e[1] = v
			e[0] = (e[0] as Vector2) + v * dt
			i += 1
		queue_redraw()
	func _draw() -> void:
		for e: Array in ps:
			var k: float = float(e[2]) / float(e[3])
			var sd: float = e[5]
			var fl := 0.75 + 0.25 * sin(float(e[2]) * 18.0 + sd * 7.0)
			var hot := 1.0 - k
			# white-yellow, cooling through orange to deep red
			var c := Color(1.0, 0.45 + 0.5 * hot * hot, 0.1 + 0.35 * hot * hot * hot) * (fl * (1.0 - k * k) * minf(1.0, float(e[2]) * 8.0))
			var sz: float = e[4]
			var pos: Vector2 = e[0]
			# a wide soft glow and its hot core
			draw_texture_rect(tex, Rect2(pos - Vector2.ONE * sz * 3.0, Vector2.ONE * sz * 6.0), false, c * 0.45)
			draw_texture_rect(tex, Rect2(pos - Vector2.ONE * sz * 1.1, Vector2.ONE * sz * 2.2), false, c * 1.8)
