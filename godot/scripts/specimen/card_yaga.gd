class_name CardYaga
extends Control
## (9.12) Yaga's fire (a skull's legend «yaga», SpecSkullFx._yaga) and its card — the skull Vasilisa took off the fence
## of Yaga's hut and carried home on a stick through the dark wood, whose eyes burnt her stepmother and her sisters
## to ash. Second pass (the first — a flat darkness, doubled words for shadows, a round blot for a burn — «not it»):
## - a lantern: the card is night; the skull's light pours out of its sockets the way its face looks (card_yaga
##   .gdshaderinc: a cone, wide when it looks at us, narrow turned aside, all but out turned away) — turn the stone,
##   and its light goes over the panel, lighting now the price, now the badges;
## - shadows: everything written on the panel throws a long shadow away from the eyes, read off the screen
##   (card_yaga_shadow.gdshader); the light trembles with the fire, and every shadow with it, leaping on a flare;
## - the fence: every so often (and at a tap on the stone) stakes rise out of the brass band over the panel, a row of
##   skulls on them standing against the foot of the window — one stake bare: the one this skull was taken from. Their
##   eyes kindle one after another, they turn to it, pour their light into it, it blazes up and sweeps its gaze over
##   the panel; the stakes throw long shadows over the panel, swinging with the fire; then dark, and down;
## - the gaze burns: a tap on the panel and its gaze narrows onto the spot as through a lens, the word there heats like
##   iron, glows, smokes, and crumbles to ash from the top down; held, the burning goes on along the line, word after
##   word. Let go, the ash lies a moment, then flies back up and the words come back out of it (nothing on the card
##   really changes: not the price, not the buttons).
## Keys: `yaga_fence=S` the first fence after S s, `yaga_every=S` then every S s; `yaga_burn=S` a press on a word
## every S s, held 1.6 s.

const FIRST := 6.0
const EVERY := Vector2(15.0, 20.0)
const DARK := 0.78
const REACH := 0.55            # the lantern's reach: so much of the card's height
const N_STAKES := 8              # the most there can be; each time 5..8 of them
const S_SKULL := 34.0
const VM := 60.0               # the fence's layer: this much past the card each side
const T_IGNITE := 1.0
const T_STEP := 0.24
const T_HEAT := 0.7            # a word: heating, then crumbling, then its fire dancing on the ashes (9.12: «it burns too short»)
const T_CRUMBLE := 1.3
const FIRE_HOLD := 3.2
const FIRE_OUT := 2.6
const SPREAD := 3              # how many words a fire jumps to by itself, a gaze
const T_MEND := 0.9
const BURN_STEP := 0.75        # held: the next word after this long
const MEND_AFTER := 2.6

var card: Control
var view: SpecView
var info: Control
var host: Node3D
var eyes: Array = []           # {front, deep, r, light} in the host's space
var ca := Color.GREEN
var cb := Color.ORANGE
var bone_mesh: Mesh
var _flames: Array = []
var _flickers: Array = []
var _bbc: BackBufferCopy
var _shadow: ColorRect
var _dark: ColorRect
var _light: ColorRect
var _under: Control            # over the panel's slate, under its words: the stakes' shadows
var _scorch: ColorRect         # and what the gaze burnt there (card_yaga_scorch)
var _gaze_r: ColorRect         # the gaze itself (card_yaga_gaze)
var _fire_r: ColorRect         # the fire it lights on the panel (card_yaga_fire)
var _fires: Array[Vector4] = []   # this frame: the fires' feet (card), how wide, how strong
var _trail: Array = []         # the track the gaze's point burnt: {p (panel), s, hot}
var _trail_idle := 0.0
var _fx: Control
var _smoke: Control
var _t := 0.0
var _next := FIRST
var _every := Vector2.ZERO
var _burn_every := 0.0
var _burn_in := 0.0
var _flare := 0.0
var _jit := Vector2.ZERO       # the fire's trembling: where the light is, a little off
var _jit_to := Vector2.ZERO
var _jit_in := 0.0
var _e := Vector2.ZERO         # the eyes on the card, this frame
var _aim := Vector2.DOWN
var _cos_h := -1.0
var _on := 1.0
## the gaze and what it burns
var _press := false
var _gaze_at := Vector2.ZERO   # where the gaze falls (the panel's points)
var _gaze_to := Vector2.ZERO
var _gaze_t := -1.0            # since it fell (below 0: none)
var _gaze_w := 1.0             # its strength (eases out)
var _step_in := 0.0
var _words_st := {}            # label id -> {l, prev, mat, st (0 heat, 1 crumble, 2 gone, 3 mend), t, rect (panel)}
var _mend_in := -1.0
var _spread_left := SPREAD
var _fcol := Vector3.ONE       # the fire's colour now: the skull's own, drifting as in its sockets
var _fcol2 := Vector3.ONE
var _buzz := 0.0
var _ash: Array = []           # {p, v, age, life, sz, hot, to (flying home: its target, else null), fall}
var _puffs: Array = []
var _sparks: Array = []
var _beams: Array = []         # {a, b, age, life, w, grow}
## the fence
var _f_t := -1.0
var _vp: SubViewport
var _vrect: TextureRect
var _cam: Camera3D
var _sun: DirectionalLight3D
var _stakes: Array = []
var _bare := 3
var _n := 7                    # the stakes this time
var _bone_c := Vector3.ZERO
var _bone_k := 1.0
var _swept := false
var _sweeping := false
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "yaga" or card_.has_meta("yaga_card"): return
	var h: Node3D = p if p.has_meta("yaga") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("yaga"):
				h = n
				break
	if h == null or (h.get_meta("yaga") as Array).is_empty(): return
	card_.set_meta("yaga_card", true)
	p.set_meta("yaga_tap", true)
	var cy := CardYaga.new()
	cy.card = card_
	cy.view = view_
	cy.info = info_
	cy.host = h
	cy.eyes = h.get_meta("yaga")
	var cols: Array = h.get_meta("yaga_cols", [Color.GREEN, Color.ORANGE])
	cy.ca = cols[0]
	cy.cb = cols[1]
	var geo: Variant = h.get_meta("yaga_bone") if h.has_meta("yaga_bone") else null
	for n in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if geo != null and mi.has_meta("geo") and mi.get_meta("geo") == geo and mi.mesh: cy.bone_mesh = mi.mesh
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == SpecSkullFx.FLAME:
			cy._flames.append([mi.material_override, float((mi.material_override as ShaderMaterial).get_shader_parameter("power"))])
	if cy.bone_mesh == null and geo is Geo: cy.bone_mesh = (geo as Geo).to_mesh()
	for n in h.find_children("*", "Node", true, false):
		if n is SpecSkullFx.Flicker: cy._flickers.append([n, (n as SpecSkullFx.Flicker).base])
	card_.add_child(cy)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	_every = EVERY
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("yaga_fence="): _next = float(ar.get_slice("=", 1))
		if ar.begins_with("yaga_every="):
			var ev := float(ar.get_slice("=", 1))
			_every = Vector2(ev, ev)
		if ar.begins_with("yaga_burn="): _burn_every = float(ar.get_slice("=", 1))
	_burn_in = _burn_every
	_under = Control.new()
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_under)
	info.move_child(_under, mini(1, info.get_child_count() - 1))
	_under.draw.connect(_draw_under)
	_scorch = ColorRect.new()
	_scorch.color = Color.WHITE
	_scorch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scm := ShaderMaterial.new()
	scm.shader = preload("res://shaders/card_yaga_scorch.gdshader")
	_scorch.material = scm
	info.add_child(_scorch)
	info.move_child(_scorch, _under.get_index())
	# (the screen as it is now — the card with its words — for the shadows to read)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = _rect(preload("res://shaders/card_yaga_shadow.gdshader"))
	_dark = _rect(preload("res://shaders/card_yaga_dark.gdshader"))
	_light = _rect(preload("res://shaders/card_yaga_light.gdshader"))
	_fire_r = _rect(preload("res://shaders/card_yaga_fire.gdshader"))
	_gaze_r = _rect(preload("res://shaders/card_yaga_gaze.gdshader"))
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.material = FxLayer.add_material()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_smoke = Control.new()
	_smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke.draw.connect(_draw_smoke)
	add_child(_smoke)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)

func _rect(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	return r

func _rest() -> void:
	if is_instance_valid(_under): _under.queue_free()
	if is_instance_valid(_scorch): _scorch.queue_free()
	for id: int in _words_st.keys(): _unburn(id)
	for f: Array in _flickers:
		if is_instance_valid(f[0]): (f[0] as SpecSkullFx.Flicker).base = float(f[1])
	for f: Array in _flames: (f[0] as ShaderMaterial).set_shader_parameter("power", float(f[1]))

func _call() -> void:
	if _f_t < 0.0: _fence()

# ------------------------------------------------------------------ where things are

func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

func _to_card(ip: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * (info.get_global_transform() * ip)

func _to_info(cp: Vector2) -> Vector2:
	return info.get_global_transform().affine_inverse() * (get_global_transform() * cp)

## where an eye's fire comes from, in the host's space: low in the socket, where its flames start (from the socket's
## rim the gaze seemed to come out of the flames' tips)
static func _eye_base(ey: Dictionary) -> Vector3:
	return (ey.deep as Vector3).lerp(ey.front, 0.45) + Vector3(0.0, -float(ey.r) * 0.35, 0.0)

## the lantern: where the eyes are on the card, the way the face looks there, how wide its light and how much of it
func _lantern() -> void:
	var mid := Vector3.ZERO
	var dir := Vector3.ZERO
	for ey: Dictionary in eyes:
		mid += _eye_base(ey)
		dir += (ey.front as Vector3) - (ey.deep as Vector3)
	mid /= eyes.size()
	var wm := host.global_transform * mid
	var wd := (host.global_basis * dir).normalized()
	var cam := view.studio.cam
	var toward := (cam.global_position - wm).normalized()
	var f := wd.dot(toward)
	_e = _proj(wm)
	var d2 := _proj(wm + wd * 0.4) - _e
	if d2.length() > 0.5: _aim = _aim.slerp(d2.normalized(), 0.3)
	# (looking at us: its light all round; aside: a narrow beam the way it looks; away: all but out)
	_cos_h = lerpf(0.72, -1.0, smoothstep(0.05, 0.85, f))
	_on = smoothstep(-0.6, -0.05, f)

func _flick() -> float:
	for ey: Dictionary in eyes:
		if is_instance_valid(ey.light) and _flickers.size():
			return (ey.light as OmniLight3D).light_energy / maxf(0.01, float(_flickers[0][1]) * (1.0 + 2.2 * _flare))
	return 1.0

func _words() -> Array:
	var out := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0 or l.text.strip_edges() == "": continue
		var b := l.get_parent()
		var in_button := false
		while b != null and b != info:
			if b is BaseButton:
				in_button = true
				break
			b = b.get_parent()
		if not in_button: out.append(l)
	return out

func _on_button(g: Vector2) -> bool:
	for n in info.find_children("*", "BaseButton", true, false):
		var b := n as Control
		if b.is_visible_in_tree() and b.get_global_rect().has_point(g): return true
	return false

## where a label's text is, in the label's own points (by its alignment)
func _text_box(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var sz := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	sz.x = minf(sz.x, l.size.x)
	var x := 0.0
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER: x = (l.size.x - sz.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT: x = l.size.x - sz.x
	var y := (l.size.y - sz.y) * 0.5
	return Rect2(Vector2(x, y), sz)

## and on the panel
func _panel_rect(l: Label) -> Rect2:
	var tb := _text_box(l)
	return Rect2(info.get_global_transform().affine_inverse() * (l.get_global_transform() * tb.position), tb.size)

# ------------------------------------------------------------------ the gaze

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info) or not view.is_visible_in_tree(): return
	var down := false
	var pos := Vector2.ZERO
	if ev is InputEventScreenTouch:
		down = (ev as InputEventScreenTouch).pressed
		pos = (ev as InputEventScreenTouch).position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = (ev as InputEventMouseButton).pressed
		pos = (ev as InputEventMouseButton).position
	else: return
	if not down:
		_release()
		return
	if not info.get_global_rect().has_point(pos) or _on_button(pos): return
	_gaze(info.get_global_transform().affine_inverse() * pos)

## the gaze falls on `ip` and narrows onto it; the word there (or the nearest) is set alight
func _gaze(ip: Vector2) -> void:
	_press = true
	_gaze_to = ip
	if _gaze_t < 0.0 or _gaze_w < 0.2: _gaze_at = ip
	_gaze_t = 0.0
	_gaze_w = 1.0
	_step_in = BURN_STEP
	_mend_in = -1.0
	_spread_left = SPREAD
	_flare = maxf(_flare, 0.5)
	Sfx.play("yaga_ignite")
	Sfx.buzz(25)
	var best: Label = null
	var bd := 46.0
	for l: Label in _words():
		var r := _panel_rect(l).grow(5.0)
		var near := Vector2(clampf(ip.x, r.position.x, r.end.x), clampf(ip.y, r.position.y, r.end.y))
		var d := near.distance_to(ip)
		if d < bd and not _words_st.has(l.get_instance_id()):
			bd = d
			best = l
	if best: get_tree().create_timer(0.3).timeout.connect(_ignite.bind(best))

func _release() -> void:
	_press = false

## the next word along: on the same line to the right first, then the nearest still whole
func _next_word() -> Label:
	var best: Label = null
	var bs := INF
	for l: Label in _words():
		if _words_st.has(l.get_instance_id()): continue
		var c := _panel_rect(l).get_center()
		var d := c - _gaze_to
		var s := d.length() + (0.0 if absf(d.y) < 12.0 and d.x > 0.0 else 160.0)
		if s < bs:
			bs = s
			best = l
	return best

func _ignite(l: Label) -> void:
	if not is_instance_valid(l) or _words_st.has(l.get_instance_id()): return
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_yaga_burn.gdshader")
	m.set_shader_parameter("ember", _fcol)
	var tb := _text_box(l)
	m.set_shader_parameter("ty", Vector2(tb.position.y, tb.end.y))
	_words_st[l.get_instance_id()] = {l = l, prev = l.material, mat = m, st = 0, t = 0.0, rect = _panel_rect(l), spread_at = rng.randf_range(0.6, 2.0), spread = false, burst = 0.0, gust = rng.randf() * 10.0}
	l.material = m
	_gaze_to = _panel_rect(l).get_center()
	Sfx.play("yaga_sizzle")

func _unburn(id: int) -> void:
	var w: Dictionary = _words_st[id]
	if is_instance_valid(w.l): (w.l as Label).material = w.prev
	_words_st.erase(id)

func _drive_words(dt: float) -> void:
	var busy := false
	for id: int in _words_st.keys():
		var w: Dictionary = _words_st[id]
		if not is_instance_valid(w.l):
			_words_st.erase(id)
			continue
		w.t = float(w.t) + dt
		var m: ShaderMaterial = w.mat
		var r: Rect2 = w.rect
		var cr := Rect2(_to_card(r.position), r.size)
		match int(w.st):
			0:
				busy = true
				var u := float(w.t) / T_HEAT
				m.set_shader_parameter("heat", minf(u, 1.0))
				m.set_shader_parameter("crumble", 0.0)
				m.set_shader_parameter("ember", _fcol)
				if rng.randf() < dt * 10.0: _puff(cr.position + Vector2(rng.randf() * cr.size.x, 0.0), 0.7)
				if u >= 1.0:
					w.st = 1
					w.t = 0.0
			1:
				busy = true
				var u := float(w.t) / T_CRUMBLE
				m.set_shader_parameter("heat", 1.0)
				m.set_shader_parameter("crumble", minf(u, 1.0))
				# ash off the front as it runs down the word
				var fy := cr.position.y + cr.size.y * u
				for i in int(ceil(dt * (18.0 + cr.size.x * 0.5))):
					var p := Vector2(cr.position.x + rng.randf() * cr.size.x, fy + rng.randf_range(-2.0, 2.0))
					_ash.append({p = p, v = Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-30.0, 10.0)), age = 0.0, life = rng.randf_range(1.0, 2.0), sz = rng.randf_range(1.2, 3.0), hot = rng.randf() < 0.45, to = null, fall = true})
				if rng.randf() < dt * 8.0: _puff(Vector2(cr.position.x + rng.randf() * cr.size.x, fy), 1.0)
				if u >= 1.0:
					w.st = 2
					w.t = 0.0
					m.set_shader_parameter("crumble", 1.0)
			2:
				# its fire dances on the ashes a while, and catches the next word
				if float(w.t) < FIRE_HOLD + FIRE_OUT * 0.6: busy = true
				m.set_shader_parameter("ember", _fcol)
				if not w.spread and float(w.t) > float(w.spread_at) and _spread_left > 0:
					w.spread = true
					var nb := _neighbour(w.rect)
					if nb:
						_spread_left -= 1
						_ignite(nb)
						Sfx.play("yaga_blaze")
			3:
				var u := float(w.t) / T_MEND
				m.set_shader_parameter("crumble", 1.0 - clampf(u, 0.0, 1.0))
				m.set_shader_parameter("heat", 0.7 * (1.0 - clampf(u, 0.0, 1.0)))
				if u >= 1.0:
					_unburn(id)
					continue
		m.set_shader_parameter("now", _t)
	# all burnt and let go: a moment, then the ash flies home
	var gone := false
	for w: Dictionary in _words_st.values():
		if int(w.st) == 2: gone = true
	if not busy and not _press and gone:
		if _mend_in < 0.0: _mend_in = MEND_AFTER
		_mend_in -= dt
		if _mend_in <= 0.0:
			_mend_in = -1.0
			Sfx.play("yaga_mend")
			var k := 0
			for w: Dictionary in _words_st.values():
				if int(w.st) != 2: continue
				w.st = 3
				w.t = -0.12 * k
				k += 1
				var r: Rect2 = w.rect
				var cr := Rect2(_to_card(r.position), r.size)
				for i in int(20 + cr.size.x * 0.8):
					var to := cr.position + Vector2(rng.randf() * cr.size.x, rng.randf() * cr.size.y)
					_ash.append({p = to + Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(20.0, 70.0)), v = Vector2.ZERO, age = 0.0, life = T_MEND + 0.12 * k, sz = rng.randf_range(1.2, 2.6), hot = rng.randf() < 0.5, to = to, fall = false})

func _puff(p: Vector2, k: float) -> void:
	_puffs.append({p = p, v = Vector2(rng.randf_range(-8.0, 8.0), -rng.randf_range(20.0, 38.0)), age = 0.0, life = rng.randf_range(1.2, 2.2), sz = rng.randf_range(10.0, 20.0) * k})

# ------------------------------------------------------------------ the fence

func _fence() -> void:
	if bone_mesh == null or not view.is_visible_in_tree(): return
	if _vp == null: _fence_layer()
	_f_t = 0.0
	_swept = false
	_next = rng.randf_range(_every.x, _every.y)
	Sfx.play("yaga_rise")
	Sfx.buzz(60)
	var band := _band_y()
	var w := size.x
	# (9.12: each time a fence of its own — how many stakes, where, how tall, how big a skull, how askew; and the
	# order its eyes kindle in: from the left, from the right, or out from the middle)
	_n = rng.randi_range(5, N_STAKES)
	var span := rng.randf_range(0.74, 0.88)
	var x0 := rng.randf_range(0.04, 0.96 - span)
	var xs: Array[float] = []
	for i in _n: xs.append(w * (x0 + span * (float(i) + rng.randf_range(-0.3, 0.3)) / float(_n - 1)))
	xs.sort()
	# (the bare stake: the one under the skull — this skull was taken from it)
	_bare = 0
	for i in _n:
		if absf(xs[i] - _e.x) < absf(xs[_bare] - _e.x): _bare = i
	var order := rng.randi() % 3
	var ranks: Array = []
	for i in _n:
		if i == _bare: continue
		ranks.append(i)
	match order:
		1: ranks.reverse()
		2: ranks.sort_custom(func(a: int, b: int) -> bool: return absf(xs[a] - _e.x) < absf(xs[b] - _e.x))
	for i in N_STAKES:
		var st: Dictionary = _stakes[i]
		st.on = i < _n
		if not st.on:
			st.ru = 0.0
			continue
		st.base = Vector2(clampf(xs[i], 14.0, w - 14.0), band)
		var big := rng.randf()
		st.s = lerpf(26.0, 46.0, big * big)
		st.h = rng.randf_range(24.0, 70.0) + (10.0 if i == _bare else 0.0)
		st.tilt = rng.randf_range(-0.2, 0.2)
		# (at first each looks its own way: they turn to the skull as their eyes kindle)
		st.yaw0 = rng.randf_range(-0.6, 0.6)
		st.yaw = float(st.yaw0)
		st.pitch = 0.0
		st.lit = false
		st.bare = i == _bare
		st.rank = ranks.find(i)

## the brass band over the panel, on the card
func _band_y() -> float:
	return _to_card(Vector2.ZERO).y - 2.0

func _fence_layer() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.16, 0.2)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 4000.0
	_vp.add_child(_cam)
	_cam.current = true
	# (lit from behind and above, from the skull: a rim of light on them, their faces dark but for their own eyes)
	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(-0.35, PI, 0.0)
	_sun.light_energy = 0.0
	_vp.add_child(_sun)
	_vrect = TextureRect.new()
	_vrect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vrect.texture = _vp.get_texture()
	_vrect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vrect.stretch_mode = TextureRect.STRETCH_SCALE
	_vrect.visible = false
	add_child(_vrect)
	move_child(_vrect, _fx.get_index())
	var ab := bone_mesh.get_aabb()
	_bone_c = ab.get_center()
	_bone_k = 1.0 / maxf(0.001, maxf(ab.size.x, ab.size.y))
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.46, 0.42, 0.35)
	bm.roughness = 0.85
	bm.rim_enabled = true
	bm.rim = 0.6
	bm.rim_tint = 0.2
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.11, 0.08, 0.05)
	wm.roughness = 0.95
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.4
	cyl.bottom_radius = 0.55
	cyl.height = 1.0
	cyl.radial_segments = 7
	cyl.rings = 1
	for i in N_STAKES:
		var pivot := Node3D.new()
		_vp.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = bone_mesh
		mi.material_override = bm
		mi.position = -_bone_c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		var fl := []
		for ey: Dictionary in eyes:
			var rr: float = ey.r
			var g := MeshInstance3D.new()
			var gq := QuadMesh.new()
			gq.size = Vector2.ONE * rr * 5.0
			g.mesh = gq
			g.material_override = SpecSkullFx._flame_mat(ca, cb, 1, 1.6, rng.randf() * 20.0, -1.0)
			g.position = (ey.deep as Vector3).lerp(ey.front, 0.5) - _bone_c
			pivot.add_child(g)
			fl.append(g)
			for j in 3:
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				var hgt := rr * (3.0 + rng.randf() * 1.2)
				qm.size = Vector2(hgt * 0.55, hgt)
				q.mesh = qm
				q.material_override = SpecSkullFx._flame_mat(ca, cb, 0, 0.95, rng.randf() * 20.0, rng.randf() * 10.0)
				q.position = (ey.deep as Vector3).lerp(ey.front, 0.35 + j * 0.12) + Vector3((rng.randf() - 0.5) * rr * 0.8, -rr * 0.5 + hgt * 0.5, 0) - _bone_c
				pivot.add_child(q)
				fl.append(q)
		for f: MeshInstance3D in fl: f.visible = false
		var lamp := OmniLight3D.new()
		lamp.light_energy = 0.0
		lamp.omni_range = 46.0
		lamp.omni_attenuation = 1.4
		_vp.add_child(lamp)
		var stake := MeshInstance3D.new()
		stake.mesh = cyl
		stake.material_override = wm
		_vp.add_child(stake)
		_stakes.append({on = false, yaw0 = 0.0, base = Vector2.ZERO, h = 40.0, s = S_SKULL, pivot = pivot, stake = stake, lamp = lamp, flames = fl, rank = i, tilt = 0.0, yaw = 0.0, pitch = 0.0, lit = false, bare = false, ru = 0.0, lu = 0.0})

func _t_pour() -> float: return T_IGNITE + T_STEP * float(_n - 2) + 0.25
func _t_out() -> float: return _t_pour() + 3.0
func _t_end() -> float: return _t_out() + 1.1

func _rise_of(i: int) -> float:
	if not _stakes[i].get("on", true): return 0.0
	var r0 := float(i) * 0.07
	if _f_t < _t_out() + 0.3:
		var u := clampf((_f_t - r0) / 0.7, 0.0, 1.0)
		return 1.0 + 2.4 * pow(u - 1.0, 3.0) + 1.4 * pow(u - 1.0, 2.0) if u > 0.0 else 0.0
	var v := 1.0 - clampf((_f_t - _t_out() - 0.3 - float(_n - 1 - i) * 0.05) / 0.5, 0.0, 1.0)
	return v * v

func _lit_of(st: Dictionary) -> float:
	if st.bare or not st.get("on", true): return 0.0
	var on := T_IGNITE + T_STEP * float(st.rank)
	var off := _t_out() - 0.3 + float(st.rank) * 0.03
	return smoothstep(on, on + 0.15, _f_t) * (1.0 - smoothstep(off, off + 0.2, _f_t))

func _stake_eyes(st: Dictionary) -> Array:
	var out := []
	var pv: Node3D = st.pivot
	for ey: Dictionary in eyes:
		var w := pv.transform * (_eye_base(ey) - _bone_c)
		out.append(Vector2(w.x, -w.y) - Vector2(VM, VM))
	return out

func _drive_fence(dt: float) -> void:
	if _f_t < 0.0:
		if _vrect and _vrect.visible:
			_vrect.visible = false
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var lw := size + Vector2(VM, VM) * 2.0
	var want := Vector2i(lw * 2.0)
	if _vp.size != want: _vp.size = want
	_vrect.position = -Vector2(VM, VM)
	_vrect.size = lw
	_vrect.visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam.size = lw.y
	_cam.position = Vector3(lw.x * 0.5, -lw.y * 0.5, 2000.0)
	var band := _band_y()
	var lit_n := 0.0
	for i in _stakes.size():
		var st: Dictionary = _stakes[i]
		st.base = Vector2((st.base as Vector2).x, band)
		var ru := _rise_of(i)
		var lu := _lit_of(st)
		st.ru = ru
		st.lu = lu
		lit_n += lu
		var base: Vector2 = st.base
		var s: float = st.s
		var top := base + Vector2(0, -float(st.h) * ru)
		var at := top + Vector2(0, -s * 0.38)
		var d := _e - at
		var to_yaw := lerpf(float(st.get("yaw0", 0.0)), clampf(d.x / 200.0, -0.8, 0.8), lu)
		var to_pitch := clampf(d.y / 300.0, -0.6, 0.6) * lu
		st.yaw = lerpf(float(st.yaw), to_yaw, minf(1.0, dt * 4.0))
		st.pitch = lerpf(float(st.pitch), to_pitch, minf(1.0, dt * 4.0))
		var k := s * _bone_k * (0.35 + 0.65 * ru)
		var bas := (Basis(Vector3.UP, float(st.yaw)) * Basis(Vector3.RIGHT, float(st.pitch)) * Basis(Vector3.BACK, float(st.tilt))).scaled(Vector3.ONE * k)
		var lp := at + Vector2(VM, VM)
		var pv: Node3D = st.pivot
		pv.transform = Transform3D(bas, Vector3(lp.x, -lp.y, 0.0))
		var jolt := (1.0 - smoothstep(0.0, 0.25, _f_t - T_IGNITE - T_STEP * float(st.rank))) * lu
		pv.position += Vector3(sin(_t * 60.0 + float(i)) * 1.0 * jolt, 0, 0)
		pv.visible = ru > 0.03 and not st.bare and st.get("on", true)
		var sk: MeshInstance3D = st.stake
		var ln := maxf(0.5, float(st.h) * ru + (0.0 if st.bare else s * 0.12))
		var bp := base + Vector2(VM, VM)
		sk.transform = Transform3D(Basis(Vector3.BACK, float(st.tilt) * 0.6) * Basis.IDENTITY.scaled(Vector3(2.4 + s * 0.03, ln, 2.4 + s * 0.03)), Vector3(bp.x, -bp.y + ln * 0.5, -60.0))
		sk.visible = ru > 0.03 and st.get("on", true)
		var lamp: OmniLight3D = st.lamp
		var eye := pv.transform * (((eyes[0].front as Vector3) + (eyes[eyes.size() - 1].front as Vector3)) * 0.5 - _bone_c)
		lamp.position = eye + Vector3(0, 0, s * 0.6)
		lamp.light_energy = 1.4 * lu * (0.8 + 0.2 * sin(_t * 23.0 + float(i)))
		# (the bone by firelight, not dyed the fire's colour: a green one made them glass)
		lamp.light_color = Color(1.0, 0.82, 0.6).lerp(ca.lerp(cb, 0.5 + 0.5 * sin(_t * 0.45)), 0.3)
		for f: MeshInstance3D in st.flames:
			f.visible = lu > 0.01
			f.scale = Vector3.ONE * (0.25 + 0.75 * lu)
		if lu > 0.0 and not st.lit:
			st.lit = true
			Sfx.play("yaga_kindle")
			Sfx.buzz(10)
			for q: Vector2 in _stake_eyes(st):
				for j in 6:
					_sparks.append({p = q, v = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40.0, 150.0), age = 0.0, life = rng.randf_range(0.3, 0.8)})
		# the stake rising out of the band: a breath of dust at its foot
		if ru > 0.02 and ru < 0.9 and rng.randf() < dt * 14.0:
			_puff(base + Vector2(rng.randf_range(-5.0, 5.0), -2.0), 0.6)
	_sun.light_energy = 0.3 + 0.5 * lit_n / float(_n - 1)
	_sun.light_color = Color(1.0, 0.85, 0.65)
	var tp := _t_pour()
	if _f_t >= tp and _f_t - dt < tp:
		for st: Dictionary in _stakes:
			if st.bare or not st.get("on", true): continue
			for q: Vector2 in _stake_eyes(st):
				_beams.append({a = q, b = _e, age = 0.0, life = 0.8, w = 5.0, grow = true})
	if _f_t >= tp + 0.4 and _f_t - dt < tp + 0.4:
		_flare = 1.6
		Sfx.play("yaga_blaze")
		Sfx.buzz(160)
		for j in 40:
			_sparks.append({p = _e, v = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(80.0, 360.0), age = 0.0, life = rng.randf_range(0.4, 1.1)})
	# its gaze sweeps over the panel and sets a word alight
	var s0 := tp + 0.8
	var s1 := s0 + 1.5
	_sweeping = _f_t >= s0 and _f_t <= s1
	if _sweeping:
		var u := (_f_t - s0) / (s1 - s0)
		var ee := u * u * (3.0 - 2.0 * u)
		_gaze_to = Vector2(lerpf(14.0, info.size.x - 14.0, ee), info.size.y * 0.38 + sin(ee * TAU) * 12.0)
		if _gaze_t < 0.0: _gaze_at = _gaze_to
		_gaze_t = 0.5
		_gaze_w = 1.0
		if not _swept and u > 0.5:
			_swept = true
			var ws := _words().filter(func(l: Label) -> bool: return not _words_st.has(l.get_instance_id()))
			if not ws.is_empty():
				var best: Label = ws[0]
				for l: Label in ws:
					if _panel_rect(l).get_center().distance_to(_gaze_to) < _panel_rect(best).get_center().distance_to(_gaze_to): best = l
				_ignite(best)
	if _f_t > _t_end():
		_f_t = -1.0
		_sweeping = false

# ------------------------------------------------------------------ the frame

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card) or not is_instance_valid(host):
		queue_free()
		return
	dt = minf(dt, 0.05)
	_t += dt
	position = Vector2.ZERO
	size = card.size
	for r: Control in [_dark, _light, _fire_r, _gaze_r, _fx, _smoke]:
		r.position = Vector2.ZERO
		r.size = size
	_under.position = Vector2.ZERO
	_under.size = info.size
	_scorch.position = Vector2.ZERO
	_scorch.size = info.size
	var ir := Rect2(_to_card(Vector2.ZERO), info.size)
	_shadow.position = ir.position
	_shadow.size = ir.size
	var shown := view.is_visible_in_tree()
	# (in step with the flames in its sockets: shaders/skull_flame.gdshader, shift 0.45 on the engine's time)
	var ph := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * 0.45)
	_fcol = Vector3(ca.r, ca.g, ca.b).lerp(Vector3(cb.r, cb.g, cb.b), ph)
	_fcol2 = Vector3(ca.r, ca.g, ca.b).lerp(Vector3(cb.r, cb.g, cb.b), 1.0 - ph)
	_lantern()
	if shown and _f_t < 0.0:
		_next -= dt
		if _next <= 0.0: _fence()
	if shown and _burn_every > 0.0:
		_burn_in -= dt
		if _burn_in <= 0.0:
			_burn_in = _burn_every
			var ws := _words()
			if not ws.is_empty():
				var l: Label = ws[rng.randi() % ws.size()]
				_gaze(_panel_rect(l).get_center())
				get_tree().create_timer(1.6).timeout.connect(_release)
	if _f_t >= 0.0: _f_t += dt
	_drive_fence(dt)
	_flare = move_toward(_flare, 0.0, dt * 1.1)
	for f: Array in _flickers:
		if is_instance_valid(f[0]): (f[0] as SpecSkullFx.Flicker).base = float(f[1]) * (1.0 + 2.2 * _flare)
	for f: Array in _flames: (f[0] as ShaderMaterial).set_shader_parameter("power", float(f[1]) * (1.0 + 1.1 * _flare))
	var fl := _flick()
	# the fire trembles: where its light comes from, a little this way and that — every shadow with it
	_jit_in -= dt
	if _jit_in <= 0.0:
		_jit_in = rng.randf_range(0.04, 0.11)
		_jit_to = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * (2.5 + 9.0 * _flare)
	_jit = _jit.lerp(_jit_to, minf(1.0, dt * 18.0))
	var el := _e + _jit
	# the gaze: narrowing onto the spot, following the burning word along
	if _gaze_t >= 0.0:
		_gaze_t += dt
		_gaze_at = _gaze_at.lerp(_gaze_to, minf(1.0, dt * 7.0))
		var burning := false
		for w: Dictionary in _words_st.values():
			if int(w.st) < 2: burning = true
		if not _press and not burning and not _sweeping: _gaze_w = move_toward(_gaze_w, 0.0, dt * 2.5)
		if _gaze_w <= 0.0: _gaze_t = -1.0
		if _press:
			_buzz -= dt
			if _buzz <= 0.0:
				_buzz = 0.2
				Sfx.buzz(12)
			_step_in -= dt
			if _step_in <= 0.0:
				_step_in = BURN_STEP
				var nw := _next_word()
				if nw: _ignite(nw)
	_drive_words(dt)
	_gather_fires()
	# the light, the night, the shadows
	var spots: Array[Vector4] = []
	var fire_all := 0.0
	var fire_at := Vector2.ZERO
	var fire_best := 0.0
	for f: Vector4 in _fires:
		if f.w <= 0.02: continue
		fire_all += f.w * clampf(f.z / 60.0, 0.3, 1.0)
		# (the fire lights the panel round it: the night gives way there, and nowhere else)
		if spots.size() < 6: spots.append(Vector4(f.x, f.y - 12.0, f.z * 0.6 + 46.0, 1.3 * f.w))
		if f.w * f.z > fire_best:
			fire_best = f.w * f.z
			fire_at = Vector2(f.x, f.y - 10.0)
	if _gaze_t >= 0.0:
		var gc := _to_card(_gaze_at)
		spots.append(Vector4(gc.x, gc.y, 22.0, 0.9 * _gaze_w * smoothstep(0.0, 0.4, _gaze_t)))
	while spots.size() > 8: spots.pop_back()
	var n := spots.size()
	while spots.size() < 8: spots.append(Vector4.ZERO)
	var win: Rect2 = get_global_transform().affine_inverse() * view.get_global_rect()
	# (the window goes on under the panel's top: there the night must be the panel's, not the window's lighter one —
	# a light strip was left over the panel)
	win.size.y = maxf(0.0, minf(win.end.y, ir.position.y) - win.position.y)
	var col := _fcol
	for r: ColorRect in [_shadow, _dark, _light]:
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", size)
		m.set_shader_parameter("e", el)
		m.set_shader_parameter("aim", _aim)
		m.set_shader_parameter("cos_h", _cos_h)
		m.set_shader_parameter("on", _on)
		m.set_shader_parameter("reach", size.y * REACH * lerpf(1.5, 1.0, smoothstep(0.7, -0.8, _cos_h)))
		m.set_shader_parameter("flick", fl)
		m.set_shader_parameter("flare", _flare)
		m.set_shader_parameter("win", Vector4(win.position.x, win.position.y, win.size.x, win.size.y))
		m.set_shader_parameter("card_r", Reveal.CARD_R)
		m.set_shader_parameter("spots", spots)
		m.set_shader_parameter("nspots", n)
		m.set_shader_parameter("col", col)
		m.set_shader_parameter("ember", _fcol)
	var sm := _shadow.material as ShaderMaterial
	sm.set_shader_parameter("org", ir.position)
	sm.set_shader_parameter("area", ir.size)
	sm.set_shader_parameter("len", (130.0 + 60.0 * fl) * (1.0 + 0.8 * _flare))
	# (and while it burns, the rest of the card goes darker still: fire and shadow)
	(_dark.material as ShaderMaterial).set_shader_parameter("dark", minf(0.93, DARK * (1.0 - 0.3 * minf(1.0, _flare)) + 0.14 * minf(1.0, fire_all)))
	sm.set_shader_parameter("fire_at", fire_at)
	sm.set_shader_parameter("fire_k", minf(1.0, fire_best / 60.0))
	var fm := _fire_r.material as ShaderMaterial
	var fs: Array[Vector4] = _fires.duplicate()
	var fn := fs.size()
	while fs.size() < 12: fs.append(Vector4.ZERO)
	fm.set_shader_parameter("card", size)
	fm.set_shader_parameter("src", fs)
	fm.set_shader_parameter("ns", fn)
	fm.set_shader_parameter("now", _t)
	fm.set_shader_parameter("col_a", _fcol)
	fm.set_shader_parameter("col_b", _fcol2)
	_fire_r.visible = fn > 0
	_drive_gaze_fx(dt, el, col)
	_drive_scorch(dt)
	# beams, sparks, ash, smoke
	for b: Dictionary in _beams: b.age = float(b.age) + dt
	_beams = _beams.filter(func(b: Dictionary) -> bool: return float(b.age) < float(b.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) * (1.0 - 2.2 * dt) + Vector2(0, -30.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	for q: Dictionary in _ash:
		q.age = float(q.age) + dt
		if q.to != null:
			# (flying home: from below up into its place in the word)
			var u := clampf(float(q.age) / float(q.life), 0.0, 1.0)
			q.p = (q.p as Vector2).lerp(q.to, minf(1.0, dt * (2.0 + 14.0 * u * u)))
		else:
			q.v = (q.v as Vector2) * (1.0 - 1.2 * dt) + Vector2(sin(_t * 2.5 + (q.p as Vector2).y * 0.07) * 24.0, 70.0 if q.fall else -20.0) * dt
			q.p = (q.p as Vector2) + (q.v as Vector2) * dt
	_ash = _ash.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	if _ash.size() > 500: _ash = _ash.slice(_ash.size() - 500)
	for q: Dictionary in _puffs:
		q.age = float(q.age) + dt
		q.p = (q.p as Vector2) + (q.v as Vector2) * dt
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	_under.queue_redraw()
	_fx.queue_redraw()
	_smoke.queue_redraw()

# ------------------------------------------------------------------ drawing

## under the words: soot where a word burnt away; the fence's long shadows over the panel
func _draw_under() -> void:
	if _f_t < 0.0: return
	var el := _to_info(_e + _jit)
	var fl := _flick()
	for st: Dictionary in _stakes:
		var ru: float = st.ru
		if ru < 0.03: continue
		var b := _to_info(st.base)
		var d := b - el
		if d.y < 4.0: d.y = 4.0
		d = d.normalized()
		var perp := d.orthogonal()
		var L := (70.0 + float(st.h) * 2.2) * ru * (0.85 + 0.3 * fl) * (1.0 + 0.6 * _flare)
		var a0 := 0.62 * _on + 0.2
		var pts := PackedVector2Array([b + perp * 2.6, b - perp * 2.6, b + d * L - perp * 5.5, b + d * L + perp * 5.5])
		_under.draw_polygon(pts, PackedColorArray([Color(0, 0, 0, a0), Color(0, 0, 0, a0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		if not st.bare:
			var hc := b + d * L * 0.82
			var s: float = float(st.s) * 0.5 * ru * (1.0 + 0.5 * L / 200.0)
			_under.draw_set_transform(hc, d.angle() - PI * 0.5, Vector2(1.0, 1.5))
			_under.draw_circle(Vector2.ZERO, s, Color(0, 0, 0, a0 * 0.45))
			_under.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fx() -> void:
	var col := Color(_fcol.x, _fcol.y, _fcol.z)
	var el := _e + _jit
	for b: Dictionary in _beams:
		var a: Vector2 = b.a
		var to: Vector2 = b.b
		var u := float(b.age) / float(b.life)
		var k := (1.0 - u) * (1.0 - u)
		if b.get("grow", false): to = a.lerp(to, smoothstep(0.0, 0.4, u))
		var d := to - a
		if d.length() < 1.0: continue
		var nn := d.normalized().orthogonal()
		var w: float = b.w
		_fx.draw_polygon(PackedVector2Array([a + nn * w, to + nn * 1.0, to - nn * 1.0, a - nn * w]),
			PackedColorArray([Color(col, 0.0), Color(col, 0.6 * k), Color(col, 0.6 * k), Color(col, 0.0)]))
	for s: Dictionary in _sparks:
		var u := float(s.age) / float(s.life)
		var a := 1.0 - u
		_fx.draw_circle(s.p, 2.4 * a + 0.5, Color(col, 0.45 * a))
		_fx.draw_circle(s.p, 1.0, Color(1.0, 0.95, 0.75, 0.9 * a))
	for q: Dictionary in _ash:
		if q.hot:
			var u := float(q.age) / float(q.life)
			var g := (1.0 - u) * (1.0 - u) if q.to == null else u
			_fx.draw_circle(q.p, float(q.sz) * 0.7, Color(1.0, 0.45, 0.1, 0.75 * g))

func _draw_smoke() -> void:
	for q: Dictionary in _puffs:
		var u := float(q.age) / float(q.life)
		var s: float = float(q.sz) * (0.6 + 1.0 * u)
		_smoke.draw_texture_rect(FxLayer.puff(), Rect2((q.p as Vector2) - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(0.3, 0.28, 0.27, 0.35 * smoothstep(0.0, 0.15, u) * (1.0 - u)))
	for q: Dictionary in _ash:
		var u := float(q.age) / float(q.life)
		var sz: float = q.sz
		var a := 0.9 * (1.0 - u) if q.to == null else 0.9 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.85, 1.0, u))
		_smoke.draw_rect(Rect2((q.p as Vector2) - Vector2(sz, sz * 0.7) * 0.5, Vector2(sz, sz * 0.7)), Color(0.16, 0.15, 0.14, a * 0.7))

## the gaze to its shader: from the two sockets to where it falls
func _drive_gaze_fx(_dt: float, el: Vector2, col: Vector3) -> void:
	var m := _gaze_r.material as ShaderMaterial
	var on := _gaze_t >= 0.0 and _gaze_w > 0.0
	_gaze_r.visible = on
	if not on: return
	var d := (_aim.orthogonal() if _aim.length() > 0.1 else Vector2.RIGHT) * 5.0
	var ep: Array = []
	for ey: Dictionary in eyes: ep.append(_proj(host.global_transform * _eye_base(ey)) + _jit)
	if ep.size() < 2: ep = [el - d, el + d]
	m.set_shader_parameter("card", size)
	m.set_shader_parameter("e1", ep[0])
	m.set_shader_parameter("e2", ep[1])
	m.set_shader_parameter("to", _to_card(_gaze_at))
	m.set_shader_parameter("focus", smoothstep(0.0, 0.45, _gaze_t))
	m.set_shader_parameter("k", _gaze_w)
	m.set_shader_parameter("now", _t)
	m.set_shader_parameter("col", _fcol)

## what burnt: the words' charred patches and the track the gaze's point left, to the scorch's shader
func _drive_scorch(dt: float) -> void:
	# the track: a point where the gaze's white-hot point has moved on a little, while it is narrowed
	var live := _gaze_t > 0.35 and _gaze_w > 0.5
	if live:
		_trail_idle = 0.0
		if _trail.is_empty() or (_trail[_trail.size() - 1].p as Vector2).distance_to(_gaze_at) > 2.5:
			_trail.append({p = _gaze_at, s = 0.0, hot = 1.0})
			if _trail.size() > 48: _trail.pop_front()
	else:
		_trail_idle += dt
	for q: Dictionary in _trail:
		q.hot = float(q.hot) * exp(-dt * 0.4)
		if _trail_idle > MEND_AFTER + 0.3: q.s = maxf(0.0, float(q.s) - dt / T_MEND)
		elif live: q.s = minf(1.0, float(q.s) + dt * 2.5)
	_trail = _trail.filter(func(q: Dictionary) -> bool: return float(q.s) > 0.0 or float(q.hot) > 0.5)
	var rects: Array[Vector4] = []
	var rk: Array[Vector2] = []
	for w: Dictionary in _words_st.values():
		if rects.size() >= 8: break
		var r: Rect2 = w.rect
		var st := int(w.st)
		var t: float = w.t
		var ch := 0.0
		var hot := 0.0
		match st:
			0:
				ch = 0.25 * clampf(t / T_HEAT, 0.0, 1.0)
				hot = ch
			1:
				ch = 0.25 + 0.75 * clampf(t / T_CRUMBLE, 0.0, 1.0)
				hot = 1.0
			2:
				ch = 1.0
				hot = 1.0 if t < FIRE_HOLD else exp(-(t - FIRE_HOLD) * 0.6)
			3:
				ch = 1.0 - clampf(t / T_MEND, 0.0, 1.0)
				hot = 0.0
		rects.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		rk.append(Vector2(ch, hot))
	var nr := rects.size()
	while rects.size() < 8:
		rects.append(Vector4.ZERO)
		rk.append(Vector2.ZERO)
	var tr: Array[Vector4] = []
	var th := PackedFloat32Array()
	for q: Dictionary in _trail:
		tr.append(Vector4((q.p as Vector2).x, (q.p as Vector2).y, 2.6, float(q.s)))
		th.append(float(q.hot))
	var nt := tr.size()
	while tr.size() < 48:
		tr.append(Vector4.ZERO)
		th.append(0.0)
	var m := _scorch.material as ShaderMaterial
	m.set_shader_parameter("area", info.size)
	m.set_shader_parameter("rects", rects)
	m.set_shader_parameter("rk", rk)
	m.set_shader_parameter("nr", nr)
	m.set_shader_parameter("trail", tr)
	m.set_shader_parameter("th", th)
	m.set_shader_parameter("nt", nt)
	m.set_shader_parameter("now", _t)
	m.set_shader_parameter("ember", _fcol)
	_scorch.visible = nr > 0 or nt > 0

## the fires this frame: over every burning word a wall of flame (rising as it heats, full as it crumbles, dying
## down after), and lower flames along the hot part of the gaze's track
func _gather_fires() -> void:
	_fires.clear()
	for w: Dictionary in _words_st.values():
		var r: Rect2 = w.rect
		var t: float = w.t
		var k := 0.0
		match int(w.st):
			0: k = 0.35 + 0.55 * clampf(t / T_HEAT, 0.0, 1.0)
			1: k = 1.0
			2: k = 1.0 if t < FIRE_HOLD else exp(-(t - FIRE_HOLD) * 3.0 / FIRE_OUT)
		if k < 0.03: continue
		# (it gusts, and now and then flares up)
		w.burst = float(w.burst) * exp(-get_process_delta_time() * 2.5)
		if rng.randf() < get_process_delta_time() * 0.6 * k: w.burst = 0.6 + rng.randf() * 0.5
		k *= 0.8 + 0.3 * sin(_t * 3.1 + float(w.gust)) * sin(_t * 1.7 + float(w.gust) * 2.0) + float(w.burst)
		# sparks going up off it
		var cw: float = r.size.x
		var nsp := get_process_delta_time() * 10.0 * k * clampf(cw / 60.0, 0.5, 2.0)
		if rng.randf() < fmod(nsp, 1.0) or nsp >= 1.0:
			for j in maxi(1, int(nsp)):
				var fp := _to_card(Vector2(r.position.x + rng.randf() * cw, r.end.y - rng.randf() * 14.0))
				_sparks.append({p = fp, v = Vector2(rng.randf_range(-25.0, 25.0), -rng.randf_range(70.0, 170.0)), age = 0.0, life = rng.randf_range(0.6, 1.4)})
		var foot := _to_card(Vector2(r.get_center().x, r.end.y + 2.0))
		_fires.append(Vector4(foot.x, foot.y, r.size.x + 10.0, k))
		if _fires.size() >= 7: break
	var n := 0
	for i in range(_trail.size() - 1, -1, -3):
		var q: Dictionary = _trail[i]
		var hot: float = q.hot
		if hot < 0.15: continue
		var c := _to_card(q.p)
		_fires.append(Vector4(c.x, c.y + 2.0, 14.0, hot * 0.6))
		n += 1
		if n >= 5 or _fires.size() >= 12: break

## the word a fire catches next: the nearest one still whole, its edge within reach of this one's
func _neighbour(r: Rect2) -> Label:
	var best: Label = null
	var bd := 70.0
	for l: Label in _words():
		if _words_st.has(l.get_instance_id()): continue
		var o := _panel_rect(l)
		var gap := Vector2(maxf(0.0, maxf(o.position.x - r.end.x, r.position.x - o.end.x)), maxf(0.0, maxf(o.position.y - r.end.y, r.position.y - o.end.y)))
		var d := gap.length()
		if d < bd:
			bd = d
			best = l
	return best
