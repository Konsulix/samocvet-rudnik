class_name CardLevitate
extends Control
## Levitation (SpecLegend.levitate: shards of glass circling the stone) takes the whole card with it:
##  1. the card itself floats — it rises and sinks, leans a little, and its soft shadow under it widens and pales as
##     it rises;
##  2. shards of the stone's glass (the same shapes, the same glass) circle the whole card on a tilted ring — behind it
##     on the far half (a layer under the card), in front of it on the near half (a layer over it);
##  3. inside the card nothing quite stays put: the genes' badges, the figures and the buttons drift a point or two,
##     each in its own time;
##  4. a tap on the stone: a ring of force spreads from it, the card jumps, the words and buttons jump after it as the
##     wave reaches them, the shards' ring flares wide and settles back.
## The shards are drawn in 3D: two SubViewports sharing one world, each camera seeing its own half of the ring
## (render layers), laid behind and in front of the card in its holder (Ov.card's plain Control).

const PX := 2.0               # the shard layers' pixels a point
const MARGIN := 110.0         # how far past the card the ring reaches
const SHARDS := 7
var _off := Vector2.ZERO      # the card's float now: its picture's shift (points)
const LIFT := 7.0             # the card's float: points up at its highest
const FRONT := 1
const BACK := 2

static var test_tap := 0.0    # a test key (-- lev_tap=S): a tap on the stone every S s

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var _holder: Control
var _shadow: Panel
var _back: TextureRect
var _front: TextureRect
var _ring: Control
var _vb: SubViewport
var _vf: SubViewport
var _world: Node3D
var _shards := []             # {node, a, speed, spin, s}
var _arc: ShardArc            # (11.12) a magnetic storm: the arcs between the shards
var _flat: Array[FlatArcs] = []   # their channels, drawn flat: behind the card, in front of it
var _seen_strikes := 0
var _t := 0.0
var _pulse := 99.0            # seconds since the last tap
var _tap_at := 0.0
var _drift := {}              # node id -> its last offset
var _halo: Array[Node] = []
## the card turned in depth, in true perspective: it is drawn in a 2D SubViewport of its own (at the screen's density:
## size_2d_override), whose picture is laid on the screen through shaders/card_tilt.gdshader, a plane turned a few
## degrees; touches on the picture go on into the SubViewport (where the card lies flat). (A CanvasGroup turned the
## masked stone window and panel white; a squeeze and skew looked crooked - 23.11)
const PAD := 34.0             # room round the card in its picture: its rarity glow, and the turn
const GROW := Vector2(0.06, 0.1)   # room round the picture on the screen, for its near side turned (card_tilt `grow`)
var _cvp: SubViewport
var _show: TextureRect
## the phone's tilt (24.11: "no gyroscope - the turn should follow the phone, not play by itself"): the card keeps level
## in the air as the phone turns under it — it turns against the phone's turn from how it is held (a slow average),
## springy, a little behind; on a computer (no sensor) it drifts by itself
var _g0 := Vector3.ZERO
var _tl := Vector2.ZERO
var _tv := Vector2.ZERO
var rng := RandomNumberGenerator.new()

## p: the built find; only a levitating one (SpecLegend.levitate marks it)
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	if not p.has_meta("levitate"): return
	var cl := CardLevitate.new()
	cl.card = card_
	cl.view = view_
	cl.info = info_
	cl.find = p
	card_.add_child(cl)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	_holder = card.get_parent() as Control
	for n in _holder.get_children():
		# (only the card's glow: in the inventory its pile's other cards are beside it in the holder — 25.11, copies)
		if n != card and n.has_meta("halo"): _halo.append(n)
	# the card, its glow with it, into its own SubViewport; its picture where the card was
	_cvp = SubViewport.new()
	_cvp.transparent_bg = true
	_cvp.size_2d_override_stretch = true
	# (9.12: no MSAA — the card is textures and rounded boxes, its tilt shader already takes 4 samples a pixel; MSAA 4x
	# of a picture at the screen's density ×1.25 was a third of its cost, and showed no difference)
	_cvp.msaa_2d = Viewport.MSAA_DISABLED
	_show = TextureRect.new()
	_show.texture = _cvp.get_texture()
	_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_show.stretch_mode = TextureRect.STRETCH_SCALE
	_show.mouse_filter = Control.MOUSE_FILTER_STOP
	var shm := ShaderMaterial.new()
	shm.shader = preload("res://shaders/card_tilt.gdshader")
	_show.material = shm
	_show.gui_input.connect(_pass_input)
	# (under the picture, not under this node: this node is the card's, and the card goes into it)
	_show.add_child(_cvp)
	_size_vp()
	var at := card.get_index()
	_holder.add_child(_show)
	_holder.move_child(_show, at)
	for n in _halo:
		if is_instance_valid(n) and n.get_parent() == _holder: n.reparent(_cvp, false)
	card.reparent(_cvp, false)
	card.position = Vector2.ONE * PAD
	for n in _halo:
		if is_instance_valid(n) and n is Control: (n as Control).position = Vector2.ONE * PAD
	# the shadow under the card
	_shadow = Panel.new()
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.draw_center = false
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.set_corner_radius_all(16)
	_shadow.add_theme_stylebox_override("panel", sb)
	_holder.add_child(_shadow)
	_holder.move_child(_shadow, 0)
	# the shards' world, seen by two cameras: the far half of the ring and the near half
	_vb = _viewport()
	_vb.own_world_3d = true
	_vf = _viewport()
	_vf.world_3d = _vb.find_world_3d()
	_world = Node3D.new()
	_vb.add_child(_world)
	_camera(_vb, BACK)
	_camera(_vf, FRONT)
	# lit as the stone's studio lights its own shards (23.11: a plain light made them flat plastic): its sky for the
	# glass to reflect (softboxes, SpecStudio's shared sky), its warm key, cold and warm rims and a fill from below
	for L: Array in [[Color("#fff0dc"), 1.45, Vector3(2.5, 3.5, 3)], [Color("#8fb8ff"), 1.4, Vector3(-3.5, 1.5, -2.5)],
			[Color("#ffc890"), 0.9, Vector3(3.5, 0.4, -3)], [Color(1, 1, 1), 0.25, Vector3(0, -2, 4)]]:
		var l := DirectionalLight3D.new()
		l.light_color = L[0]
		l.light_energy = L[1]
		_world.add_child(l)
		l.look_at_from_position(L[2] as Vector3, Vector3.ZERO)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.sky = SpecStudio._shared_sky()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.45
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.05
	e.tonemap_white = 6.0
	e.glow_enabled = false   # (9.12: glow blurred both whole layers every frame; the shards looked the same without)
	e.glow_intensity = 0.55
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.environment = e
	_world.add_child(env)
	_back = _layer(_vb)
	_holder.add_child(_back)
	_holder.move_child(_back, _show.get_index())
	_front = _layer(_vf)
	_holder.add_child(_front)
	# the shards: the stone's own shapes and glass
	var src := find.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("lev_shard"))
	for k in SHARDS:
		if src.is_empty(): break
		var from: MeshInstance3D = src[k % src.size()]
		var mi := MeshInstance3D.new()
		mi.mesh = from.mesh
		mi.material_override = from.material_override
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wide := maxf(0.001, mi.mesh.get_aabb().size.length())
		_world.add_child(mi)
		_shards.append({node = mi, a = float(k) / SHARDS * TAU + rng.randf_range(-0.3, 0.3), speed = rng.randf_range(0.22, 0.32),
			spin = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(1.3, 2.8),
			s = rng.randf_range(32.0, 44.0) / wide, rr = rng.randf_range(0.92, 1.08), b = Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU)})
	# (11.12) a magnetic storm — a pair of legends with the living lightning: arcs leap between the flying shards
	if String(find.get_meta("pair", "")) == "magnet" and _shards.size() > 1:
		var glow := Color(0.6, 0.8, 1.0)
		for b in find.find_children("*", "MeshInstance3D", true, false):
			if b is SpecBolt:
				glow = (b as SpecBolt).col
				break
		_arc = ShardArc.new()
		_arc.shards = _shards
		_world.add_child(_arc)
		var span := card.size.x + 200.0
		_arc.setup(AABB(Vector3(-span * 0.5, -card.size.y * 0.6, -220.0), Vector3(span, card.size.y * 1.2, 440.0)), rng.randi(), glow)
		_arc.tune()
		# (11.12, "a pale rope": the 3D bolt read as a thick cord beside the card's flat one) the arcs themselves are drawn
		# flat, as the card's lightning is (CardBolt's channels: shaders/card_bolt.gdshader), in front of the card or
		# behind it; the 3D one keeps only its light and sparks on the shards
		for front: bool in [false, true]:
			var fa := FlatArcs.new()
			fa.glow = glow
			fa.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_holder.add_child(fa)
			_holder.move_child(fa, (_front if front else _back).get_index() + 1)
			_flat.append(fa)
	# the ring of force on a tap, over everything
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_holder.add_child(_ring)
	view.tapped.connect(_tap)
	tree_exiting.connect(func() -> void:
		for n in [_shadow, _back, _front, _ring]:
			if is_instance_valid(n): n.queue_free()
		# (the card back out of its group, where it was: the window closes with it)
		if is_instance_valid(_show): _show.queue_free())

## the card's own picture: at the screen's density and a quarter over (24.11: soft on the phone — turned, the picture
## is read between its pixels); on a low-density screen twice it. Its stone renders at the picture's density: it sizes
## itself to it (on entering the viewport it was sized 1:1, before the viewport had its size - the stone was soft)
func _size_vp() -> void:
	var full := card.size + Vector2.ONE * PAD * 2.0
	# (the screen's: this node is the card's, inside the picture's own viewport - read there, its density fed on itself)
	var dens := maxf(1.0, _holder.get_viewport().get_final_transform().get_scale().x)
	dens *= 2.0 if dens < 1.8 else 1.25
	var px := Vector2i((full * dens).round())
	var changed := _cvp.size != px or _cvp.size_2d_override != Vector2i(full.round())
	if _cvp.size != px: _cvp.size = px
	if _cvp.size_2d_override != Vector2i(full.round()): _cvp.size_2d_override = Vector2i(full.round())
	if changed and is_instance_valid(view): view._fit.call_deferred()

func _viewport() -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_2X   # (9.12: 4x; small shards, the difference unseen)
	add_child(v)
	return v

func _camera(v: SubViewport, layer: int) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 400)
	cam.near = 1.0
	cam.far = 1000.0
	cam.cull_mask = layer
	v.add_child(cam)
	cam.current = true

func _layer(v: SubViewport) -> TextureRect:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = v.get_texture()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	return r

func _tap() -> void:
	_pulse = 0.0
	Sfx.play("reveal_2")
	Sfx.buzz(30)

## the jump a tap gives, `d` seconds after the wave reaches a thing: up quick, settling slow
static func _jump(d: float) -> float:
	if d <= 0.0: return 0.0
	return (d / 0.22) * exp(1.0 - d / 0.22)

## a point of the card's own SubViewport in the holder's space (the card's picture lies flat there, give or take its turn)
func _out(p: Vector2) -> Vector2:
	return _show.position + _off + (card.size + Vector2.ONE * PAD * 2.0) * GROW + p

## the stone's middle, in the holder's space
func _stone() -> Vector2:
	return _out(view.get_global_rect().get_center())

## a touch on the card's picture goes on into its SubViewport, at the same point of the card
func _pass_input(ev: InputEvent) -> void:
	if not is_instance_valid(_cvp) or not _cvp.is_inside_tree(): return
	var e := ev.duplicate()
	var sh := (card.size + Vector2.ONE * PAD * 2.0) * GROW + _off
	if e is InputEventMouse: (e as InputEventMouse).position = (ev as InputEventMouse).position - sh
	if e is InputEventScreenTouch: (e as InputEventScreenTouch).position = (ev as InputEventScreenTouch).position - sh
	if e is InputEventScreenDrag: (e as InputEventScreenDrag).position = (ev as InputEventScreenDrag).position - sh
	_cvp.push_input(e, true)
	_show.accept_event()

func _draw_ring() -> void:
	if _pulse > 1.2: return
	var c := _stone() - _ring.position
	var u := _pulse / 1.2
	var r := 20.0 + u * 360.0
	var a := (1.0 - u) * (1.0 - u)
	for k in 3:
		_ring.draw_arc(c, r - k * 7.0, 0.0, TAU, 96, Color(0.75, 0.9, 1.0, a * (0.5 - k * 0.15)), 3.0 - k, true)

func _process(dt: float) -> void:
	var _us := Time.get_ticks_usec()
	_proc(dt)
	if OS.get_cmdline_user_args().has("lev_bench") and _t >= 3.0 and _t <= 8.0: _bsum["own"] = float(_bsum.get("own", 0.0)) + (Time.get_ticks_usec() - _us) / 1000.0

func _proc(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	_pulse += dt
	if OS.get_cmdline_user_args().has("lev_bench"): _bench(dt)
	if test_tap > 0.0:
		_tap_at += dt
		if _tap_at >= test_tap:
			_tap_at = 0.0
			_tap()
	var settled := card.scale.is_equal_approx(Vector2.ONE)
	# 1. the card floats (and jumps on a tap)
	var jump := _jump(_pulse) * 16.0
	var h := (LIFT * (0.55 + 0.45 * sin(_t * 1.15)) + jump) if settled else 0.0
	var off := Vector2(0, -h)
	# turned a few degrees in depth, slowly, as a card hanging in the air; a tap rocks it
	var rock := _jump(_pulse) * 0.06
	var aim := Vector2(0.09 * sin(_t * 0.55) + 0.03 * sin(_t * 1.3 + 1.0), 0.06 * sin(_t * 0.7 + 2.0))
	var g := Input.get_gravity()
	if g.length() > 0.5:
		var n := g.normalized()
		_g0 = n if _g0 == Vector3.ZERO else _g0.lerp(n, minf(1.0, dt * 0.35)).normalized()
		var d := n - _g0
		# (25.11: "a little weaker")
		aim = Vector2(-d.x, d.z) * 0.65 + Vector2(0.015 * sin(_t * 0.55), 0.012 * sin(_t * 0.7 + 2.0))
		aim = aim.clamp(Vector2(-0.18, -0.14), Vector2(0.18, 0.14))
	# a spring: it lags and overshoots a little, as a thing hanging in the air
	_tv += ((aim - _tl) * 38.0 - _tv * 7.0) * dt
	_tl += _tv * dt
	var tilt := (_tl + Vector2(rock, -rock * 0.6)) if settled else Vector2.ZERO
	var full := card.size + Vector2.ONE * PAD * 2.0
	_size_vp()
	# (the inventory's swipe to the next stone slides the holder's children in from the side - the card too, which is in
	# the picture's viewport now: it ended off its place, out of sight - 24.11)
	card.position = Vector2.ONE * PAD
	for n in _halo:
		if is_instance_valid(n) and n is Control and n.get_parent() == _cvp: (n as Control).position = Vector2.ONE * PAD
	# (26.11: the float went in little jerks — a Control's place is snapped to whole pixels) the picture's rect stays
	# put; the float is a shift of the picture inside it, in the shader, and of the shards' cameras
	_off = off
	_show.position = -Vector2.ONE * PAD - full * GROW
	_show.size = full * (Vector2.ONE + GROW * 2.0)
	var tm := _show.material as ShaderMaterial
	tm.set_shader_parameter("shift", off / _show.size)
	tm.set_shader_parameter("grow", GROW)
	tm.set_shader_parameter("tilt", tilt)
	tm.set_shader_parameter("pad", Vector2(PAD / full.x, PAD / full.y))
	# its shadow: under it, further down, wider and paler the higher it is
	_shadow.size = card.size
	_shadow.position = Vector2(0, 10.0 + h * 0.6)
	var sb := _shadow.get_theme_stylebox("panel") as StyleBoxFlat
	sb.shadow_size = int(7.0 + h * 0.8)
	sb.shadow_color = Color(0, 0, 0, clampf(0.31 - h * 0.009, 0.12, 0.31))
	_shadow.visible = settled
	# 2. the shards round the card
	var rect := Rect2(-Vector2.ONE * MARGIN, card.size + Vector2.ONE * MARGIN * 2.0)
	for r in [_back, _front]:
		(r as TextureRect).position = rect.position
		(r as TextureRect).size = rect.size
	var want := Vector2i((rect.size * PX).round())
	for v in [_vb, _vf]:
		if (v as SubViewport).size != want: (v as SubViewport).size = want
		(v as SubViewport).get_camera_3d().size = rect.size.y
		(v as SubViewport).get_camera_3d().position.y = off.y   # (the layer's world is in points, y up: the picture rises)
	_ring.position = Vector2.ZERO
	_ring.size = _holder.size
	var flare := 1.0 + 0.35 * _jump(_pulse - 0.05)
	# a ring just past the card's sides: where a shard goes from behind the card to in front of it (the ring's ends)
	# it is clear of the brass (23.11: switching over the rim it popped up over it); the size of the largest shard
	var rx := (card.size.x * 0.5 + 30.0) * flare
	var ry := card.size.y * 0.1 * flare
	var rz := 200.0
	for sh: Dictionary in _shards:
		sh.a = float(sh.a) + dt * float(sh.speed) * (1.0 + 0.8 * _jump(_pulse))
		var a: float = sh.a
		var rr: float = sh.rr
		# a ring tilted across the card: high on the left at its back, low on the right in front
		var p := Vector3(cos(a) * rx, sin(a) * ry * rr - cos(a) * card.size.y * 0.28 + sin(a * 2.0) * 10.0, sin(a) * rz)
		var mi: MeshInstance3D = sh.node
		var s: float = float(sh.s) * (1.0 + 0.18 * sin(a))   # (nearer, a little bigger)
		# tumbling: a spin about its own axis and a slower roll about another, the faces catching the light in turn
		# (23.11: at under a turn a second it hardly showed); a tap spins it up with the ring
		var sv: Vector3 = sh.spin
		var roll := Vector3(sv.y, sv.z, sv.x).normalized()
		sh.ang = float(sh.get("ang", 0.0)) + dt * sv.length() * (1.0 + 1.5 * _jump(_pulse))
		var b: Basis = (sh.b as Basis) * Basis(sv.normalized(), float(sh.ang)) * Basis(roll, float(sh.ang) * 0.45)
		mi.transform = Transform3D(b.orthonormalized() * Basis.from_scale(Vector3.ONE * s), p)
		mi.layers = FRONT if p.z > 0.0 else BACK
	var active := settled and _shards.size() > 0
	_back.visible = active
	_front.visible = active
	_vb.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	_vf.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	# 3. inside it: the badges, figures and buttons drift, each in its own time; 4. and jump after the wave
	var stone := _stone()
	var k := 0
	for n in info.find_children("*", "", true, false):
		if not (n is Label or n is Button) or not (n as Control).is_visible_in_tree(): continue
		var c := n as Control
		if c.get_parent() is Button: continue
		k += 1
		var id := c.get_instance_id()
		var ph := float(k) * 1.7
		var dist := _out(c.get_global_rect().get_center()).distance_to(stone)
		var j := _jump(_pulse - dist / 300.0) * 7.0
		var o := Vector2(0.9 * sin(_t * 0.6 + ph), 1.6 * sin(_t * 0.9 + ph * 1.3) - j) if settled else Vector2.ZERO
		var last: Vector2 = _drift.get(id, Vector2.ZERO)
		c.position += o - last
		_drift[id] = o
		c.pivot_offset = c.size / 2.0
		c.rotation = (0.012 * sin(_t * 0.7 + ph)) if settled else 0.0
	_ring.queue_redraw()
	if _arc: _drive_arcs(dt)


## a test key (-- lev_bench): from 3 s to 8 s, the mean GPU ms of each layer and of the whole frame, printed
var _bn := 0
var _bsum := {}
func _bench(dt: float) -> void:
	var vps := {main = get_tree().root, card = _cvp, back = _vb, front = _vf, stone = view.studio.vp}
	if _t < 1.0:
		for k in vps: RenderingServer.viewport_set_measure_render_time((vps[k] as Viewport).get_viewport_rid(), true)
		return
	if _t < 3.0 or _t > 8.0:
		if _t > 8.0 and _bn > 0:
			var line := "LEVBENCH frames %d" % _bn
			for k in _bsum: line += " %s %.2f" % [k, float(_bsum[k]) / _bn]
			print(line)
			_bn = 0
		return
	if _bn == 0: print("LEVBENCH sizes card ", _cvp.size, " stone ", view.studio.vp.size, " shards ", _vb.size)
	_bn += 1
	for k in vps:
		var rid := (vps[k] as Viewport).get_viewport_rid()
		_bsum[k] = float(_bsum.get(k, 0.0)) + RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_bsum["cpu_frame"] = float(_bsum.get("cpu_frame", 0.0)) + dt * 1000.0
	_bsum["process"] = float(_bsum.get("process", 0.0)) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0


## (11.12) A magnetic storm (SpecLegend.PAIRS "magnet": the levitation and the living lightning): the stone's own
## lightning (SpecBolt — its strands, its flicker, its light) leaping between the shards flying round the card — from
## one to its nearest, in front of the card or behind it as the arc's middle is, the shards lit with each strike
class ShardArc extends SpecBolt:
	var shards := []
	var strikes := 0
	var last := []
	func tune() -> void:
		if sparks:
			sparks.emission_box_extents = Vector3.ONE * 5.0
			sparks.initial_velocity_min = 40.0
			sparks.initial_velocity_max = 110.0
			sparks.scale_amount_min = 1.0
			sparks.scale_amount_max = 2.2
			sparks.gravity = Vector3(0, -60.0, 0)
		if fizz: fizz.emitting = false
		light.omni_range = 260.0
	func _strike() -> void:
		_t = 0.0
		_next = 0.5 + rng.randf() * 1.4
		if shards.size() < 2: return
		var i := rng.randi() % shards.size()
		var a: Vector3 = (shards[i].node as Node3D).position
		# (not the nearest — it hangs right by it, the spark was a stub: one a good way off, in front of the card if it can)
		var j := -1
		var cands := []
		for k in shards.size():
			if k == i: continue
			var q: Vector3 = (shards[k].node as Node3D).position
			var dk := a.distance_to(q)
			if dk > 110.0 and dk < 420.0: cands.append([k, 2.0 if q.z > 0.0 else 1.0])
		if cands.size():
			var tot := 0.0
			for c: Array in cands: tot += float(c[1])
			var pick := rng.randf() * tot
			for c: Array in cands:
				pick -= float(c[1])
				if pick <= 0.0:
					j = int(c[0])
					break
		if j < 0:
			var bd := INF
			for k in shards.size():
				if k != i and a.distance_to((shards[k].node as Node3D).position) < bd:
					bd = a.distance_to((shards[k].node as Node3D).position)
					j = k
		var z: Vector3 = (shards[j].node as Node3D).position
		var d := a.distance_to(z)
		var mid := a.lerp(z, 0.5) + Vector3(0, d * rng.randf_range(0.05, 0.2), 0)
		var segs := []
		var halo := []
		var big := AABB(bounds.position - bounds.size, bounds.size * 3.0)
		_bolt(a, mid, d * 0.14, 5, segs, halo, 1.0, 5.0 + d * 0.028, big.position, big.end, rng.randf())
		_bolt(mid, z, d * 0.14, 5, segs, halo, 1.0, 5.0 + d * 0.028, big.position, big.end, rng.randf())
		mesh = null   # (drawn flat by the card: FlatArcs)
		strikes += 1
		last = [i, j, mid.z > 0.0]
		# (in front of the card or behind it, as the shards are: CardLevitate's two cameras, FRONT 1, BACK 2)
		layers = 1 if mid.z > 0.0 else 2
		light.layers = 3
		light.position = mid
		if sparks:
			sparks.layers = layers
			sparks.position = (a if rng.randf() < 0.5 else z)
			sparks.restart()
	func _crackle() -> void:
		_arc_t = 0.0
		if arcs: arcs.mesh = null


## a shard's place on the layer the shards are drawn into (both cameras alike)
func _shard_pt(i: int) -> Vector2:
	var p: Vector3 = (_shards[i].node as Node3D).global_position
	var cam := _vb.get_camera_3d()
	return _back.position + cam.unproject_position(p) * (_back.size / Vector2(maxi(1, _vb.size.x), maxi(1, _vb.size.y)))

func _drive_arcs(dt: float) -> void:
	if _arc.strikes != _seen_strikes and _arc.last.size() == 3:
		_seen_strikes = _arc.strikes
		var fa: FlatArcs = _flat[1 if bool(_arc.last[2]) else 0]
		fa.arcs.append({i = int(_arc.last[0]), j = int(_arc.last[1]), age = 0.0, dur = 0.42, salt = rng.randi() % 900})
	for fa in _flat:
		fa.position = _back.position
		fa.size = _back.size
		fa.offset = -_back.position
		fa.tick(dt, self)

## the arcs between shards, flat: the card's own lightning (CardBolt's channels, grown the same way, drawn by its shader)
class FlatArcs extends Control:
	var glow := Color(0.6, 0.8, 1.0)
	var arcs := []
	var offset := Vector2.ZERO
	var _jag := 0.0
	var _seed := 1
	var _ends := {}
	func _ready() -> void:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/card_bolt.gdshader")
		m.set_shader_parameter("strands", SpecBolt.STRANDS)
		m.set_shader_parameter("glow_col", Vector3(glow.r, glow.g, glow.b))
		material = m
	func tick(dt: float, owner_: CardLevitate) -> void:
		_jag += dt
		if _jag > 0.045:
			_jag = 0.0
			_seed = randi()
		for a: Dictionary in arcs: a.age = float(a.age) + dt
		arcs = arcs.filter(func(a: Dictionary) -> bool: return float(a.age) < float(a.dur))
		_ends.clear()
		for a: Dictionary in arcs:
			_ends[a] = [owner_._shard_pt(int(a.i)) + offset, owner_._shard_pt(int(a.j)) + offset]
		queue_redraw()
	func _draw() -> void:
		for a: Dictionary in arcs:
			if not _ends.has(a): continue
			var au := float(a.age) / float(a.dur)
			var aa := 1.0 if au < 0.3 else 0.3 if au < 0.45 else 0.95 * (1.0 - smoothstep(0.55, 1.0, au))
			var pa: Vector2 = _ends[a][0]
			var pb: Vector2 = _ends[a][1]
			var dist := pa.distance_to(pb)
			var r := RandomNumberGenerator.new()
			r.seed = _seed + int(a.salt) * 7919
			var segs := []
			_grow(r, pa, pb, dist * 0.2, 5 if dist > 120.0 else 4, segs, 1.0, 5.0, r.randf(), 0.35)
			_ribbons(segs, aa)
	func _grow(r: RandomNumberGenerator, p0: Vector2, p1: Vector2, disp: float, depth: int, segs: Array, bright: float, w: float, br: float, forks := 0.35) -> void:
		if depth == 2:
			segs.append([p0, p1, w * 2.6, bright * 0.7, br, 0.0])
		if depth == 0:
			segs.append([p0, p1, w, bright, br, 1.0])
			return
		var d := p1 - p0
		var perp := d.orthogonal().normalized()
		var m := (p0 + p1) * 0.5 + perp * r.randf_range(-disp, disp)
		_grow(r, p0, m, disp * 0.5, depth - 1, segs, bright, w, br, forks)
		_grow(r, m, p1, disp * 0.5, depth - 1, segs, bright, w, br, forks)
		if depth >= 2 and r.randf() < forks and bright > 0.2:
			var bd := (d.normalized() + perp * r.randf_range(0.6, 1.4) * (1.0 if r.randf() < 0.5 else -1.0)).normalized()
			_grow(r, m, m + bd * d.length() * r.randf_range(0.35, 0.7), disp * 0.5, depth - 1, segs, bright * 0.55, w * 0.6, r.randf(), forks)
	## (as CardBolt._ribbons: a quad to a segment, its UV across and along, as the shader reads them)
	func _ribbons(segs: Array, a: float) -> void:
		if segs.is_empty() or a <= 0.01: return
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for pass_core: float in [0.0, 1.0]:
			var along := 0.0
			for sg: Array in segs:
				if float(sg[5]) != pass_core: continue
				var p0: Vector2 = sg[0]
				var p1: Vector2 = sg[1]
				var w: float = sg[2]
				var d := p1 - p0
				var l := d.length()
				if l < 0.01: continue
				var side := d.orthogonal() / l * w
				var e := d / l * w * 0.25
				var c := Color(float(sg[5]), float(sg[4]), 0.0, float(sg[3]) * a)
				var i0 := pts.size()
				pts.append_array(PackedVector2Array([p0 - e - side, p0 - e + side, p1 + e + side, p1 + e - side]))
				uvs.append_array(PackedVector2Array([Vector2(-1, along), Vector2(1, along), Vector2(1, along + l / 46.0), Vector2(-1, along + l / 46.0)]))
				cols.append_array(PackedColorArray([c, c, c, c]))
				idx.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
				along += l / 46.0
		if idx.size():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
