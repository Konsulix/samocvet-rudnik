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
const SPREAD := 7              # how many times a fire jumps on by itself, a gaze (to a word, a line of brass, a button, the rim)
const FUSE_HOLD := 1.8          # a fuse: how long the line burns behind its front
const FUSE_SPEED := Vector2(55.0, 95.0)
const T_MEND := 0.9
const BURN_STEP := 0.75        # held: the next word after this long
const MEND_AFTER := 2.6
const LAUGH_T := 1.3          # (9.12) before its gaze, after a pause: it laughs, its jaw clacking, spins round once, and looks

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
var _fires2: Array[Vector4] = []  # and each one's own: how tall, how fast its tongues, its own pattern
var _trail_id := 0
var _foci: Array = []          # fires not on a word: {kind ("fuse": burning along a line; "torch": one tall tongue), pts, cum, front, speed, t, hold, hk, tk, w, at, done}
var _used := {}                # what has caught already this gaze (a line under a word, a button, the rim)
var _trail: Array = []         # the track the gaze's point burnt: {p (panel), s, hot}
var _trail_idle := 0.0
var _fx: Control
var _smoke: Control
var _t := 0.0
var _next := FIRST
var _every := Vector2.ZERO
var _burn_every := 0.0
var _burn_in := 0.0
var _burn_n := -1              # (a test key: so many presses, then no more)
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
var _fclip: Control            # (in the stone's window, under the info panel: the stakes come up from behind the panel itself, and go back down behind it)
var _cam: Camera3D
var _sun: DirectionalLight3D
var _stakes: Array = []
var _bare := 3
var _n := 7                    # the stakes this time
var _bone_c := Vector3.ZERO
var _bone_k := 1.0
var _swept := false
var _sweeping := false
var _jaw: Array = []           # its jaw and the teeth in it, and where they were: [MeshInstance3D, Transform3D]
var _hinge := Vector3.ZERO     # (in their parent's space)
var _laugh_t := -1.0
var _clack_t := -1.0
var _last_gaze := -100.0
var _pending := false
var _pending_at := Vector2.ZERO
var _pending_up := false
var _spun := 0.0
var _laugh_spin := true       # (this laugh ends in a turn round: the first, and about one in three after)
var _laugh_end := LAUGH_T
var _laughs := 0
const ARM_T := 0.14           # (10.12) a press held this still this long is a look, not a swipe
const ARM_MOVE := 12.0
var _arm_t := -1.0
var _arm_at := Vector2.ZERO
var _take := -1               # (10.12) which recorded laugh this is: its loudness, frame by frame, works the jaw
static var _env: Array = []   # the takes' loudness, 30 a second (assets/audio/amb/yaga/laugh_env.json)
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
	# (11.12) the witch's fire (with the candle): the candles stand on the ribbon over the panel — the fence comes in
	# from the window's frame instead, its stakes pointing in at the skull
	cy.frame_fence = String(p.get_meta("pair", "")) == "witch"
	var cols: Array = h.get_meta("yaga_cols", [Color.GREEN, Color.ORANGE])
	cy.ca = cols[0]
	cy.cb = cols[1]
	var geo: Variant = h.get_meta("yaga_bone") if h.has_meta("yaga_bone") else null
	for n in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if geo != null and mi.has_meta("geo") and mi.get_meta("geo") == geo and mi.mesh: cy.bone_mesh = mi.mesh
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == SpecSkullFx.FLAME:
			# (11.12: a candle's flame on the same skull — the witch's fire — has no power of its own: not hers)
			var pw: Variant = (mi.material_override as ShaderMaterial).get_shader_parameter("power")
			if pw != null: cy._flames.append([mi.material_override, float(pw)])
	if cy.bone_mesh == null and geo is Geo: cy.bone_mesh = (geo as Geo).to_mesh()
	var jaw: Array = h.get_meta("yaga_jaw", [])
	var box := AABB()
	for j: Variant in jaw:
		if j is MeshInstance3D and is_instance_valid(j) and (j as MeshInstance3D).mesh:
			var mi := j as MeshInstance3D
			cy._jaw.append([mi, mi.transform])
			# (14.12: only the bone of the jaw sets its hinge — crystal teeth sticking up off it would lift it)
			if cy._jaw.size() > 2: continue
			var b := mi.transform * mi.mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	if not cy._jaw.is_empty():
		# (the hinge: high at the back of the jaw)
		cy._hinge = Vector3(box.get_center().x, box.end.y - box.size.y * 0.1, box.position.z + box.size.z * 0.15)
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
		if ar.begins_with("yaga_burn_n="): _burn_n = int(ar.get_slice("=", 1))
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
	# (12.12: the panel is a container — when it lays its children out it puts these inside its margins, a strip of
	# its slate left at each side until the next frame; they go back over the whole panel right after it)
	if info is Container: (info as Container).sort_children.connect(func() -> void:
		for n: Control in [_under, _scorch]:
			if is_instance_valid(n) and is_instance_valid(info):
				n.position = Vector2.ZERO
				n.size = info.size)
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
	_set_jaw(0.0)
	if is_instance_valid(view) and is_instance_valid(view.live): view.live.rotation.z = 0.0
	if is_instance_valid(_under): _under.queue_free()
	if is_instance_valid(_scorch): _scorch.queue_free()
	if is_instance_valid(_fclip): _fclip.queue_free()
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
	elif ev is InputEventScreenDrag or ev is InputEventMouseMotion:
		# (10.12: a swipe across the panel — to the next stone of the pile — is not a look: a finger that moves off
		# before the gaze has begun lets it be)
		if _arm_t >= 0.0:
			var mp: Vector2 = (ev as InputEventScreenDrag).position if ev is InputEventScreenDrag else (ev as InputEventMouseMotion).position
			if mp.distance_to(_arm_at) > ARM_MOVE: _arm_t = -1.0
		return
	else: return
	if not down:
		# a tap let go before the gaze began: it looks now (and the finger is already up)
		if _arm_t >= 0.0 and pos.distance_to(_arm_at) <= ARM_MOVE:
			_arm_t = -1.0
			_gaze(info.get_global_transform().affine_inverse() * _arm_at)
		_arm_t = -1.0
		_release()
		return
	if not info.get_global_rect().has_point(pos) or _on_button(pos): return
	# (10.12) not at once: a moment's wait, to tell a press from a swipe through the pile
	if _arm_t < 0.0:
		_arm_t = 0.0
		_arm_at = pos

## the press held still a moment: now it looks
func _arm_tick(dt: float) -> void:
	if _arm_t < 0.0: return
	_arm_t += dt
	if _arm_t >= ARM_T:
		_arm_t = -1.0
		_gaze(info.get_global_transform().affine_inverse() * _arm_at)

## the gaze falls on `ip` and narrows onto it; the word there (or the nearest) is set alight
func _gaze(ip: Vector2) -> void:
	_press = true
	if _laugh_t >= 0.0:
		_pending_at = ip
		_pending_up = false
		return
	# (9.12: «on a tap there is no laugh» — it laughed only after 4 s of not looking and never while the fence stood)
	# whenever its gaze is not on the panel already: first it laughs, spins round, and then looks
	if (_gaze_t < 0.0 or _gaze_w < 0.6) and not _sweeping:
		_laugh_t = 0.0
		_spun = 0.0
		# (9.12: a turn every time would wear thin, and keep the gaze waiting: a laugh always, a turn now and then)
		_laugh_spin = _laughs == 0 or rng.randf() < 0.34
		# (10.12: a crone's laugh, one of a few recorded takes, not the last one again; it lasts as the take does)
		var envs := _laugh_env()
		var tk := rng.randi_range(0, maxi(envs.size() - 1, 0))
		if envs.size() > 1 and tk == _take: tk = (tk + 1) % envs.size()
		_take = tk
		_laugh_end = float((envs[tk] as Array).size()) / 30.0 if not envs.is_empty() else (LAUGH_T if _laugh_spin else 0.8)
		_laughs += 1
		_pending = true
		_pending_at = ip
		_pending_up = false
		Sfx.play("yaga_laugh", _take)
		Sfx.buzz(40)
		return
	_clack_t = 0.0
	Sfx.play("yaga_clack")
	_gaze_now(ip)

func _gaze_now(ip: Vector2) -> void:
	_press = true
	_last_gaze = _t
	_gaze_to = ip
	if _gaze_t < 0.0 or _gaze_w < 0.2: _gaze_at = ip
	_gaze_t = 0.0
	_gaze_w = 1.0
	_step_in = BURN_STEP
	_mend_in = -1.0
	_spread_left = SPREAD
	_used.clear()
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
	if _pending: _pending_up = true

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
	_words_st[l.get_instance_id()] = {l = l, prev = l.material, mat = m, st = 0, t = 0.0, rect = _panel_rect(l), spread_at = rng.randf_range(0.6, 1.8), spreads = 0, burst = 0.0, gust = rng.randf() * 10.0, hk = rng.randf_range(0.7, 1.5), tk = rng.randf_range(0.7, 1.4)}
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
				if int(w.spreads) < 2 and float(w.t) > float(w.spread_at) and _spread_left > 0:
					w.spreads = int(w.spreads) + 1
					w.spread_at = float(w.t) + rng.randf_range(0.9, 2.0)
					_spread_from((w.rect as Rect2).get_center(), w.rect)
			3:
				var u := float(w.t) / T_MEND
				m.set_shader_parameter("crumble", 1.0 - clampf(u, 0.0, 1.0))
				m.set_shader_parameter("heat", 0.7 * (1.0 - clampf(u, 0.0, 1.0)))
				if u >= 1.0:
					_unburn(id)
					continue
		m.set_shader_parameter("now", _t)
	if not _foci.is_empty(): busy = true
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
					_ash.append({p = to + Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(20.0, 70.0)), v = Vector2.ZERO, age = 0.0, life = T_MEND + 0.12 * k, sz = rng.randf_range(0.8, 1.7), hot = false, to = to, fall = false, prev = to})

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
	# (9.12, a dozen skulls checked: two skulls of the fence could sit one in the other) sizes first, then the stakes
	# pushed apart till no two skulls touch; where the row has no room for them, they are all made smaller
	var ss: Array[float] = []
	for i in _n:
		var big := rng.randf()
		ss.append(lerpf(26.0, 46.0, big * big))
	var need := 0.0
	for i in range(1, _n): need += (ss[i - 1] + ss[i]) * 0.47
	if need > w - 28.0:
		for i in _n: ss[i] *= (w - 28.0) / need
	for _pass in 4:
		for i in range(1, _n):
			var gap := (ss[i - 1] + ss[i]) * 0.47
			if xs[i] - xs[i - 1] < gap:
				var push := (gap - (xs[i] - xs[i - 1])) * 0.5
				xs[i - 1] -= push
				xs[i] += push
		var lo := 14.0 + ss[0] * 0.45 - xs[0]
		if lo > 0.0: for i in _n: xs[i] += lo
		var hi := xs[_n - 1] - (w - 14.0 - ss[_n - 1] * 0.45)
		if hi > 0.0: for i in _n: xs[i] -= hi
	for i in N_STAKES:
		var st: Dictionary = _stakes[i]
		st.on = i < _n
		if not st.on:
			st.ru = 0.0
			continue
		st.base = Vector2(clampf(xs[i], 14.0, w - 14.0), band)
		st.s = ss[i]
		st.h = rng.randf_range(24.0, 70.0) + (10.0 if i == _bare else 0.0)
		st.tilt = rng.randf_range(-0.2, 0.2)
		# (at first each looks its own way: they turn to the skull as their eyes kindle)
		st.yaw0 = rng.randf_range(-0.6, 0.6)
		st.yaw = float(st.yaw0)
		st.pitch = 0.0
		st.lit = false
		st.bare = i == _bare
		st.rank = ranks.find(i)
		st.dir = Vector2.UP
	if frame_fence: _frame_layout()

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
	env.ambient_light_energy = 0.9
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
	_fclip = Control.new()
	_fclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fclip.clip_contents = true
	view.add_child(_fclip)
	view.move_child(_fclip, view._img.get_index() + 1)
	_fclip.add_child(_vrect)
	var ab := bone_mesh.get_aabb()
	_bone_c = ab.get_center()
	_bone_k = 1.0 / maxf(0.001, maxf(ab.size.x, ab.size.y))
	var bm := StandardMaterial3D.new()
	# (9.12: they came out near black balls under the card's night) paler bone, a stronger rim, a little of its own light
	bm.albedo_color = Color(0.7, 0.64, 0.53)
	bm.roughness = 0.8
	bm.rim_enabled = true
	bm.rim = 1.0
	bm.rim_tint = 0.35
	bm.emission_enabled = true
	bm.emission = Color(0.16, 0.13, 0.1)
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

func _t_pour() -> float: return T_IGNITE + T_STEP * float(_n - (1 if frame_fence else 2)) + 0.25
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
	_fclip.position = Vector2.ZERO
	_fclip.size = view.size
	_vrect.position = (view.get_global_transform().affine_inverse() * get_global_transform()) * (-Vector2(VM, VM))
	_vrect.size = lw
	_vrect.visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam.size = lw.y
	_cam.position = Vector3(lw.x * 0.5, -lw.y * 0.5, 2000.0)
	var band := _band_y()
	var lit_n := 0.0
	for i in _stakes.size():
		var st: Dictionary = _stakes[i]
		if not frame_fence: st.base = Vector2((st.base as Vector2).x, band)
		var dir: Vector2 = st.get("dir", Vector2.UP)
		var ru := _rise_of(i)
		var lu := _lit_of(st)
		st.ru = ru
		st.lu = lu
		lit_n += lu
		var base: Vector2 = st.base
		var s: float = st.s
		# (the whole stake, its skull on it, pushed up out from behind the band — not grown, not shrunk)
		var sink := (1.0 - ru) * (float(st.h) + s * 0.9)
		var top := base + dir * (float(st.h) - sink)
		var at := top + dir * s * 0.38
		var d := _e - at
		var to_yaw := lerpf(float(st.get("yaw0", 0.0)), clampf(d.x / 200.0, -0.8, 0.8), lu)
		var to_pitch := clampf(d.y / 300.0, -0.6, 0.6) * lu
		st.yaw = lerpf(float(st.yaw), to_yaw, minf(1.0, dt * 4.0))
		st.pitch = lerpf(float(st.pitch), to_pitch, minf(1.0, dt * 4.0))
		var k := s * _bone_k
		var bas := (Basis(Vector3.UP, float(st.yaw)) * Basis(Vector3.RIGHT, float(st.pitch)) * Basis(Vector3.BACK, float(st.tilt))).scaled(Vector3.ONE * k)
		var lp := at + Vector2(VM, VM)
		var pv: Node3D = st.pivot
		pv.transform = Transform3D(bas, Vector3(lp.x, -lp.y, 0.0))
		var jolt := (1.0 - smoothstep(0.0, 0.25, _f_t - T_IGNITE - T_STEP * float(st.rank))) * lu
		pv.position += Vector3(sin(_t * 60.0 + float(i)) * 1.0 * jolt, 0, 0)
		pv.visible = ru > 0.03 and not st.bare and st.get("on", true)
		var sk: MeshInstance3D = st.stake
		var ln := float(st.h) + (0.0 if st.bare else s * 0.12) + 30.0
		# (the bare stake is under the skull: drawn over the stone's picture, it ran up through its jaw — it stops short)
		var bare_ok := true
		if st.bare:
			var room := base.y - _skull_low() - 8.0
			bare_ok = room > 6.0
			ln = minf(ln, maxf(0.0, room) + 30.0 - sink)
		# (its foot behind the edge it comes out of; along `dir`, up for the band's, inward for the frame's)
		var foot := base - dir * (sink + 30.0) + Vector2(VM, VM)
		var mid := foot + dir * ln * 0.5
		var ang := atan2(-dir.x, -dir.y) + float(st.tilt) * 0.6
		sk.transform = Transform3D(Basis(Vector3.BACK, ang) * Basis.IDENTITY.scaled(Vector3(2.4 + s * 0.03, ln, 2.4 + s * 0.03)), Vector3(mid.x, -mid.y, -60.0))
		sk.visible = ru > 0.03 and st.get("on", true) and bare_ok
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
			_puff(base + dir.orthogonal() * rng.randf_range(-5.0, 5.0) + dir * 2.0, 0.6)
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
				_spread_left = 5
				_used.clear()
				_ignite(best)
	if _f_t > _t_end():
		_f_t = -1.0
		_sweeping = false

# ------------------------------------------------------------------ the frame

func _process(dt: float) -> void:
	var us := Time.get_ticks_usec()
	_frame(dt)
	if _bench_on: _bench(dt, (Time.get_ticks_usec() - us) / 1000.0)

func _frame(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card) or not is_instance_valid(host):
		queue_free()
		return
	_arm_tick(dt)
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
	_drive_laugh(dt)
	# (in step with the flames in its sockets: shaders/skull_flame.gdshader, shift 0.45 on the engine's time)
	var ph := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * 0.45)
	_fcol = Vector3(ca.r, ca.g, ca.b).lerp(Vector3(cb.r, cb.g, cb.b), ph)
	_fcol2 = Vector3(ca.r, ca.g, ca.b).lerp(Vector3(cb.r, cb.g, cb.b), 1.0 - ph)
	_lantern()
	if shown and _f_t < 0.0:
		_next -= dt
		if _next <= 0.0: _fence()
	if shown and _burn_every > 0.0 and _burn_n != 0:
		_burn_in -= dt
		if _burn_in <= 0.0:
			_burn_in = _burn_every
			var ws := _words()
			if not ws.is_empty():
				var l: Label = ws[rng.randi() % ws.size()]
				_gaze(_panel_rect(l).get_center())
				get_tree().create_timer(1.6).timeout.connect(_release)
				if _burn_n > 0: _burn_n -= 1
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
		if not _press and not _sweeping and _gaze_t > 0.9: _gaze_w = move_toward(_gaze_w, 0.0, dt * 2.5)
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
	_drive_foci(dt)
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
	# (11.12, the witch's fire — a pair of legends with the candle: CardCandle) the candles' flames are lights in her
	# night too; and she tells them her fire's colour and where her gaze falls (it lights the wicks)
	for w: Vector4 in card.get_meta("witch_spots", []):
		if spots.size() < 16: spots.append(w)
	card.set_meta("yaga_col", Color(_fcol.x, _fcol.y, _fcol.z))
	var gzc := _to_card(_gaze_at)
	card.set_meta("yaga_gaze", Vector3(gzc.x, gzc.y, _gaze_w * smoothstep(0.0, 0.4, _gaze_t) if _gaze_t >= 0.0 else 0.0))
	card.set_meta("yaga_eyes", _e)
	while spots.size() > 16: spots.pop_back()
	var n := spots.size()
	while spots.size() < 16: spots.append(Vector4.ZERO)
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
	var sx := _shadow.get_global_transform_with_canvas()
	var vs := get_viewport().get_visible_rect().size
	var jpt := Vector2(sx.x.length(), sx.y.length()) / vs
	sm.set_shader_parameter("jpt", jpt if not OS.get_cmdline_user_args().has("jpt_off") else Vector2.ZERO)
	sm.set_shader_parameter("len", (130.0 + 60.0 * fl) * (1.0 + 0.8 * _flare))
	# (and while it burns, the rest of the card goes darker still: fire and shadow)
	(_dark.material as ShaderMaterial).set_shader_parameter("dark", minf(0.93, DARK * (1.0 - 0.3 * minf(1.0, _flare)) + 0.14 * minf(1.0, fire_all)))
	sm.set_shader_parameter("fire_at", fire_at)
	sm.set_shader_parameter("fire_k", minf(1.0, fire_best / 60.0))
	var fm := _fire_r.material as ShaderMaterial
	var fs: Array[Vector4] = _fires.duplicate()
	var fs2: Array[Vector4] = _fires2.duplicate()
	var fn := fs.size()
	while fs.size() < 24:
		fs.append(Vector4.ZERO)
		fs2.append(Vector4(1.0, 1.0, 0.0, 0.0))
	fm.set_shader_parameter("src2", fs2)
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
			q.prev = q.p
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
	if _f_t < 0.0 or frame_fence: return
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
	# (a fleck of ash still smouldering at its edge: a speck, the fire's colour, out in a moment — round orange dots
	# read as beads, not ash)
	for q: Dictionary in _ash:
		if q.hot and q.to == null:
			var u := float(q.age) / float(q.life)
			var g := 1.0 - smoothstep(0.05, 0.35, u)
			if g > 0.01: _fx.draw_circle(q.p, 0.7, Color(col, 0.8 * g))

func _draw_smoke() -> void:
	for q: Dictionary in _puffs:
		var u := float(q.age) / float(q.life)
		var s: float = float(q.sz) * (0.6 + 1.0 * u)
		_smoke.draw_texture_rect(FxLayer.puff(), Rect2((q.p as Vector2) - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(0.3, 0.28, 0.27, 0.35 * smoothstep(0.0, 0.15, u) * (1.0 - u)))
	for q: Dictionary in _ash:
		var u := float(q.age) / float(q.life)
		var sz: float = q.sz
		if q.to != null:
			# (flying home: a dark flake with a streak behind it, drawn in fast)
			var a2 := 0.85 * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.85, 1.0, u))
			var pv: Vector2 = q.prev
			var pp: Vector2 = q.p
			var tail := pp + (pv - pp) * 4.0
			_smoke.draw_line(tail, pp, Color(0.1, 0.09, 0.08, a2 * 0.5), sz * 0.8, true)
			_smoke.draw_circle(pp, sz * 0.6, Color(0.08, 0.07, 0.06, a2))
			continue
		# (falling: a dark flake, turning as it drifts — a thin sliver, now edge on, now flat)
		var a := 0.8 * (1.0 - u)
		var ang := float(q.age) * 5.0 + float(q.sz) * 3.0
		var dv := Vector2.from_angle(ang) * sz * 0.9
		var wid := sz * (0.35 + 0.4 * absf(sin(ang * 1.3)))
		_smoke.draw_line((q.p as Vector2) - dv, (q.p as Vector2) + dv, Color(0.1, 0.09, 0.085, a), wid, true)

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
			_trail_id += 1
			_trail.append({p = _gaze_at, s = 0.0, hot = 1.0, id = _trail_id})
			if _trail.size() > 96: _trail.pop_front()
	elif _foci.is_empty():
		_trail_idle += dt
	else:
		_trail_idle = 0.0
	for q: Dictionary in _trail:
		q.hot = float(q.hot) * exp(-dt * 0.4)
		if _trail_idle > MEND_AFTER + 0.3: q.s = maxf(0.0, float(q.s) - dt / T_MEND)
		elif live and not q.has("r"): q.s = minf(1.0, float(q.s) + dt * 2.5)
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
		tr.append(Vector4((q.p as Vector2).x, (q.p as Vector2).y, float(q.get("r", 2.6)), float(q.s)))
		th.append(float(q.hot))
	var nt := tr.size()
	# (9.12, lighter: the track in runs of 8, each with the box it can reach — a pixel outside a box skips its run)
	var cb: Array[Vector4] = []
	for c in 12:
		var i0 := c * 8
		if i0 >= nt:
			cb.append(Vector4(1e6, 1e6, -1e6, -1e6))
			continue
		var lo := Vector2(1e6, 1e6)
		var hi := Vector2(-1e6, -1e6)
		var rr := 0.0
		for i in range(i0, mini(i0 + 9, nt)):
			var v: Vector4 = tr[i]
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
			hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
			rr = maxf(rr, v.z)
		var pad := rr + 4.5
		cb.append(Vector4(lo.x - pad, lo.y - pad, hi.x + pad, hi.y + pad))
	while tr.size() < 96:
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
	m.set_shader_parameter("cbox", cb)
	m.set_shader_parameter("now", _t)
	m.set_shader_parameter("ember", _fcol)
	_scorch.visible = nr > 0 or nt > 0

## the fires this frame: over every burning word a wall of flame (rising as it heats, full as it crumbles, dying
## down after), and lower flames along the hot part of the gaze's track
func _gather_fires() -> void:
	_fires.clear()
	_fires2.clear()
	for w: Dictionary in _words_st.values():
		var r: Rect2 = w.rect
		var t: float = w.t
		var k := 0.0
		match int(w.st):
			0: k = 0.35 + 0.55 * clampf(t / T_HEAT, 0.0, 1.0)
			1: k = 1.0
			2: k = 1.0 if t < FIRE_HOLD else exp(-(t - FIRE_HOLD) * 3.0 / FIRE_OUT)
			# (mended: the word is born again out of a flash of the skull's fire, as its ash flies home)
			3: k = 0.8 * sin(PI * clampf(t / T_MEND, 0.0, 1.0))
		if k < 0.03: continue
		# (it gusts, and now and then flares up)
		# (a flare swells and sinks: switched on at once, it made the flame leap)
		var bdt := get_process_delta_time()
		w.burst_to = float(w.get("burst_to", 0.0)) * exp(-bdt * 2.0)
		if rng.randf() < bdt * 0.6 * k: w.burst_to = 0.5 + rng.randf() * 0.4
		w.burst = lerpf(float(w.burst), float(w.burst_to), minf(1.0, bdt * 3.5))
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
		_fires2.append(Vector4(float(w.hk), float(w.tk), float(w.gust), 0.0))
		if _fires.size() >= 8: break
	_foci_fires()
	var n := 0
	# (every third point of the gaze's own track by its own number — every third from the end changed which points
	# burnt each time one was added)
	for i in range(_trail.size() - 1, -1, -1):
		var q: Dictionary = _trail[i]
		if q.has("r") or int(q.get("id", 0)) % 3 != 0: continue
		var hot: float = q.hot
		if hot < 0.15: continue
		var c := _to_card(q.p)
		_fires.append(Vector4(c.x, c.y + 2.0, 14.0, hot * 0.6))
		_fires2.append(Vector4(0.7, 1.2, float(q.get("id", 0)) * 0.37, 0.0))
		n += 1
		if n >= 4 or _fires.size() >= 24: break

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

# ------------------------------------------------------------------ the fire spreading

## a fire catches something near it: the next word, the line of brass under a word, a button's edge (a fuse running
## along it, or a torch at its corner), the panel's brass rim (two fuses running off both ways)
func _spread_from(at: Vector2, r: Rect2) -> void:
	if _spread_left <= 0: return
	var opts: Array = []   # [weight, Callable]
	var nb := _neighbour(r)
	if nb: opts.append([3.0, func() -> void: _ignite(nb)])
	# the brass line under the nearest badge (or this very word)
	var best_l: Label = null
	var bd := 70.0
	for l: Label in _words():
		if _used.has("u%d" % l.get_instance_id()): continue
		var o := _panel_rect(l)
		var d := o.get_center().distance_to(at)
		if d < bd:
			bd = d
			best_l = l
	if best_l:
		var o := _panel_rect(best_l)
		var y := o.end.y + 5.0
		var x0 := o.position.x - 8.0
		var x1 := o.end.x + 8.0
		var line := PackedVector2Array([Vector2(x0, y), Vector2(x1, y)]) if absf(at.x - x0) < absf(at.x - x1) else PackedVector2Array([Vector2(x1, y), Vector2(x0, y)])
		var key2 := "u%d" % best_l.get_instance_id()
		opts.append([2.0, func() -> void:
			_used[key2] = true
			_fuse(line, 0.55)])
	# a button: along its top edge, or a torch at its corner
	var best_b: Control = null
	var bbd := 150.0
	for n in info.find_children("*", "BaseButton", true, false):
		var b := n as Control
		if not b.is_visible_in_tree() or _used.has("b%d" % b.get_instance_id()): continue
		var br := Rect2(info.get_global_transform().affine_inverse() * b.global_position, b.size)
		var d := br.get_center().distance_to(at)
		if d < bbd:
			bbd = d
			best_b = b
	if best_b:
		var br := Rect2(info.get_global_transform().affine_inverse() * best_b.global_position, best_b.size)
		var key3 := "b%d" % best_b.get_instance_id()
		var left := absf(at.x - br.position.x) < absf(at.x - br.end.x)
		var a0 := br.position + Vector2(4.0, 3.0) if left else Vector2(br.end.x - 4.0, br.position.y + 3.0)
		var a1 := Vector2(br.end.x - 4.0, br.position.y + 3.0) if left else br.position + Vector2(4.0, 3.0)
		var a2 := a1 + Vector2(0.0, br.size.y * 0.55)
		opts.append([2.0, func() -> void:
			_used[key3] = true
			if rng.randf() < 0.6: _fuse(PackedVector2Array([a0, a1, a2]), 0.7)
			else: _torch(a0, rng.randf_range(1.4, 2.1))])
	# the panel's brass rim, both ways from over here
	if not _used.has("rim"):
		var ry := 4.0
		var ax := clampf(at.x, 20.0, info.size.x - 20.0)
		opts.append([1.5, func() -> void:
			_used["rim"] = true
			_fuse(PackedVector2Array([Vector2(ax, ry), Vector2(14.0, ry)]), 0.6)
			_fuse(PackedVector2Array([Vector2(ax, ry), Vector2(info.size.x - 14.0, ry)]), 0.6)])
	if opts.is_empty(): return
	var tot := 0.0
	for o: Array in opts: tot += float(o[0])
	var pick := rng.randf() * tot
	for o: Array in opts:
		pick -= float(o[0])
		if pick <= 0.0:
			_spread_left -= 1
			(o[1] as Callable).call()
			Sfx.play("yaga_blaze")
			return

## a fire running along a line (the panel's points): low flames behind its front, the line scorched as it goes
func _fuse(pts: PackedVector2Array, hk: float) -> void:
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()): cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	_foci.append({kind = "fuse", pts = pts, cum = cum, front = 0.0, speed = rng.randf_range(FUSE_SPEED.x, FUSE_SPEED.y), t = 0.0,
		seed = rng.randf() * 50.0, hold = FUSE_HOLD * rng.randf_range(0.8, 1.4), hk = hk * rng.randf_range(0.8, 1.3), tk = rng.randf_range(0.9, 1.6), last = -5.0,
		at = pts[0], done = false, spread = false})
	Sfx.play("yaga_sizzle")

## one tall tongue at a point (a button's corner)
func _torch(p: Vector2, hk: float) -> void:
	_foci.append({kind = "torch", seed = rng.randf() * 50.0, at = p, t = 0.0, hold = rng.randf_range(2.5, 4.5), hk = hk, tk = rng.randf_range(0.8, 1.3), w = rng.randf_range(14.0, 24.0), done = false})
	_trail.append({p = p, s = 0.85, hot = 1.0, r = 6.0})

func _along(f: Dictionary, d: float) -> Vector2:
	var pts: PackedVector2Array = f.pts
	var cum: PackedFloat32Array = f.cum
	for i in range(1, pts.size()):
		if d <= cum[i]:
			return pts[i - 1].lerp(pts[i], (d - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]))
	return pts[pts.size() - 1]

func _fuse_len(f: Dictionary) -> float:
	var cum: PackedFloat32Array = f.cum
	return cum[cum.size() - 1]

func _drive_foci(dt: float) -> void:
	for f: Dictionary in _foci:
		f.t = float(f.t) + dt
		if f.kind == "fuse":
			var total := _fuse_len(f)
			f.front = minf(total, float(f.front) + float(f.speed) * dt)
			var fr: float = f.front
			# the line scorched behind it, a point every few pt
			while float(f.last) + 5.0 <= fr:
				f.last = float(f.last) + 5.0
				_trail.append({p = _along(f, maxf(0.0, float(f.last))), s = 0.75, hot = 1.0, r = 2.2})
				if _trail.size() > 96: _trail.pop_front()
			# a spray of sparks off its front, while it runs
			if fr < total and rng.randf() < dt * 30.0:
				var hp := _to_card(_along(f, fr))
				_sparks.append({p = hp, v = Vector2(rng.randf_range(-60.0, 60.0), -rng.randf_range(40.0, 140.0)), age = 0.0, life = rng.randf_range(0.3, 0.8)})
			# at its end it may catch what is there
			if fr >= total and not f.spread:
				f.spread = true
				var e := _along(f, total)
				if rng.randf() < 0.5: _spread_from(e, Rect2(e - Vector2(6, 6), Vector2(12, 12)))
			if fr >= total and float(f.t) > total / float(f.speed) + float(f.hold) + 2.5: f.done = true
		elif float(f.t) > float(f.hold) + 3.0:
			f.done = true
	_foci = _foci.filter(func(f: Dictionary) -> bool: return not f.done)

## the foci's flames, as the fire shader's sources
func _foci_fires() -> void:
	var dt := get_process_delta_time()
	for f: Dictionary in _foci:
		if _fires.size() >= 22: return
		if f.kind == "torch":
			var t: float = f.t
			var k := smoothstep(0.0, 0.4, t) * (1.0 if t < float(f.hold) else exp(-(t - float(f.hold)) * 1.2))
			k *= 0.85 + 0.25 * sin(_t * 4.3 + float(f.hk) * 9.0)
			var c := _to_card(f.at)
			_fires.append(Vector4(c.x, c.y + 2.0, float(f.w), k))
			_fires2.append(Vector4(float(f.hk), float(f.tk), float(f.seed), 0.0))
			if rng.randf() < dt * 8.0 * k:
				_sparks.append({p = c, v = Vector2(rng.randf_range(-20.0, 20.0), -rng.randf_range(80.0, 180.0)), age = 0.0, life = rng.randf_range(0.6, 1.3)})
			continue
		# a fuse: the whole of the line it has run along burns, a low row of tongues all along it, as the edge of a
		# sheet burns (9.12: a few flames only by its front crawled along like a worm of fire); a hot spark runs ahead
		var fr: float = f.front
		var sp: float = f.speed
		var hold: float = f.hold
		var total := _fuse_len(f)
		var after := maxf(0.0, float(f.t) - total / sp)   # (since its front reached the end)
		var k := smoothstep(0.0, 0.35, float(f.t)) * (1.0 if after < hold else exp(-(after - hold) * 1.2))
		k *= 0.85 + 0.2 * sin(_t * 2.3 + float(f.tk) * 7.0)
		if k < 0.04: continue
		var pts: PackedVector2Array = f.pts
		var cum: PackedFloat32Array = f.cum
		for i in range(1, pts.size()):
			if _fires.size() >= 22: break
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			# (only a level run carries a row of flames; down a button's side it chars and sparks)
			if absf(b.y - a.y) > 2.0: continue
			var reach := clampf(fr - cum[i - 1], 0.0, cum[i] - cum[i - 1])
			if reach < 4.0: continue
			var e := a.lerp(b, reach / maxf(0.001, cum[i] - cum[i - 1]))
			var c := _to_card((a + e) * 0.5)
			_fires.append(Vector4(c.x, c.y + 1.0, a.distance_to(e), k * 0.85))
			_fires2.append(Vector4(float(f.hk), float(f.tk), float(f.seed) + float(i) * 1.7, 0.0))
		# its running front: a small bright tongue
		if fr < total and _fires.size() < 23:
			var hc := _to_card(_along(f, fr))
			_fires.append(Vector4(hc.x, hc.y + 1.0, 9.0, 0.9))
			_fires2.append(Vector4(1.1, 1.6, float(f.seed) + 5.0, 0.0))

# ------------------------------------------------------------------ its laugh

func _set_jaw(a: float) -> void:
	var bas := Basis(Vector3.RIGHT, a)
	for j: Array in _jaw:
		if is_instance_valid(j[0]):
			(j[0] as MeshInstance3D).transform = Transform3D(bas, _hinge - bas * _hinge) * (j[1] as Transform3D)

## the laugh: its jaw clacking fast, its head shaking with it, a spin round once, its eyes kindling — then the gaze
func _drive_laugh(dt: float) -> void:
	if _clack_t >= 0.0:
		_clack_t += dt
		_set_jaw(0.2 * sin(PI * clampf(_clack_t / 0.2, 0.0, 1.0)))
		if _clack_t > 0.2:
			_clack_t = -1.0
			_set_jaw(0.0)
	if _laugh_t < 0.0: return
	_laugh_t += dt
	var u := _laugh_t
	# (9.12, «nothing changed, even in your frames»: a jaw ajar a little and a shiver read as nothing) a real laugh
	# now: its head thrown back, its mouth wide open and shut in a «ha-ha-ha», its eyes blazing at every «ha» — then
	# a turn round, and its gaze
	var e := _laugh_end
	# (10.12) the jaw goes with the recorded laugh: open on every «ha» as loud as it is; the turn round in its tail
	var spin_at := e - 0.55
	var lau := smoothstep(0.0, 0.1, u) * ((1.0 - smoothstep(spin_at - 0.2, spin_at, u)) if _laugh_spin else (1.0 - smoothstep(e - 0.2, e, u)))
	var ha := _env_at(u)
	_set_jaw(0.6 * ha * lau)
	if is_instance_valid(view.live):
		view.live.rotation.z = 0.12 * ha * sin(u * 23.0) * lau
		# thrown back as it laughs (its face up), down again for the turn
		view.tilt = -0.55 * lau + 0.12 * ha * lau
		var turn := TAU * smoothstep(spin_at, e, u) if _laugh_spin else 0.0
		view.live.rotation.y += turn - _spun
		_spun = turn
	_flare = maxf(_flare, 0.35 + 0.9 * ha * lau if lau > 0.01 else 0.0)
	_flare = maxf(_flare, 1.0 * smoothstep(_laugh_end - 0.3, _laugh_end, u))
	if lau > 0.01 and ha > 0.95 and is_instance_valid(card) and card.scale.is_equal_approx(Vector2.ONE):
		Sfx.buzz(12)
	if u >= _laugh_end:
		_laugh_t = -1.0
		_set_jaw(0.0)
		if is_instance_valid(view.live): view.live.rotation.z = 0.0
		view.tilt = 0.0
		_pending = false
		_gaze_now(_pending_at)
		if _pending_up: _press = false

static func _laugh_env() -> Array:
	if _env.is_empty():
		var f := FileAccess.open("res://assets/audio/amb/yaga/laugh_env.json", FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary: _env = (d as Dictionary).get("takes", [])
	return _env

## the take's loudness at `u` s (0..1)
func _env_at(u: float) -> float:
	var envs := _laugh_env()
	if _take < 0 or _take >= envs.size(): return 0.5 + 0.5 * sin(u * TAU * 6.0 - PI * 0.5)
	var a: Array = envs[_take]
	var x := u * 30.0
	var i := clampi(int(x), 0, a.size() - 1)
	var j := mini(i + 1, a.size() - 1)
	return lerpf(float(a[i]), float(a[j]), x - float(i))

## the lowest the skull reaches on the card now (as it turns): the bone's box, its lower corners drawn in a little
func _skull_low() -> float:
	if bone_mesh == null or not is_instance_valid(host): return -1e9
	var ab := bone_mesh.get_aabb()
	var c := ab.get_center()
	var low := -1e9
	for dx in [-0.6, 0.0, 0.6]:
		for dz in [-0.6, 0.0, 0.6]:
			var lp := Vector3(c.x + ab.size.x * 0.5 * dx, ab.position.y, c.z + ab.size.z * 0.5 * dz)
			low = maxf(low, _proj(host.global_transform * lp).y)
	return low

# ------------------------------------------------------------------ a test key: what each layer costs

## (-- yaga_bench[=all,no_shadow,…]) from 3 s, in phases of 2 s, each phase with some of its layers off: the mean GPU ms
## of the whole frame, of the stone's studio and of the fence's layer, and its own script ms — printed «YAGABENCH».
## The difference between «all» and «no_x» is what x costs. Run in an iPhone-sized window: `winsize=1170x2532`
var _bench_on: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("yaga_bench"))
var _bph := -1
var _bn := 0
var _bsum := {}
const BENCH_PHASES := ["all", "no_shadow", "no_fire", "no_scorch", "no_night", "no_gaze", "none"]
func _bench_list() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("yaga_bench="): return Array(a.get_slice("=", 1).split(","))
	return BENCH_PHASES
func _bench(dt: float, own: float) -> void:
	var vps := {frame = get_tree().root, stone = view.studio.vp}
	if _vp: vps["fence"] = _vp
	for k in vps: RenderingServer.viewport_set_measure_render_time((vps[k] as Viewport).get_viewport_rid(), true)
	var list := _bench_list()
	if _t < 3.0: return
	var ph := int((_t - 3.0) / 2.0)
	if ph != _bph:
		if _bph >= 0 and _bph < list.size() and _bn > 0:
			var line := "YAGABENCH %-10s n %d" % [list[_bph], _bn]
			for k in _bsum: line += "  %s %.2f" % [k, float(_bsum[k]) / _bn]
			print(line)
		if _bph < 0: print("YAGABENCH window ", get_tree().root.size, " card ", card.size, " info ", info.size, " stone ", view.studio.vp.size)
		_bph = ph
		_bn = 0
		_bsum = {}
	if ph >= list.size(): return
	var m: String = list[ph]
	var off := {
		_shadow = m in ["no_shadow", "none"], _fire_r = m in ["no_fire", "none"], _scorch = m in ["no_scorch", "none"],
		_dark = m in ["no_night", "none"], _light = m in ["no_night", "none"], _gaze_r = m in ["no_gaze", "none"],
	}
	for k in off:
		if off[k]: (get(k) as CanvasItem).visible = false
	if _bbc: _bbc.visible = not (m in ["no_shadow", "none"])
	# (the first quarter second of a phase is let pass: the layers just switched)
	if fmod(_t - 3.0, 2.0) < 0.25: return
	_bn += 1
	for k in vps: _bsum[k] = float(_bsum.get(k, 0.0)) + RenderingServer.viewport_get_measured_render_time_gpu((vps[k] as Viewport).get_viewport_rid())
	_bsum["cpu_ms"] = float(_bsum.get("cpu_ms", 0.0)) + dt * 1000.0
	_bsum["own_ms"] = float(_bsum.get("own_ms", 0.0)) + own


# ------------------------------------------------------------------ the fence from the frame (11.12)
## the witch's fire (a pair with the candle, whose candles stand on the ribbon over the panel): the stakes come in from
## the stone's window's frame — up its left side, along its top (clear of the name), down its right — pointing in at
## the skull, each pushed out of the frame and drawn back into it; no bare stake (none stands under the skull)
var frame_fence := false

func _frame_layout() -> void:
	var vr: Rect2 = get_global_transform().affine_inverse() * view.get_global_transform() * Rect2(Vector2.ZERO, view.size)
	var y_lo := minf(vr.end.y, _band_y()) - 46.0      # the sides stop well above the panel (the candles' ribbon)
	var y_hi := vr.position.y + 34.0
	var x_lo := vr.position.x + vr.size.x * 0.42      # the top: right of the name
	var x_hi := vr.end.x - 30.0
	var side := maxf(0.0, y_lo - y_hi)
	var top := maxf(0.0, x_hi - x_lo)
	var total := side * 2.0 + top
	_bare = -1
	var k := 0
	var ts: Array[float] = []
	for i in _n: ts.append((float(i) + 0.5 + rng.randf_range(-0.25, 0.25)) / float(_n))
	ts.sort()
	for i in N_STAKES:
		var st: Dictionary = _stakes[i]
		if not st.on: continue
		var u := ts[k] * total
		k += 1
		var base: Vector2
		var dir: Vector2
		if u < side:
			base = Vector2(vr.position.x, y_lo - u)
			dir = Vector2.RIGHT
		elif u < side + top:
			base = Vector2(x_lo + (u - side), vr.position.y)
			dir = Vector2.DOWN
		else:
			base = Vector2(vr.end.x, y_hi + (u - side - top))
			dir = Vector2.LEFT
		# (leaning a little toward the skull)
		dir = dir.lerp((_e - base).normalized(), 0.25).normalized()
		st.base = base
		st.dir = dir
		st.bare = false
		st.h = rng.randf_range(20.0, 48.0)
		st.s = minf(float(st.s), 36.0)
		st.rank = i if i < _n else 0
	# the order their eyes kindle in: round the frame
	var r := 0
	for i in N_STAKES:
		if (_stakes[i] as Dictionary).on:
			(_stakes[i] as Dictionary).rank = r
			r += 1
