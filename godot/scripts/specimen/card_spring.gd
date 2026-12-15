class_name CardSpring
extends Control
## (15.12) The fern's spring (SpecFern, fx "spring") and its card — not the deer's year of flowers: a fern's own
## spring, and back to stone.
##  - the info panel's slate is the fern's shale, and under its words lie the prints of the rest of its forest
##    (card_spring.gdshader: a frond, a horsetail, Annularia's star whorls, scale-tree bark) — carbon film;
##  - spring comes as a wave from the leaf on the stone: the prints green as it reaches them, light runs up their veins,
##    and from behind the panel's brass ribbon young fronds come up into the window as fiddleheads and uncoil, tip
##    last (the one move only a fern makes);
##  - then it goes: the green drains back to carbon, the fronds roll up and sink behind the panel, and for a moment the
##    panel's words are pressed into the stone too; a while of stone, and spring again. The leaf on the stone greens
##    and darkens with it (fern_film.gdshader `life`);
##  - a tap on the stone: a puff of rusty spores off the leaf, drifting out over the card; where one settles it
##    sprouts — a tiny green heart, and a fiddlehead uncoiling out of it.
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
const SPROUTS := 10

static var test_at := -1.0
static var test_tap := -1.0
static var test_u := -1.0     # a test: the fronds up and held this far unrolled (`spring_u=U`)

var card: Control
var view: SpecView
var info: Control
var root: Node3D
var _slate: ColorRect
var _fronds_layer: Control
## the fronds: scans of a real one in their own 3D layers (fern_frond.gdshader rolls them up) — [0] in the stone's
## window, under the panel, the clumps coming up from behind its ribbon; [1] in the panel, over its slate and under its
## words, the clumps coming up from the card's bottom edge: {vp, cam, tr, host}
var _layers: Array = []
var _bottom: Control
var _fern_mats: Array = []
var _fern_nodes: Array = []
const PX := 2.5
const FROND_MESH := ["res://assets/specimen/fern3d/frond_a.obj", "res://assets/specimen/fern3d/frond_b.obj"]
var _ci_top: RID        # the spores and sprouts
var _age := 0.0
var _t := -1.0          # in the cycle; < 0 before the first spring
var _imps: Array = []   # [pos, size, turn, kind, seed]
var _fronds: Array = []
var _spores: Array = []
var _sprouts: Array = []
var _rng := RandomNumberGenerator.new()
var _labels: Array = []   # [label, modulate it had]
var _tapped_at := -1.0
var _pressed := false
var _woke := false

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
	_rng.seed = hash(root.get_instance_id()) if test_at < 0.0 else 7
	# the prints in the panel's slate: over the slate (its first child), under its words
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	_slate = ColorRect.new()
	_slate.color = Color.WHITE
	_slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_spring.gdshader")
	m.set_shader_parameter("prints", Keep.res("res://assets/specimen/fern3d/prints.png"))
	_slate.material = m
	hold.add_child(_slate)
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
	_ci_top = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_top, get_canvas_item())
	view.tapped.connect(_spore_puff)
	tree_exiting.connect(func() -> void:
		RenderingServer.free_rid(_ci_top)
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
	var ig := _info_rect()
	_imps.clear()
	# (15.12, «looks bad»: big prints under the words read as a green smudge) three, smaller, each where it covers the
	# fewest words — often at the panel's edge and running off it, as a print on a slab broken off does
	var words := _word_rects(2.0)
	var kinds := [0, 1, 2, 3, 4, 5]
	kinds.shuffle()
	for k in 3:
		var best: Array = []
		var best_s := INF
		for t in 70:
			var sz := _rng.randf_range(70.0, 100.0)
			var at := Vector2(_rng.randf_range(ig.position.x - 10.0, ig.end.x + 10.0), _rng.randf_range(ig.position.y + 6.0, ig.end.y + 10.0))
			var turn := _rng.randf_range(-1.2, 1.2) + (PI if _rng.randf() < 0.3 else 0.0)
			var dir := Vector2(sin(turn), -cos(turn))
			var sc := 0.0
			# (its length sampled along: how much of it lies on a word, how much off the panel)
			for j in 9:
				var q := at + dir * sz * (float(j) / 8.0 - 0.5)
				for r: Rect2 in words:
					if r.has_point(q): sc += 1.0
				if not ig.has_point(q): sc += 0.8
			for o: Array in _imps:
				if (o[0] as Vector2).distance_to(at) < (float(o[1]) + sz) * 0.42: sc += 20.0
			if sc < best_s:
				best_s = sc
				best = [at, sz, turn, float(kinds[k]), _rng.randf() * 10.0]
		_imps.append(best)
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
	if _imps.is_empty() and info.size.y > 40.0: _lay_out()
	if _imps.is_empty(): return
	var start := test_at if test_at >= 0.0 else 1.0
	if _age >= start:
		_t = fmod(_age - start, CYCLE)
		if _t < dt * 1.5 and not _woke:
			_woke = true
			Sfx.play("ff_chime")
		if _t > T_WAKE + 1.0: _woke = false
	if test_tap >= 0.0 and _age >= test_tap and _tapped_at < 0.0:
		_tapped_at = _age
		_spore_puff()
	var go := _go_k()
	var src := _src()
	# the panel's prints: alive as the wave reaches them, back to carbon as the spring goes
	var ig := _info_rect()
	var pa: Array = []
	var pb: Array = []
	for o: Array in _imps:
		var lv := 0.0
		if _t >= 0.0:
			var r := (_t - T_WAKE) * WAVE
			lv = clampf((r - (o[0] as Vector2).distance_to(src)) / 90.0, 0.0, 1.0) * (1.0 - go)
		pa.append(Vector4((o[0] as Vector2).x, (o[0] as Vector2).y, float(o[1]), float(o[2])))
		pb.append(Vector4(float(o[3]), float(o[4]), lv, 0.0))
	while pa.size() < 8:
		pa.append(Vector4.ZERO)
		pb.append(Vector4.ZERO)
	var press := _press_k()
	_slate.position = ((_slate.get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
	_slate.size = card.size
	var m := _slate.material as ShaderMaterial
	m.set_shader_parameter("card", card.size)
	m.set_shader_parameter("panel", Vector4(ig.position.x, ig.position.y, ig.end.x, ig.end.y))
	m.set_shader_parameter("panel_r", Reveal.INFO_R)
	m.set_shader_parameter("imp", pa)
	m.set_shader_parameter("imp2", pb)
	m.set_shader_parameter("n", _imps.size())
	m.set_shader_parameter("t", _age)
	m.set_shader_parameter("press", press)
	# the leaf on the stone greens and darkens with the spring
	var life := 0.0
	if _t >= 0.0: life = smoothstep(T_WAKE, T_WAKE + 0.8, _t) * (1.0 - go)
	for sm in root.get_meta("spring_mats", []):
		if sm is ShaderMaterial: (sm as ShaderMaterial).set_shader_parameter("life", life)
	var lamp := root.get_meta("spring_lamp", null) as OmniLight3D
	if is_instance_valid(lamp): lamp.light_energy = 0.3 * (0.2 + 0.8 * life)
	_press_words(press)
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
		mi.transform = Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * length), w3)
		mi.set_instance_shader_parameter("unroll", u)
		mi.set_instance_shader_parameter("side", 1.0)
		mi.set_instance_shader_parameter("carbon", go)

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
		if sprout: tgt = spots[i]
		else: tgt = src + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 220.0)
		var ctrl := src.lerp(tgt, 0.4) + Vector2(_rng.randf_range(-60.0, 60.0), _rng.randf_range(-110.0, -30.0))
		_spores.append({a = src, c = ctrl, b = tgt, t = -_rng.randf_range(0.0, 0.35), dur = _rng.randf_range(1.1, 2.0),
			r = _rng.randf_range(1.5, 2.6), sprout = sprout, seed = _rng.randf() * 10.0})

## the panel's words and buttons, in the card's points, grown by g
func _word_rects(g: float) -> Array:
	var out := []
	for n in info.find_children("*", "", true, false):
		if (n is Label or n is Button) and (n as Control).is_visible_in_tree():
			var c := n as Control
			out.append((card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).grow(g))
	return out

## where a spore may settle and sprout: the panel's slate between its words (not on a word or a button; on the brass
## round the window they read as sticks)
func _free_spots(want: int) -> Array:
	var out := []
	var ig := _info_rect()
	var keep := []
	for n in info.find_children("*", "", true, false):
		if (n is Label or n is Button) and (n as Control).is_visible_in_tree():
			var c := n as Control
			keep.append((card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)).grow(4.0))
	var vx0: float = (card.get_global_transform().affine_inverse() * view.get_global_transform() * Vector2.ZERO).x
	var tries := 0
	while out.size() < want and tries < 200:
		tries += 1
		var p: Vector2
		var ok := true
		var on_rib := 0
		for q: Vector2 in out:
			if q.y < ig.position.y: on_rib += 1
		for sp: Dictionary in _sprouts:
			if (sp.at as Vector2).y < ig.position.y: on_rib += 1
		if on_rib < 4 and _rng.randf() < 0.6:
			# (most along the brass ribbon over the panel: they come up into the stone's window, clear of the words —
			# not where the big fronds stand)
			p = Vector2(_rng.randf_range(ig.position.x + Reveal.INFO_R + 6.0, ig.end.x - Reveal.INFO_R - 6.0), ig.position.y - 2.5)
			for f: Dictionary in _fronds:
				if int(f.layer) == 0 and absf(p.x - (vx0 + float(f.x))) < 34.0: ok = false
		else:
			p = Vector2(_rng.randf_range(ig.position.x + 12.0, ig.end.x - 12.0), _rng.randf_range(ig.position.y + 44.0, ig.end.y - 10.0))
		# (the shoot rises from it: none of its height on a word)
		for r: Rect2 in keep:
			for k in 5:
				if r.has_point(p - Vector2(0, k * 9.0)): ok = false
		for q: Vector2 in out:
			if q.distance_to(p) < 30.0: ok = false
		for s: Dictionary in _sprouts:
			if (s.at as Vector2).distance_to(p) < 16.0: ok = false
		if ok: out.append(p)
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
				_sprouts.append({at = s.b, t = 0.0, seed = float(s.seed), len = _rng.randf_range(26.0, 58.0),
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
	var tex := Keep.res(SHOOT) as Texture2D
	var tsz := tex.get_size()
	var live := []
	for s: Dictionary in _sprouts:
		s.t = float(s.t) + dt
		var gone: float = go if _t >= 0.0 and _t > T_GO else 0.0
		if float(s.t) > 40.0 or (_t > T_DOWN + 1.5 and float(s.t) > 2.0): continue
		live.append(s)
		var up := _ease(clampf((float(s.t) - 0.3) / 2.2, 0.0, 1.0))
		if up <= 0.0: continue
		var h: float = float(s.len) * up
		var w := h * tsz.x / tsz.y
		var at: Vector2 = s.at
		var lean: float = float(s.lean) * 0.4 + sin(_age * 1.3 + float(s.seed)) * 0.05
		var xf := Transform2D(lean, at)
		RenderingServer.canvas_item_add_set_transform(_ci_top, xf)
		var c := Color(0.95, 1.12, 0.82).lerp(Color(0.16, 0.15, 0.14), gone)
		c.a = smoothstep(0.0, 0.15, up)
		RenderingServer.canvas_item_add_texture_rect(_ci_top, Rect2(Vector2(-w * 0.5, -h), Vector2(w, h)), tex.get_rid(), false, c)
	RenderingServer.canvas_item_add_set_transform(_ci_top, Transform2D.IDENTITY)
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
