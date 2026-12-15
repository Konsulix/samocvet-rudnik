class_name CardSpring
extends Control
## (15.12) The fern's spring (SpecFern, fx "spring") and its card — not the deer's year of flowers: a fern's own
## spring, and back to stone.
##  - spring comes as a wave from the leaf on the stone: from behind the panel's brass ribbon, the window's frame and
##    the card's bottom edge, clumps of young fronds (scans of a real royal fern) come up as fiddleheads and uncoil, tip
##    last (the one move only a fern makes);
##  - then it goes: the green drains back to carbon, the fronds roll up and sink behind the panel, and for a moment the
##    panel's words are pressed into the stone too; a while of stone, and spring again. The leaf on the stone greens
##    and darkens with it (fern_film.gdshader `life`);
##  - a tap on the stone: a puff of rusty spores off the leaf, drifting out over the card; where one settles it
##    sprouts: a young bracken shoot (a scan) rises out of it, its foot fading under the brass or the slate.
## Keys: `spring_at=S` the cycle starts S s in, `spring_tap=S` a tap on the stone at S s.

const CYCLE := 26.0
const T_WAKE := 0.0      # the wave goes out from the leaf
const WAVE := 230.0      # its speed, points a second
const T_UP := 1.2        # the fronds come up from behind the panel
const T_OPEN := 2.4      # and uncoil
const T_OPEN_D := 5.5
const T_GO := 15.0       # the spring goes: green to carbon, the fronds roll up
const T_GO_D := 3.5
const T_DOWN := 18.0     # and sink back
const T_PRESS := 18.6    # the words pressed into the stone
const T_PRESS_D := 2.6
const SPORES := 46
const SHOOT := "res://assets/specimen/fern3d/shoot.png"
const ROCK := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const ROCK_N := "res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"
const RIM_PAD := 12.0     # the frame's layer reaches this far past the card: the boulders stand out over its edge
const MOSS := "res://assets/textures/concrete_moss/concrete_moss_diff_1k.jpg"
const MOSS_N := "res://assets/textures/concrete_moss/concrete_moss_nor_gl_1k.jpg"
const SPROUTS := 10

static var test_at := -1.0
static var test_tap := -1.0
static var test_poke := -1.0  # a test: a finger on a frond at S s (`spring_poke=S`)
static var test_hold := -1.0  # a test: a finger held on the stone from S s (`spring_hold=S`)
static var test_u := -1.0     # a test: the fronds up and held this far unrolled (`spring_u=U`)

var card: Control
var view: SpecView
var info: Control
var root: Node3D
var _fronds_layer: Control
## the fronds: scans of a real one in their own 3D layers (fern_frond.gdshader rolls them up) — [0] in the stone's
## window, under the panel, the clumps coming up from behind its ribbon; [1] in the panel, over its slate and under its
## words, the clumps coming up from the card's bottom edge: {vp, cam, tr, host}
var _layers: Array = []
var _bottom: Control
var _rim: ColorRect      # the frame's brass: stone and moss (card_spring_frame.gdshader)
var _rm: ShaderMaterial
var _fern_mats: Array = []
var _fern_nodes: Array = []
const PX := 2.5
const FROND_MESH := ["res://assets/specimen/fern3d/frond_a.obj", "res://assets/specimen/fern3d/frond_b.obj"]
var _ci_top: RID        # the spores
var _ci_low: RID        # the sprouts: in the panel, under its buttons
var _low: Control
var _age := 0.0
var _t := -1.0          # in the cycle; < 0 before the first spring
var _fronds: Array = []
var _spores: Array = []
var _sprouts: Array = []
var _rng := RandomNumberGenerator.new()
var _labels: Array = []   # [label, modulate it had]
var _tapped_at := -1.0
var _pressed := false
var _woke := false
var _called := false     # a spring called up by a held finger (the cycle runs from then, first spring or not)
var _shift := 0.0         # the cycle moved on by a held finger (a spring called up at once)
var _hold_ms := -1        # a finger held on the stone since then (ms); -1 none
var _hold_at := Vector2.ZERO
var _hold_k := 0.0        # how far the hold has gone to calling the spring, 0..1
var _press_ms := -1       # the last press seen (touch and the mouse it emulates count once)
const HOLD := 0.7         # (15.12) a finger held this long on the stone calls the spring up at once

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "spring" or not p.has_meta("spring_mats") or card_.has_meta("spring_card"): return
	card_.set_meta("spring_card", true)
	p.set_meta("spring_tap", true)
	var cs := CardSpring.new()
	cs.card = card_
	cs.view = view_
	cs.info = info_
	cs.root = p
	card_.add_child(cs)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("spring_at="): test_at = float(ar.get_slice("=", 1))
		if ar.begins_with("spring_tap="): test_tap = float(ar.get_slice("=", 1))
		if ar.begins_with("spring_u="): test_u = float(ar.get_slice("=", 1))
		if ar.begins_with("spring_poke="): test_poke = float(ar.get_slice("=", 1))
		if ar.begins_with("spring_hold="): test_hold = float(ar.get_slice("=", 1))
	_rng.seed = hash(root.get_instance_id()) if test_at < 0.0 else 7
	# a holder in the panel, over its slate (its first child) and under its words: the panel's fronds go in it
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	# the fronds: in the stone's window, over its picture and under the panel (they come up from behind it)
	_fronds_layer = Control.new()
	_fronds_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fronds_layer.clip_contents = true
	view.add_child(_fronds_layer)
	view.move_child(_fronds_layer, view._img.get_index() + 1)
	_fronds_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bottom = Control.new()
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.clip_contents = true
	hold.add_child(_bottom)
	_layers.append(_layer(_fronds_layer))
	_layers.append(_layer(_bottom))
	# (15.12, «the frame needs an effect»: stone and moss) the frame's layer, under the spores
	_rim = ColorRect.new()
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rm = ShaderMaterial.new()
	_rm.shader = preload("res://shaders/card_spring_frame.gdshader")
	_rm.set_shader_parameter("r", Reveal.CARD_R)
	_rm.set_shader_parameter("frame_in", Reveal.CARD_PAD)
	_rm.set_shader_parameter("rock_tex", Keep.res(ROCK))
	_rm.set_shader_parameter("rock_nrm", Keep.res(ROCK_N))
	_rm.set_shader_parameter("pad", RIM_PAD)
	_rm.set_shader_parameter("moss_tex", Keep.res(MOSS))
	_rm.set_shader_parameter("moss_nrm", Keep.res(MOSS_N))
	_rim.material = _rm
	add_child(_rim)
	_ci_top = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_top, get_canvas_item())
	_low = Control.new()
	_low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(_low)
	_ci_low = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_low, _low.get_canvas_item())
	view.tapped.connect(_spore_puff)
	tree_exiting.connect(func() -> void:
		RenderingServer.free_rid(_ci_top)
		RenderingServer.free_rid(_ci_low)
		_unpress(true)
		if is_instance_valid(hold): hold.queue_free()
		if is_instance_valid(_fronds_layer): _fronds_layer.queue_free())

## a fronds' 3D layer: its world in its host's points, an orthographic camera straight on
func _layer(host: Control) -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.5)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 2000.0
	cam.position = Vector3(0, 0, 600)
	vp.add_child(cam)
	cam.current = true
	# (the stone's studio light: warm from above-left, a cool fill from the right)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.8, -0.6, 0.0)
	key.light_color = Color(1.0, 0.92, 0.78)
	key.light_energy = 0.7
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, 2.2, 0.0)
	fill.light_color = Color(0.6, 0.75, 0.9)
	fill.light_energy = 0.35
	vp.add_child(fill)
	if _fern_mats.is_empty():
		for k in ["a", "b"]:
			var fm := ShaderMaterial.new()
			fm.shader = preload("res://shaders/fern_frond.gdshader")
			fm.set_shader_parameter("tex_d", Keep.res("res://assets/specimen/fern3d/frond_%s_d.png" % k))
			fm.set_shader_parameter("tex_n", Keep.res("res://assets/specimen/fern3d/frond_%s_n.png" % k))
			_fern_mats.append(fm)
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = vp.get_texture()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	host.add_child(tr)
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return {vp = vp, cam = cam, tr = tr, host = host}

# ---------------------------------------------------------------- the layout (once the panel has its size)

func _lay_out() -> void:
	# the fronds: up from behind the panel's ribbon, at its corners and once between (not over the stone's middle)
	_fronds.clear()
	var w := view.size.x
	# (15.12, «looks bad»: a pot of greens over the stone — then «fuller thickets»): a clump at each of the window's lower
	# corners, one tall frond and three or four lesser ones fanned out round it, the outer ones leaning out to the frame
	for corner: float in [-1.0, 1.0]:
		var n := 4 + _rng.randi() % 2
		for k in n:
			var t := (float(k) + _rng.randf_range(-0.3, 0.3)) / float(n - 1)   # 0 at the frame … 1 inward
			var x := w * (0.5 + corner * lerpf(0.47, 0.2, t))
			var big := k == 1
			var lean := corner * lerpf(0.75, -0.05, t) + _rng.randf_range(-0.12, 0.12)
			_fronds.append({x = x, len = (_rng.randf_range(125.0, 150.0) if big else _rng.randf_range(65.0, 115.0) * lerpf(1.0, 0.75, t)),
				lean = lean, side = -corner, yaw_k = _rng.randf_range(0.6, 1.3) * (1.0 if _rng.randf() < 0.75 else -1.0),
				delay = _rng.randf_range(0.0, 1.6), w = 3.0, seed = _rng.randf() * 10.0, z = -float(k) * 3.0, layer = 0})
	# (15.12, «sprouts along the frame's edges too») from the window's sides: two or three small ones a side, out of
	# the brass at different heights, growing in and up
	var vh := view.size.y
	for side_x: float in [-1.0, 1.0]:
		var n := 2 + _rng.randi() % 2
		var hs := []
		for k in n: hs.append(lerpf(0.36, 0.78, (float(k) + _rng.randf_range(0.15, 0.85)) / float(n)))
		for h: float in hs:
			_fronds.append({x = w * 0.5 + side_x * (w * 0.5 + 4.0), y = vh * h, len = _rng.randf_range(45.0, 80.0),
				lean = -side_x * _rng.randf_range(0.95, 1.35), side = -side_x,
				yaw_k = _rng.randf_range(0.6, 1.3) * (1.0 if _rng.randf() < 0.75 else -1.0),
				delay = _rng.randf_range(0.5, 2.4), w = 3.0, seed = _rng.randf() * 10.0, z = 4.0, layer = 0})
	# (15.12, «from the bottom too, as from the top») and up from the card's bottom edge over the panel's lower corners,
	# under its words and buttons: lower clumps, three or four a corner
	var pw := info.size.x
	for corner: float in [-1.0, 1.0]:
		var n := 3 + _rng.randi() % 2
		for k in n:
			var t := (float(k) + _rng.randf_range(-0.3, 0.3)) / float(n - 1)
			var x := pw * (0.5 + corner * lerpf(0.5, 0.36, t))
			var lean := corner * lerpf(0.55, 0.0, t) + _rng.randf_range(-0.1, 0.1)
			_fronds.append({x = x, len = _rng.randf_range(115.0, 160.0) * lerpf(1.0, 0.75, t), lean = lean, side = -corner,
				yaw_k = _rng.randf_range(0.6, 1.3) * (1.0 if _rng.randf() < 0.75 else -1.0),
				delay = _rng.randf_range(0.3, 2.0), w = 3.0, seed = _rng.randf() * 10.0, z = -float(k) * 3.0, layer = 1})
	for n in _fern_nodes: (n as Node).queue_free()
	_fern_nodes.clear()
	for i in _fronds.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Keep.res(FROND_MESH[i % 2]) as Mesh
		mi.material_override = _fern_mats[i % 2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(_layers[int(_fronds[i].layer)].vp as SubViewport).add_child(mi)
		_fern_nodes.append(mi)
	# (the layers' sizes once, now: resized midway they would rebuild their buffers)
	_place_bottom()
	(_layers[0].vp as SubViewport).size = Vector2i((view.size * PX).round())
	(_layers[1].vp as SubViewport).size = Vector2i((info.size * PX).round())

## the panel's fronds' host: over the whole panel (its holder is laid out inside the panel's margins)
func _place_bottom() -> void:
	_bottom.position = ((_bottom.get_parent() as Control).get_global_transform().affine_inverse() * info.get_global_transform()).origin
	_bottom.size = info.size

func _info_rect() -> Rect2:
	return card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)

## the leaf on the stone, on the card
func _src() -> Vector2:
	var lamp := root.get_meta("spring_lamp", null) as OmniLight3D
	var w: Vector3 = lamp.global_position if is_instance_valid(lamp) else root.global_position
	var cam := view.studio.cam
	var kk := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * kk))

# ---------------------------------------------------------------- the cycle

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(root):
		queue_free()
		return
	if not view.is_visible_in_tree(): return
	_age += dt
	if _fronds.is_empty() and info.size.y > 40.0: _lay_out()
	if _fronds.is_empty(): return
	var start := test_at if test_at >= 0.0 else 1.0
	if _age >= start or _called:
		_t = fmod(_age - start - _shift, CYCLE)
		if _t < dt * 1.5 and not _woke:
			_woke = true
			Sfx.play("ff_chime")
		if _t > T_WAKE + 1.0: _woke = false
	if test_poke >= 0.0 and _age >= test_poke:
		test_poke = -1.0
		var tall := -1
		for i in _fronds.size():
			var tf0: Dictionary = _fronds[i]
			if tf0.has("hit_a") and int(tf0.layer) == 0 and (_fern_nodes[i] as Node3D).visible:
				if tall < 0 or float(tf0.len) > float(_fronds[tall].len): tall = i
		for i in ([tall] if tall >= 0 else []):
			var tf: Dictionary = _fronds[i]
			if true:
				var host := _layers[0].host as Control
				var gp: Vector2 = host.get_global_transform() * ((tf.hit_a as Vector2).lerp(tf.hit_b, 0.6))
				print("SPRING poke frond ", i, " at ", gp)
				_test_snap("before", 0.0)
				_test_press(gp, true)
				_test_press(gp, false)
				for k in [0.5, 1.4, 2.6, 3.6]: _test_snap("t%s" % k, k)
				break
	if test_hold >= 0.0 and _age >= test_hold:
		test_hold = -1.0
		var hp := view.get_global_rect().get_center()
		print("SPRING hold at ", hp, " t=", _t)
		_test_press(hp, true)
		_test_snap("hold0", 0.0)
		get_tree().create_timer(HOLD + 0.3).timeout.connect(func() -> void:
			_test_press(hp, false)
			print("SPRING after hold t=", _t))
		for k in [0.4, 3.0, 7.0]: _test_snap("hold%s" % k, k)
	if test_tap >= 0.0 and _age >= test_tap and _tapped_at < 0.0:
		_tapped_at = _age
		_spore_puff()
	var go := _go_k()
	var src := _src()
	var press := _press_k()
	# the leaf on the stone greens and darkens with the spring
	var life := 0.0
	if _t >= 0.0: life = smoothstep(T_WAKE, T_WAKE + 0.8, _t) * (1.0 - go)
	_drive_hold(dt)
	# (while a finger is held on the stone, its leaf wakes under it)
	life = maxf(life, _hold_k * 0.7)
	for sm in root.get_meta("spring_mats", []):
		if sm is ShaderMaterial: (sm as ShaderMaterial).set_shader_parameter("life", life)
	var lamp := root.get_meta("spring_lamp", null) as OmniLight3D
	if is_instance_valid(lamp): lamp.light_energy = 0.3 * (0.2 + 0.8 * life)
	_press_words(press)
	_drive_frame()
	_draw_fronds(go)
	_drive_spores(dt, src, go)

## how far the spring has gone (0 alive … 1 stone)
func _go_k() -> float:
	if _t < 0.0: return 1.0
	return smoothstep(T_GO, T_GO + T_GO_D, _t)

func _press_k() -> float:
	if _t < T_PRESS: return 0.0
	var x := (_t - T_PRESS) / T_PRESS_D
	return smoothstep(0.0, 0.25, x) * (1.0 - smoothstep(0.6, 1.0, x))

## the panel's words pressed into the stone for a moment: they go the slate's own dark grey
func _press_words(k: float) -> void:
	if k <= 0.001:
		_unpress(false)
		return
	if not _pressed:
		_pressed = true
		if k > 0.02: Sfx.play("dl_clack")
		_labels.clear()
		for n in info.find_children("*", "", true, false):
			if (n is Label or n is Button) and (n as CanvasItem).is_visible_in_tree():
				_labels.append([n, (n as CanvasItem).modulate])
	for e: Array in _labels:
		if is_instance_valid(e[0]):
			(e[0] as CanvasItem).modulate = (e[1] as Color).lerp(Color(0.34, 0.33, 0.31, (e[1] as Color).a), k * 0.85)

func _unpress(all: bool) -> void:
	if not _pressed and not all: return
	_pressed = false
	for e: Array in _labels:
		if is_instance_valid(e[0]): (e[0] as CanvasItem).modulate = e[1]
	_labels.clear()

# ---------------------------------------------------------------- the frame: stone and moss

func _drive_frame() -> void:
	var to_c := get_global_transform().affine_inverse() * card.get_global_transform()
	_rim.position = to_c.origin - Vector2(RIM_PAD, RIM_PAD)
	_rim.size = card.size + Vector2(RIM_PAD, RIM_PAD) * 2.0
	var to_card := card.get_global_transform().affine_inverse()
	var ig := _info_rect()
	# the roots: where the clumps come from — the window's lower corners, the frame's sides, the card's bottom corners
	var rts := PackedVector2Array()
	var vt := to_card * view.get_global_transform()
	var bt := to_card * _bottom.get_global_transform()
	var sides := {}
	for f: Dictionary in _fronds:
		if rts.size() >= 10: break
		if int(f.layer) == 0:
			if f.has("y"): rts.append(vt * Vector2(float(f.x), float(f.y)))
			else:
				var k := 0 if float(f.x) < view.size.x * 0.5 else 1
				if not sides.has(k):
					sides[k] = true
					rts.append(Vector2((vt * Vector2(float(f.x), 0.0)).x, ig.position.y))
		else:
			var k2 := 2 if float(f.x) < _bottom.size.x * 0.5 else 3
			if not sides.has(k2):
				sides[k2] = true
				rts.append(bt * Vector2(float(f.x), _bottom.size.y))
	var n := rts.size()
	while rts.size() < 10: rts.append(Vector2(-9999, -9999))
	var tt := _t
	var crack := 0.0
	var moss := 0.0
	var dry := 0.0
	if tt >= 0.0:
		crack = clampf((tt - 0.6) * 140.0, 0.0, 260.0) * (1.0 - smoothstep(T_DOWN + 0.5, T_DOWN + 3.5, tt))
		moss = clampf((tt - 1.5) * 30.0, 0.0, 120.0) * (1.0 - smoothstep(T_DOWN, T_DOWN + 3.0, tt))
		dry = smoothstep(T_GO, T_GO + 3.5, tt)
	_rm.set_shader_parameter("size", card.size)
	_rm.set_shader_parameter("now", _age)
	_rm.set_shader_parameter("panel", Vector4(ig.position.x, ig.position.y, ig.size.x, 0.0))
	_rm.set_shader_parameter("panel_r", Reveal.INFO_R)
	_rm.set_shader_parameter("rim_x", Vector2(Reveal.RIM_OUT + Reveal.RIM_WIDE * 0.5, card.size.x - Reveal.RIM_OUT - Reveal.RIM_WIDE * 0.5))
	_rm.set_shader_parameter("rim_w", Reveal.RIM_WIDE)
	_rm.set_shader_parameter("rim_up", Reveal.RIM_UP)
	var fl := PackedVector4Array()
	for nr in _ribbons():
		if is_instance_valid(nr) and (nr as Control).is_visible_in_tree() and fl.size() < 2:
			var rc := nr as Control
			var r: Rect2 = to_card * rc.get_global_transform() * Rect2(Vector2.ZERO, rc.size)
			r = r.grow_individual(16, 14, 4, 12)
			fl.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	while fl.size() < 2: fl.append(Vector4.ZERO)
	_rm.set_shader_parameter("flags", fl)
	_rm.set_shader_parameter("roots", rts)
	_rm.set_shader_parameter("n_roots", n)
	_rm.set_shader_parameter("crack_r", crack)
	_rm.set_shader_parameter("moss_r", moss)
	_rm.set_shader_parameter("dry", dry)

## the card's ribbons (record, last example) — the whole card walked for them a few times a second, not every frame
var _ribs: Array = []
var _ribs_f := -999

func _ribbons() -> Array:
	var f := Engine.get_process_frames()
	if f - _ribs_f >= 20:
		_ribs_f = f
		_ribs = card.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is RecordRibbon)
	return _ribs

# ---------------------------------------------------------------- the fronds

func _draw_fronds(go: float) -> void:
	var on := _t >= 0.0 and not _fronds.is_empty() and _t < T_DOWN + 2.0 + 2.0
	for L: Dictionary in _layers:
		(L.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		(L.tr as TextureRect).visible = on
	if not on: return
	_place_bottom()
	var foot := _info_rect()
	var ptop: float = (view.get_global_transform().affine_inverse() * card.get_global_transform() * foot.position).y
	for L: Dictionary in _layers:
		(L.cam as Camera3D).size = (L.host as Control).size.y
	for i in _fronds.size():
		var f: Dictionary = _fronds[i]
		var mi := _fern_nodes[i] as MeshInstance3D
		var vs: Vector2 = (_layers[int(f.layer)].host as Control).size
		var td: float = _t - float(f.delay)
		# up from behind the panel (or the card's edge), uncoiling; rolled up again and sunk back as the spring goes
		var up := smoothstep(T_UP, T_UP + 1.6, td) * (1.0 - smoothstep(T_DOWN, T_DOWN + 1.6, _t))
		mi.visible = up > 0.0
		if up <= 0.0: continue
		var u := 0.06 + 0.94 * _ease(clampf((td - T_OPEN) / T_OPEN_D, 0.0, 1.0))
		u = lerpf(u, 0.1, go)
		# (15.12) touched: it starts, rolls up quick into its crozier, waits, and slowly opens again
		var ck := _curl_k(f)
		u = lerpf(u, minf(u, 0.14), ck)
		if test_u >= 0.0:
			u = test_u
			up = 1.0
		var length: float = float(f.len)
		var shown := length * (0.45 + 0.55 * u)   # (the coil's height, not its length, is what stands up)
		var foot_y: float = (float(f.y) if f.has("y") else ptop + 12.0) if int(f.layer) == 0 else vs.y + 8.0
		var a0: float = -float(f.lean) * (1.0 if f.has("y") else 0.6)
		# (it comes out the way it grows from behind what hides its foot: the panel, the card's edge, the frame)
		var base := Vector2(float(f.x), foot_y) + Vector2(sin(a0), cos(a0)) * shown * (1.0 - up) * 1.1
		var w3 := Vector3(base.x - vs.x * 0.5, vs.y * 0.5 - base.y, float(f.get("z", 0.0)))
		var sd: float = float(f.side)
		# seen from its side while it is rolled (the spiral shows), turning its face to us as it opens
		var yaw := sd * lerpf(1.3, 0.45 * float(f.get("yaw_k", 1.0)), smoothstep(0.2, 0.9, u))
		var lean: float = a0 - sin(_age * 0.9 + float(f.seed)) * 0.04 * u
		if f.has("curl"):
			var ct: float = _age - float(f.curl)
			lean += sin(ct * 38.0) * 0.06 * exp(-ct * 5.0)
		# where it stands on the screen, for a finger to find it (its host's points: foot, tip)
		f["hit_a"] = base
		f["hit_b"] = base + Vector2(-sin(lean), -cos(lean)) * shown * up
		mi.transform = Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * length), w3)
		mi.set_instance_shader_parameter("unroll", u)
		mi.set_instance_shader_parameter("side", 1.0)
		mi.set_instance_shader_parameter("carbon", go)
		mi.set_instance_shader_parameter("tint", _green(float(f.seed)))

# (15.12, «shades of green, more natural») a green of its own for each frond and sprout: fresh yellow-green, deep
# shade green, a cool bluish one, an olive going bronze — and a little apart within each
const GREENS := [Color(1.3, 1.22, 0.55), Color(0.6, 0.85, 0.58), Color(0.68, 0.92, 1.12), Color(1.25, 0.92, 0.48), Color(1.0, 1.0, 1.0)]

static func _green(seed: float) -> Color:
	var h := fposmod(sin(seed * 12.9898) * 43758.5453, 1.0)
	var h2 := fposmod(sin(seed * 78.233 + 1.7) * 24634.634, 1.0)
	var a: Color = GREENS[int(h * GREENS.size()) % GREENS.size()]
	var b: Color = GREENS[int(h2 * GREENS.size()) % GREENS.size()]
	return a.lerp(b, h2 * 0.35) * lerpf(0.8, 1.15, fposmod(h * 7.31, 1.0))

## a frond's curl from a touch: up fast (0.25 s), held, then open again slowly (1.8 s)
func _curl_k(f: Dictionary) -> float:
	if not f.has("curl"): return 0.0
	var ct: float = _age - float(f.curl)
	return smoothstep(0.0, 0.25, ct) * (1.0 - smoothstep(1.1, 2.9, ct))

# ---------------------------------------------------------------- touches: a frond, a held finger

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or _fronds.is_empty(): return
	var down := (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch
	if down:
		var pressed: bool = e.is_pressed()
		var now := Time.get_ticks_msec()
		var gp: Vector2 = (e as InputEventMouseButton).global_position if e is InputEventMouseButton else (e as InputEventScreenTouch).position
		if pressed:
			if _press_ms >= 0 and now - _press_ms < 60: return
			_press_ms = now
			var fi := _frond_at(gp)
			if fi >= 0:
				var fd: Dictionary = _fronds[fi]
				if not fd.has("curl") or _age - float(fd.curl) > 2.2:
					fd["curl"] = _age
					Sfx.play("deer_gust")
					Sfx.buzz(12)
				get_viewport().set_input_as_handled()
				_hold_ms = -1
				return
			# a finger on the stone itself, while it is stone: hold it and the spring comes
			if view.get_global_rect().has_point(gp) and not info.get_global_rect().has_point(gp) and _go_k() > 0.5:
				_hold_ms = now
				_hold_at = gp
		else:
			_hold_ms = -1
	elif _hold_ms >= 0:
		var mp := Vector2.INF
		if e is InputEventMouseMotion: mp = (e as InputEventMouseMotion).global_position
		elif e is InputEventScreenDrag: mp = (e as InputEventScreenDrag).position
		if mp != Vector2.INF and mp.distance_to(_hold_at) > 14.0: _hold_ms = -1   # (it turns the stone, it is no hold)

func _test_snap(tag: String, after: float) -> void:
	await get_tree().create_timer(after).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://spring_%s.png" % tag)

func _test_press(gp: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	# (the window's own pixels: the engine maps them back to the canvas)
	var wp := get_viewport().get_screen_transform() * gp
	ev.position = wp
	ev.global_position = wp
	Input.parse_input_event(ev)

## which frond is under this screen point (-1: none)
func _frond_at(gp: Vector2) -> int:
	var best := -1
	var bd := 18.0
	for i in _fronds.size():
		var f: Dictionary = _fronds[i]
		if not f.has("hit_a") or not (_fern_nodes[i] as Node3D).visible: continue
		var host := _layers[int(f.layer)].host as Control
		var lp := host.get_global_transform().affine_inverse() * gp
		var q := Geometry2D.get_closest_point_to_segment(lp, f.hit_a, f.hit_b)
		var d := lp.distance_to(q)
		if d < bd:
			bd = d
			best = i
	return best

func _drive_hold(dt: float) -> void:
	if _hold_ms < 0:
		_hold_k = maxf(0.0, _hold_k - dt * 3.0)
		return
	_hold_k = clampf((Time.get_ticks_msec() - _hold_ms) / (HOLD * 1000.0), 0.0, 1.0)
	if _hold_k >= 1.0:
		# the spring, now: the cycle moved so it begins this moment
		var start := test_at if test_at >= 0.0 else 1.0
		_shift = _age - start
		_called = true
		_t = 0.0
		_hold_ms = -1
		_woke = false
		Sfx.buzz(25)

static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 2.2)

# ---------------------------------------------------------------- the spores

func _spore_puff() -> void:
	if not is_instance_valid(view): return
	Sfx.play("den_spray")
	var src := _src()
	var spots := _free_spots(SPROUTS)
	for i in SPORES:
		var tgt: Vector2
		var sprout := i < spots.size() and _sprouts.size() + i < SPROUTS * 2
		if sprout: tgt = spots[i][0]
		else: tgt = src + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 220.0)
		var ctrl := src.lerp(tgt, 0.4) + Vector2(_rng.randf_range(-60.0, 60.0), _rng.randf_range(-110.0, -30.0))
		_spores.append({a = src, c = ctrl, b = tgt, t = -_rng.randf_range(0.0, 0.35), dur = _rng.randf_range(1.1, 2.0),
			r = _rng.randf_range(1.5, 2.6), sprout = sprout, seed = _rng.randf() * 10.0, len = float(spots[i][1]) if sprout else 0.0})

## the panel's words and buttons, in the card's points, grown by g
func _word_rects(g: float) -> Array:
	var out := []
	for n in info.find_children("*", "", true, false):
		if (n is Label or n is Button) and (n as Control).is_visible_in_tree():
			var c := n as Control
			out.append((card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).grow(g))
	return out

## where a spore may settle and sprout, its shoot's foot always hidden (15.12, «hide it behind the buttons, out of the
## panel's bottom — at least two ways»): just under a button's top edge (the button over it), or below the panel's bottom
## edge (the panel clips it) in a gap between the buttons or at a corner. [point, its length]
func _free_spots(want: int) -> Array:
	var out := []
	var ig := _info_rect()
	var to_c := card.get_global_transform().affine_inverse()
	var btns: Array = []
	for n in info.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree(): btns.append(to_c * b.get_global_transform() * Rect2(Vector2.ZERO, b.size))
	btns.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	# the gaps along the bottom: at the corners and between the buttons
	var gaps: Array = []
	var x0 := ig.position.x + Reveal.CARD_PAD
	for r: Rect2 in btns:
		if r.position.x - x0 > 6.0: gaps.append(Vector2(x0, r.position.x))
		x0 = r.end.x
	if ig.end.x - Reveal.CARD_PAD - x0 > 6.0: gaps.append(Vector2(x0, ig.end.x - Reveal.CARD_PAD))
	var tries := 0
	while out.size() < want and tries < 120:
		tries += 1
		var p: Vector2
		var length: float
		if not btns.is_empty() and (_rng.randf() < 0.55 or gaps.is_empty()):
			var r: Rect2 = btns[_rng.randi() % btns.size()]
			p = Vector2(_rng.randf_range(r.position.x + 14.0, r.end.x - 14.0), r.position.y + 12.0)
			length = 12.0 + _rng.randf_range(24.0, 46.0)
		else:
			var g: Vector2 = gaps[_rng.randi() % gaps.size()]
			p = Vector2(_rng.randf_range(g.x + 2.0, g.y - 2.0), ig.end.y + 6.0)
			length = (ig.end.y - (btns[0] as Rect2).position.y if not btns.is_empty() else 40.0) + _rng.randf_range(18.0, 40.0)
		var ok := true
		for q: Array in out:
			if (q[0] as Vector2).distance_to(p) < 18.0: ok = false
		for s: Dictionary in _sprouts:
			if (s.at as Vector2).distance_to(p) < 14.0: ok = false
		if ok: out.append([p, length])
	return out

func _drive_spores(dt: float, _src_p: Vector2, go: float) -> void:
	RenderingServer.canvas_item_clear(_ci_top)
	# (this layer is the card's child: in the card's own points)
	RenderingServer.canvas_item_set_transform(_ci_top, (get_global_transform().affine_inverse() * card.get_global_transform()))
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var keep := []
	for s: Dictionary in _spores:
		s.t = float(s.t) + dt
		var x: float = float(s.t) / float(s.dur)
		if x < 0.0:
			keep.append(s)
			continue
		if x >= 1.0:
			if s.sprout and _sprouts.size() < SPROUTS * 2:
				_sprouts.append({at = s.b, t = 0.0, seed = float(s.seed), len = float(s.len),
					side = 1.0 if _rng.randf() < 0.5 else -1.0, lean = _rng.randf_range(-0.9, 0.9)})
			continue
		keep.append(s)
		var e := 1.0 - pow(1.0 - x, 2.0)
		var p := (s.a as Vector2).lerp(s.c, e).lerp((s.c as Vector2).lerp(s.b, e), e)
		p += Vector2(sin(_age * 3.0 + float(s.seed)), cos(_age * 2.3 + float(s.seed) * 1.7)) * 3.0 * x
		var a := smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(0.85, 1.0, x) * (0.0 if s.sprout else 1.0))
		_dot(verts, cols, idx, p, float(s.r) * 3.2, Color(1.0, 0.72, 0.3, 0.16 * a))
		_dot(verts, cols, idx, p, float(s.r), Color(1.0, 0.78, 0.4, 0.95 * a))
	_spores = keep
	if idx.size() > 0: RenderingServer.canvas_item_add_triangle_array(_ci_top, idx, verts, cols)
	# the sprouts: a young shoot of bracken out of each — a scan of a real one (shoot.png, fern_sprite.py), rising from
	# where the spore settled, swaying; stone with the rest as the spring goes
	RenderingServer.canvas_item_clear(_ci_low)
	RenderingServer.canvas_item_set_transform(_ci_low, _low.get_global_transform().affine_inverse() * card.get_global_transform())
	var tex := Keep.res(SHOOT) as Texture2D
	var tsz := tex.get_size()
	var live := []
	for s: Dictionary in _sprouts:
		s.t = float(s.t) + dt
		var gone: float = go if _t >= 0.0 and _t > T_GO else 0.0
		# (as the spring goes they draw back down behind what hides their feet, slowly — then they are gone)
		var sink := smoothstep(T_DOWN, T_DOWN + 2.2, _t) if _t >= 0.0 and float(s.t) > 2.5 else 0.0
		if sink >= 1.0: continue
		live.append(s)
		var up := _ease(clampf((float(s.t) - 0.3) / 2.2, 0.0, 1.0)) * (1.0 - sink)
		if up <= 0.0: continue
		var h: float = float(s.len) * up
		var w := h * tsz.x / tsz.y
		var at: Vector2 = s.at
		var lean: float = float(s.lean) * 0.25 + sin(_age * 1.3 + float(s.seed)) * 0.05
		var xf := Transform2D(lean, at)
		RenderingServer.canvas_item_add_set_transform(_ci_low, xf)
		var g0 := _green(float(s.seed) + 3.0)
		var c := Color(0.95 * g0.r, 1.12 * g0.g, 0.82 * g0.b)
		c = Color(c.get_luminance() * 1.02, c.get_luminance(), c.get_luminance() * 0.88).lerp(c, 0.62).lerp(Color(0.16, 0.15, 0.14), gone)
		c.a = smoothstep(0.0, 0.15, up)
		# (15.12, «its foot always hidden, as under a layer»: it fades out down to the point it comes from, a little
		# below it — never a cut-off stem standing on the brass or the slate)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cs := PackedColorArray()
		var ii := PackedInt32Array()
		var rows := [[0.0, 1.0], [0.62, 1.0], [0.82, 0.35], [1.0, 0.0]]
		for r in rows.size():
			var v: float = rows[r][0]
			var a_: float = rows[r][1]
			var y := -h + v * (h + 4.0)
			pts.append_array([Vector2(-w * 0.5, y), Vector2(w * 0.5, y)])
			uvs.append_array([Vector2(0, v), Vector2(1, v)])
			cs.append_array([Color(c, c.a * a_), Color(c, c.a * a_)])
			if r > 0:
				var b0 := (r - 1) * 2
				ii.append_array([b0, b0 + 1, b0 + 2, b0 + 1, b0 + 3, b0 + 2])
		RenderingServer.canvas_item_add_triangle_array(_ci_low, ii, pts, cs, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	RenderingServer.canvas_item_add_set_transform(_ci_low, Transform2D.IDENTITY)
	_sprouts = live

static func _dot(verts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, p: Vector2, r: float, c: Color) -> void:
	var base_i := verts.size()
	verts.append(p)
	cols.append(c)
	for i in 8:
		verts.append(p + Vector2.from_angle(i * TAU / 8.0) * r)
		cols.append(Color(c, 0.0))
	for i in 8:
		idx.append_array([base_i, base_i + 1 + i, base_i + 1 + (i + 1) % 8])
