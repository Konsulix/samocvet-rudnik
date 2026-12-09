class_name CardCandle
extends Control
## (9.12) The burning candle on a skull (SpecSkullFx._candle) is the card's only light at first — and candles stand all
## over the card: on the buttons' tops, on the brass band over the panel, at the frame's corners, each in its own pool
## of melted wax that runs down over the edge; tall tapers, stubs, a twin-wicked one, one bent over, a cluster of three.
## The card is night: each lit candle opens it round itself, its light on the brass and the words, the words throwing
## shadows that tremble with its flame. Now and then a draught crosses the card and blows them out, one after another,
## smoke curling off the wicks; a quick sweep of a finger blows out those it passes. They are lit again only by hand:
## take a flame from the skull's candle, or from one still burning — it burns on the finger's tip — and touch a wick.
## Nothing on the card says so.

const PX := 2.5               # the candles' layer: its pixels a point
const PITCH := 0.32           # the camera's look down on them (their tops' craters seen)
const MARGIN := 40.0
const MARGIN_TOP := 70.0
const NIGHT := 0.86
const REACH := 70.0           # a candle's light on the card, in points
const GUST_EVERY := Vector2(20.0, 30.0)
const GUST_T := 1.1           # a draught crosses the card in this long
const PICK_R := 24.0          # how near a flame a finger must press to take it
const WICK_R := 16.0          # how near a wick the flame on a finger must come to light it

static var test_gust := 0.0   # a test key (-- candle_gust=S): a draught every S s, the first after S
static var test_relight := 0.0  # a test key (-- candle_relight=S): at S s a finger takes the skull's flame and draws
								# it over every wick that is out (real mouse events)
var _path := []                 # (the test finger's way: card points, one a frame)
var _path_i := -1

var card: Control
var view: SpecView
var info: Control
var host: Node3D
var _tip := Vector3.ZERO      # the skull's own candle's flame, in its find's space
var _wax := Color(0.93, 0.88, 0.74)
var _vp: SubViewport
var _cam: Camera3D
var _rect: TextureRect
var _bbc: BackBufferCopy
var _shadow: ColorRect
var _night: ColorRect
var _glow: ColorRect
var _flames: ColorRect
var _smoke: Control
var _cs := []                 # the candles: {spot, kind, h, r, flames: [offset x], lit [], k [], lean [], node, lights [], seed}
var _wisps := []              # smoke off a wick just blown out: {p, t, seed}
var _t := 0.0
var _gust := -1.0
var _gust_dir := 1.0
var _next_gust := 12.0
var _carry := false
var _carry_at := Vector2.ZERO
var _carry_k := 0.0
var _last := Vector2.INF
var _last_t := 0.0
var _down := false
var _crackle: AudioStreamPlayer
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "candle" or card_.has_meta("candle_card"): return
	var h: Node3D = null
	for n in [p] + p.find_children("*", "Node3D", true, false):
		if (n as Node).has_meta("candle"):
			h = n
			break
	if h == null: return
	card_.set_meta("candle_card", true)
	var cc := CardCandle.new()
	cc.card = card_
	cc.view = view_
	cc.info = info_
	cc.host = h
	var m: Dictionary = h.get_meta("candle")
	cc._tip = m.tip
	cc._wax = m.wax
	p.set_meta("candle_tap", true)
	card_.add_child(cc)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	rng.randomize()
	_next_gust = test_gust if test_gust > 0.0 else rng.randf_range(10.0, 16.0)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = _rect_of(preload("res://shaders/card_ff_shadow.gdshader"))
	_night = _rect_of(preload("res://shaders/card_ff_night.gdshader"))
	_glow = _rect_of(preload("res://shaders/card_ff_light.gdshader"))
	(_glow.material as ShaderMaterial).set_shader_parameter("lamp_k", 0.0)
	(_glow.material as ShaderMaterial).set_shader_parameter("gain", 0.3)
	var warm := Color(1.0, 0.62, 0.28)
	for r: ColorRect in [_night, _glow, _shadow]: (r.material as ShaderMaterial).set_shader_parameter("ff_col", warm)
	(_night.material as ShaderMaterial).set_shader_parameter("night", Color(0.02, 0.012, 0.008))
	_layer()
	_flames = _rect_of(preload("res://shaders/card_candle_flame.gdshader"))
	_smoke = Control.new()
	_smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke.draw.connect(_draw_smoke)
	add_child(_smoke)
	_crackle = AudioStreamPlayer.new()
	var cs := load("res://assets/audio/amb/fire/burn.ogg") as AudioStreamOggVorbis
	if cs:
		cs = cs.duplicate() as AudioStreamOggVorbis
		cs.loop = true
	_crackle.stream = cs
	_crackle.volume_db = -80.0
	add_child(_crackle)
	if not Save.d.get("mute", false): _crackle.play()
	_place.call_deferred()

func _rect_of(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	return r

## the candles' own 3D layer: its world in the card's points, a camera looking a little down on them
func _layer() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.46, 0.42)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 2000.0
	_vp.add_child(_cam)
	_cam.current = true
	# (a cold night light from above-left: a candle blown out stays wax, not a black stick)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.7, -0.6, 0.0)
	moon.light_color = Color(0.6, 0.66, 0.85)
	moon.light_energy = 0.45
	_vp.add_child(moon)
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)

## a card point (x right, y down) into the layer's world: the plane z = 0, its height stretched by the camera's tilt
func _w(p: Vector2) -> Vector3:
	return Vector3(p.x - card.size.x * 0.5, (card.size.y * 0.5 - p.y) / cos(PITCH), 0.0)

## the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## where the candles stand: on top of the buttons, on the brass band over the panel, at the panel's upper corners
func _place() -> void:
	if not is_instance_valid(info): return
	var to_card := card.get_global_transform().affine_inverse()
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	var spots := []   # [card point, the edge it stands by: how far wax can run down it]
	for n in info.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree(): continue
		var r: Rect2 = to_card * b.get_global_transform() * Rect2(Vector2.ZERO, b.size)
		var k := 1 + int(rng.randf() < 0.5)
		for i in k:
			spots.append([Vector2(r.position.x + r.size.x * rng.randf_range(0.15, 0.85) if k == 1 else r.position.x + r.size.x * (0.2 + 0.6 * i) + rng.randf_range(-6, 6), r.position.y + 1.0), 7.0, true])
	for i in 3:
		spots.append([Vector2(ig.position.x + ig.size.x * (0.18 + 0.32 * i) + rng.randf_range(-14, 14), ig.position.y - 1.0), 5.0, false])
	spots.append([Vector2(ig.position.x + 10.0, ig.position.y + 6.0), 8.0, false])
	spots.append([Vector2(ig.end.x - 10.0, ig.position.y + 6.0), 8.0, false])
	# (not two on one spot)
	var kept := []
	for s: Array in spots:
		var ok := true
		for q: Array in kept:
			if (q[0] as Vector2).distance_to(s[0]) < 24.0: ok = false
		if ok: kept.append(s)
	var kinds := ["taper", "taper", "stub", "stub", "twin", "bent", "cluster"]
	for i in kept.size():
		var s: Array = kept[i]
		var kind: String = kinds[rng.randi() % kinds.size()]
		# (9.12: on a button only the low ones — a tall one stood up over the panel's words)
		if s.size() > 2 and bool(s[2]): kind = ["stub", "stub", "twin", "cluster"][rng.randi() % 4]
		_cs.append(_candle(s[0], kind, float(s[1])))

## one candle: its body, its pool of wax, wax run down over the edge it stands by, its wicks
func _candle(at: Vector2, kind: String, edge: float) -> Dictionary:
	var c := {spot = at, kind = kind, seed = rng.randf() * 50.0}
	var wax := _wax.lerp(Color(0.95, 0.9, 0.78), rng.randf_range(0.0, 0.5)) if rng.randf() < 0.75 else Color(0.92, 0.86, 0.7)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = wax
	mat.roughness = 0.62
	mat.rim_enabled = true
	mat.rim = 0.5
	mat.rim_tint = 0.6
	# (wax lets light through: a little of its own glow from inside, more near a flame — _process)
	mat.emission_enabled = true
	mat.emission = wax * Color(1.0, 0.6, 0.3)
	mat.emission_energy_multiplier = 0.0
	c.mat = mat
	var node := Node3D.new()
	_vp.add_child(node)
	node.position = _w(at)
	c.node = node
	var bodies := []   # [x offset, height, radius, bend]
	match kind:
		"taper": bodies = [[0.0, rng.randf_range(36, 50), rng.randf_range(3.2, 4.2), 0.0]]
		"stub": bodies = [[0.0, rng.randf_range(12, 20), rng.randf_range(7, 9), 0.0]]
		"twin": bodies = [[0.0, rng.randf_range(18, 26), rng.randf_range(9, 11), 0.0]]
		"bent": bodies = [[0.0, rng.randf_range(32, 42), rng.randf_range(3.2, 4.0), rng.randf_range(7, 12) * (1.0 if rng.randf() < 0.5 else -1.0)]]
		"cluster": bodies = [[-7.0, rng.randf_range(10, 16), 4.5, 0.0], [5.0, rng.randf_range(18, 26), 4.0, 0.0], [0.5, rng.randf_range(6, 10), 4.0, 0.0]]
	var flames := []
	var span := 0.0
	for bd: Array in bodies:
		var mi := MeshInstance3D.new()
		mi.mesh = _body_mesh(float(bd[1]), float(bd[2]), float(bd[3]), rng.randf() * 20.0)
		mi.material_override = mat
		mi.position = Vector3(float(bd[0]), 0, 0)
		node.add_child(mi)
		var top := Vector2(float(bd[0]) + float(bd[3]), float(bd[1]))
		if kind == "twin":
			flames.append(top + Vector2(-float(bd[2]) * 0.45, 0))
			flames.append(top + Vector2(float(bd[2]) * 0.45, 0))
		else: flames.append(top)
		span = maxf(span, absf(float(bd[0])) + float(bd[2]))
		# its wick
		for fx in ([top.x - float(bd[2]) * 0.45, top.x + float(bd[2]) * 0.45] if kind == "twin" else [top.x]):
			var wk := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.45
			wm.bottom_radius = 0.6
			wm.height = 4.0
			wm.radial_segments = 6
			wk.mesh = wm
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color(0.06, 0.04, 0.03)
			wk.material_override = wmat
			wk.position = Vector3(float(fx), float(bd[1]) + 0.6, 0)
			node.add_child(wk)
	# the pool of wax round its foot, and wax run over the edge, hanging down in front
	var pool := MeshInstance3D.new()
	pool.mesh = _pool_mesh(span * rng.randf_range(1.5, 2.1) + 3.0, rng.randf() * 20.0)
	pool.material_override = mat
	node.add_child(pool)
	for k in 1 + rng.randi() % 2:
		var dr := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		var len := rng.randf_range(2.0, edge)
		cap.radius = rng.randf_range(1.8, 2.8)
		cap.height = len + cap.radius * 2.0
		cap.radial_segments = 8
		cap.rings = 2
		dr.mesh = cap
		dr.material_override = mat
		dr.position = Vector3(rng.randf_range(-span, span) * 0.9, -len * 0.5 + 0.5, span * 0.6 + 1.0)
		node.add_child(dr)
	c.flames = flames
	c.lit = []
	c.k = []
	c.lean = []
	c.lights = []
	c.lit_t = []
	for f: Vector2 in flames:
		c.lit.append(true)
		c.lit_t.append(-10.0)
		c.k.append(1.0)
		c.lean.append(0.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.35)
		l.omni_range = 34.0
		l.omni_attenuation = 1.4
		l.position = Vector3(f.x, f.y + 6.0, 6.0)
		node.add_child(l)
		c.lights.append(l)
	return c

## a candle's body, lathed: a lumpy taper, wax drips run down its side from the rim, the top a shallow crater with a
## ragged rim; bent: its top swept aside (a candle sagged in the heat)
func _body_mesh(h: float, r: float, bend: float, sd: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	var rings := 14
	var drips := []
	for k in 3 + int(fmod(sd * 7.0, 3.0)):
		drips.append([fmod(sd * (k + 1) * 2.399, TAU), h * (0.25 + 0.6 * fmod(sd * (k + 3) * 0.618, 1.0)), r * (0.18 + 0.12 * fmod(sd * k * 1.3, 1.0))])
	var pt := func(ri: int, a: float) -> Vector3:
		var y := h * float(ri) / float(rings)
		var rr := r * (1.0 - 0.04 * float(ri) / float(rings)) * (1.0 + 0.05 * sin(a * 3.0 + sd + y * 0.3))
		for d: Array in drips:
			var da := absf(wrapf(a - float(d[0]), -PI, PI))
			if y > h - float(d[1]):
				var tip := clampf((y - (h - float(d[1]))) / 3.0, 0.0, 1.0)
				rr += float(d[2]) * exp(-da * da / 0.06) * tip
		var u := y / h
		return Vector3(cos(a) * rr + bend * u * u, y, sin(a) * rr)
	for ri in rings:
		for si in seg:
			var a0 := TAU * si / seg
			var a1 := TAU * (si + 1) / seg
			var p00: Vector3 = pt.call(ri, a0)
			var p01: Vector3 = pt.call(ri, a1)
			var p10: Vector3 = pt.call(ri + 1, a0)
			var p11: Vector3 = pt.call(ri + 1, a1)
			for v: Vector3 in [p00, p10, p11, p00, p11, p01]: st.add_vertex(v)
	# the top: a ragged rim, down into a shallow crater round the wick
	var c := Vector3(bend, h - r * 0.22, 0)
	for si in seg:
		var a0 := TAU * si / seg
		var a1 := TAU * (si + 1) / seg
		var e0: Vector3 = pt.call(rings, a0) + Vector3(0, r * 0.12 * (0.5 + 0.5 * sin(a0 * 5.0 + sd)), 0)
		var e1: Vector3 = pt.call(rings, a1) + Vector3(0, r * 0.12 * (0.5 + 0.5 * sin(a1 * 5.0 + sd)), 0)
		var i0 := c + (e0 - c) * 0.6 + Vector3(0, -r * 0.05, 0)
		var i1 := c + (e1 - c) * 0.6 + Vector3(0, -r * 0.05, 0)
		var t0: Vector3 = pt.call(rings, a0)
		var t1: Vector3 = pt.call(rings, a1)
		for v: Vector3 in [t0, e0, e1, t0, e1, t1, e0, i0, i1, e0, i1, e1, i0, c, i1]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## a pool of wax round a candle's foot: a low lobed dome
func _pool_mesh(rad: float, sd: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	var c := Vector3(0, 1.6, 0)
	for si in seg:
		var a0 := TAU * si / seg
		var a1 := TAU * (si + 1) / seg
		var r0 := rad * (0.75 + 0.25 * sin(a0 * 3.0 + sd) + 0.1 * sin(a0 * 7.0 + sd * 2.0))
		var r1 := rad * (0.75 + 0.25 * sin(a1 * 3.0 + sd) + 0.1 * sin(a1 * 7.0 + sd * 2.0))
		var e0 := Vector3(cos(a0) * r0, 0.0, sin(a0) * r0 * 0.75)
		var e1 := Vector3(cos(a1) * r1, 0.0, sin(a1) * r1 * 0.75)
		var m0 := e0 * 0.65 + Vector3(0, 1.1, 0)
		var m1 := e1 * 0.65 + Vector3(0, 1.1, 0)
		for v: Vector3 in [e0, m0, m1, e0, m1, e1, m0, c, m1]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## a candle's flame on the card: its wick's top
func _flame_pt(c: Dictionary, i: int) -> Vector2:
	var f: Vector2 = (c.flames as Array)[i]
	var sp: Vector2 = c.spot
	return sp + Vector2(f.x, -(f.y + 2.5) * cos(PITCH))

func _skull_flame() -> Vector2:
	return _proj(host.global_transform * _tip)

func _blow(c: Dictionary, i: int, dir: float) -> void:
	if not bool((c.lit as Array)[i]): return
	(c.lit as Array)[i] = false
	(c.lean as Array)[i] = dir * 9.0
	_wisps.append({p = _flame_pt(c, i), t = 0.0, seed = rng.randf() * 10.0, dir = dir})
	Sfx.play("candle_out")

func _light(c: Dictionary, i: int) -> void:
	if bool((c.lit as Array)[i]): return
	(c.lit as Array)[i] = true
	(c.k as Array)[i] = 0.0
	(c.lit_t as Array)[i] = _t
	Sfx.play("candle_light")
	Sfx.buzz(12)

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not view.is_visible_in_tree() or not card.scale.is_equal_approx(Vector2.ONE): return
	var pos := Vector2.ZERO
	var down := _down
	var motion := false
	if ev is InputEventScreenTouch:
		pos = (ev as InputEventScreenTouch).position
		down = (ev as InputEventScreenTouch).pressed
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
		motion = true
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
		down = (ev as InputEventMouseButton).pressed
	elif ev is InputEventMouseMotion:
		if not _down: return
		pos = (ev as InputEventMouseMotion).position
		motion = true
	else: return
	var cp: Vector2 = card.get_global_transform().affine_inverse() * pos
	if not motion:
		if down and not _down:
			_down = true
			_last = cp
			_last_t = _t
			# a press on a flame takes it: the skull's own candle, or one still burning
			var near := cp.distance_to(_skull_flame()) < PICK_R
			for c: Dictionary in _cs:
				for i in (c.flames as Array).size():
					if bool((c.lit as Array)[i]) and cp.distance_to(_flame_pt(c, i)) < PICK_R: near = true
			if near:
				_carry = true
				_carry_at = cp
				_carry_k = 0.0
				Sfx.play("candle_take")
				get_viewport().set_input_as_handled()
		elif not down and _down:
			_down = false
			if _carry:
				_carry = false
				_wisps.append({p = _carry_at, t = 0.0, seed = rng.randf() * 10.0, dir = 0.0})
				get_viewport().set_input_as_handled()
		return
	if _carry:
		_carry_at = cp
		for c: Dictionary in _cs:
			for i in (c.flames as Array).size():
				if not bool((c.lit as Array)[i]) and cp.distance_to(_flame_pt(c, i)) < WICK_R: _light(c, i)
		get_viewport().set_input_as_handled()
		return
	# a quick sweep of the finger: the flames it passes are blown out, leaning its way
	var dt := maxf(_t - _last_t, 0.001)
	var v := (cp - _last) / dt
	if v.length() > 650.0:
		for c: Dictionary in _cs:
			for i in (c.flames as Array).size():
				var fp := _flame_pt(c, i)
				if Geometry2D.get_closest_point_to_segment(fp, _last, cp).distance_to(fp) < 22.0:
					_blow(c, i, signf(v.x) if absf(v.x) > 1.0 else 1.0)
	_last = cp
	_last_t = _t

func _test_finger() -> void:
	if test_relight > 0.0 and _path_i < 0 and _t >= test_relight:
		var pts := [_skull_flame()]
		for c: Dictionary in _cs:
			for i in (c.flames as Array).size():
				if not bool((c.lit as Array)[i]): pts.append(_flame_pt(c, i))
		# (slowly between them: a finger drawn along, not thrown)
		for j in range(pts.size() - 1):
			var a: Vector2 = pts[j]
			var b: Vector2 = pts[j + 1]
			var n := maxi(2, int(a.distance_to(b) / 6.0))
			for k in n: _path.append(a.lerp(b, float(k) / float(n)))
		_path.append(pts[pts.size() - 1])
		_path_i = 0
	if _path_i < 0 or _path_i > _path.size(): return
	var g: Vector2 = card.get_global_transform() * (_path[mini(_path_i, _path.size() - 1)] as Vector2)
	var ev: InputEvent
	if _path_i == 0 or _path_i == _path.size():
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = _path_i == 0
		mb.position = g
		mb.global_position = g
		ev = mb
	else:
		var mm := InputEventMouseMotion.new()
		mm.position = g
		mm.global_position = g
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		ev = mm
	Input.parse_input_event(ev)
	_path_i += 1

func _process(dt: float) -> void:
	_test_finger()
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card) or not is_instance_valid(host):
		queue_free()
		return
	dt = minf(dt, 0.05)
	_t += dt
	position = Vector2.ZERO
	size = card.size
	var shown := view.is_visible_in_tree() and card.scale.is_equal_approx(Vector2.ONE)
	for r: Control in [_night, _glow, _flames, _smoke]:
		r.position = Vector2.ZERO
		r.size = card.size
	# the candles' layer: over the card and a margin round it
	_rect.position = -Vector2(MARGIN, MARGIN_TOP)
	_rect.size = card.size + Vector2(MARGIN * 2.0, MARGIN + MARGIN_TOP)
	var want := Vector2i((_rect.size * PX).round())
	if _vp.size != want: _vp.size = want
	_cam.size = _rect.size.y
	var up := Vector3(0, cos(PITCH), -sin(PITCH))
	var back := Vector3(0, sin(PITCH), cos(PITCH))
	_cam.transform = Transform3D(Basis(Vector3.RIGHT, up, back), back * 600.0 + up * (MARGIN_TOP - MARGIN) * 0.5)
	_rect.visible = shown
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	# a draught now and then: across the card from one side, blowing them out one after another as it passes
	if shown:
		_next_gust -= dt
		if _next_gust <= 0.0 and _gust < 0.0:
			_gust = 0.0
			_gust_dir = 1.0 if rng.randf() < 0.5 else -1.0
			_next_gust = test_gust if test_gust > 0.0 else rng.randf_range(GUST_EVERY.x, GUST_EVERY.y)
			Sfx.play("candle_gust")
	var front := -1e9
	if _gust >= 0.0:
		_gust += dt
		var u := _gust / GUST_T
		front = lerpf(-30.0, card.size.x + 30.0, u) if _gust_dir > 0.0 else lerpf(card.size.x + 30.0, -30.0, u)
		if u > 1.2: _gust = -1.0
	var flames: Array[Vector4] = []
	var flames2: Array[Vector2] = []
	var lights := []
	var lit_n := 0
	for c: Dictionary in _cs:
		var node: Node3D = c.node
		node.position = _w(c.spot)
		var any := false
		for i in (c.flames as Array).size():
			var fp := _flame_pt(c, i)
			var lit: bool = (c.lit as Array)[i]
			var k: float = (c.k as Array)[i]
			var lean: float = (c.lean as Array)[i]
			# the draught: it leans all it reaches; most go out as its front passes
			var g := 0.0
			if _gust >= 0.0:
				var d := (fp.x - front) * _gust_dir
				g = exp(-d * d / 900.0)
				if lit and absf(d) < 8.0 and not c.has("spared_%d" % i):
					if rng.randf() < 0.85: _blow(c, i, _gust_dir)
					else: c["spared_%d" % i] = true
			elif c.has("spared_%d" % i): c.erase("spared_%d" % i)
			lean = lerpf(lean, _gust_dir * 7.0 * g, minf(1.0, dt * 8.0))
			(c.lean as Array)[i] = lean
			# lit: up from nothing with a flare; out: gone at once (its smoke goes on)
			k = move_toward(k, 1.0 if lit else 0.0, dt * (4.0 if lit else 20.0))
			(c.k as Array)[i] = k
			var flick := 0.85 + 0.15 * sin(_t * 17.0 + float(c.seed) + i) * sin(_t * 6.3 + float(c.seed) * 2.0)
			# (a wick catching flares up, then settles)
			flick *= 1.0 + 0.5 * exp(-(_t - float((c.lit_t as Array)[i])) * 3.5)
			var h: float = 9.0 if String(c.kind) in ["taper", "bent"] else 11.0
			if lit or k > 0.02:
				flames.append(Vector4(fp.x, fp.y, h, k * flick))
				flames2.append(Vector2(lean, float(c.seed) + i * 7.0))
				lights.append(Vector4(fp.x, fp.y - h * 0.5, REACH, k * flick * (1.0 - g * 0.4)))
			var l: OmniLight3D = (c.lights as Array)[i]
			l.light_energy = 0.9 * k * flick
			if lit:
				any = true
				lit_n += 1
		(c.mat as StandardMaterial3D).emission_energy_multiplier = 0.08 if any else 0.0
	# the flame on a finger
	if _carry:
		_carry_k = move_toward(_carry_k, 1.0, dt * 6.0)
		flames.append(Vector4(_carry_at.x, _carry_at.y, 9.0, _carry_k))
		flames2.append(Vector2(0.0, 3.3))
		lights.append(Vector4(_carry_at.x, _carry_at.y - 4.0, REACH * 0.8, _carry_k))
	# the skull's own candle: its light on the card round the stone
	var sf := _skull_flame()
	lights.append(Vector4(sf.x, sf.y, REACH * 1.3, 0.9 + 0.1 * sin(_t * 11.0)))
	if flames.size() > 16: flames.resize(16)
	if flames2.size() > 16: flames2.resize(16)
	while flames.size() < 16:
		flames.append(Vector4.ZERO)
		flames2.append(Vector2.ZERO)
	var la: Array[Vector4] = []
	for l: Vector4 in lights: la.append(l)
	if la.size() > 16: la.resize(16)
	var nl := la.size()
	while la.size() < 16: la.append(Vector4.ZERO)
	var fm := _flames.material as ShaderMaterial
	fm.set_shader_parameter("card", card.size)
	fm.set_shader_parameter("fl", flames)
	fm.set_shader_parameter("fl2", flames2)
	fm.set_shader_parameter("nf", 16)
	fm.set_shader_parameter("now", _t)
	_flames.visible = shown
	var to_card := card.get_global_transform().affine_inverse()
	var vr: Rect2 = to_card * view.get_global_transform() * Rect2(Vector2.ZERO, view.size)
	for r: ColorRect in [_night, _glow]:
		r.visible = shown
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("lights", la)
		m.set_shader_parameter("nl", nl)
	(_night.material as ShaderMaterial).set_shader_parameter("win", Vector4(vr.position.x, vr.position.y, vr.size.x, vr.size.y))
	(_night.material as ShaderMaterial).set_shader_parameter("dark", NIGHT)
	(_night.material as ShaderMaterial).set_shader_parameter("win_dark", 0.35)
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	_shadow.position = ig.position
	_shadow.size = ig.size
	_shadow.visible = shown
	_bbc.visible = shown
	var sm := _shadow.material as ShaderMaterial
	sm.set_shader_parameter("org", ig.position)
	sm.set_shader_parameter("area", ig.size)
	sm.set_shader_parameter("lights", la)
	sm.set_shader_parameter("nl", nl)
	# smoke off the wicks just blown out
	for w: Dictionary in _wisps: w.t = float(w.t) + dt
	_wisps = _wisps.filter(func(w: Dictionary) -> bool: return float(w.t) < 2.6)
	_smoke.queue_redraw()
	if is_instance_valid(_crackle):
		var want_db := (-34.0 + 2.0 * minf(float(lit_n), 6.0)) if shown and lit_n > 0 else -80.0
		_crackle.volume_db = move_toward(_crackle.volume_db, want_db, dt * 30.0)

## a curl of smoke off a wick: a thin grey line rising and swaying, spreading and fading
func _draw_smoke() -> void:
	for w: Dictionary in _wisps:
		var t: float = w.t
		var p0: Vector2 = w.p
		var sd: float = w.seed
		var pts := PackedVector2Array()
		var n := 14
		for j in n:
			var u := float(j) / float(n - 1)
			var hgt := u * (14.0 + t * 26.0)
			var x := sin(u * 5.0 + t * 2.2 + sd) * (2.0 + u * 7.0) + float(w.dir) * u * 6.0
			pts.append(p0 + Vector2(x, -hgt))
		var a := (1.0 - smoothstep(0.6, 2.6, t)) * 0.45
		_smoke.draw_polyline(pts, Color(0.75, 0.72, 0.68, a), 1.6 + t * 1.2, true)
