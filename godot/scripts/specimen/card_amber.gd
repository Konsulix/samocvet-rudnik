class_name CardAmber
extends Control
## (2.12) The triceratops's amber drop (a beast skull's legend «amberdrop», SpecBeastFx.Thaw) and its card: time
## stopped in the drop — and now and then it runs again.
## - the amber melts off the skull, by itself every so often (7.12; it only lightened before, a pale head of light in
##   it): the drop sinks from the top down, the bone comes up bare — horns and frill, then the face — and the resin
##   runs off under it in a stream, down to the panel, and out over it (card_amber_resin.gdshader, over the panel's
##   words: what is written there is seen through it, bent and carried a little by it). Bare, the skull shivers,
##   throws its head up and calls, looks about; then the resin is drawn back off the panel and climbs the bone again,
##   and sets as the drop it was;
## - an insect or two come out with it and crawl down onto the panel (the scans held in amber finds, a layer of
##   their own under the resin); as the resin goes back they crawl home;
## - a tap on the stone is a rap on the amber: it rings, fine cracks flash through the resin on the panel; the third
##   rap running melts it;
## - a finger over the panel while the resin runs leaves a furrow in it, that closes
##   (the callouts open from the badges, as the other beasts': Reveal).
## Keys: `amber_tap=S` a rap every S seconds, `amber_every=S` the first thaw after S seconds.

const FIRST := 5.0
const EVERY := Vector2(12.0, 18.0)
const FULL := 0.56            # how far down the panel the resin comes

var card: Control
var view: SpecView
var info: Control
var thaw: SpecBeastFx.Thaw
var _bbc: BackBufferCopy
var _resin: ColorRect
var _cover := 0.0
var _to := 0.0
var _flow := 0.0
var _t := 0.0
var _next := FIRST
var _knock := Vector3(0, 0, 99.0)
var _raps := 0
var _rap_t := -100.0
var _trail := []              # [point in the panel, age]
var _tap_every := 0.0
var _tap_in := 0.0
const BUG_PT := 46.0          # an insect's length on the card
var _vp: SubViewport
var _vrect: TextureRect
var _vclip: Control
var _bugs := []               # {node, p, to, head, st (0 out, 1 held, 2 home), wait, ph}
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
	# the insects' layer, under the resin (it bends and tints them with the rest)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_CLEAR_COLOR
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.7, 0.66, 0.6)
	en.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = en
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.9, 0.5, 0.0)
	key.light_energy = 1.3
	_vp.add_child(key)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 2000.0
	cam.name = "cam"
	_vp.add_child(cam)
	cam.current = true
	_vrect = TextureRect.new()
	_vrect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vrect.texture = _vp.get_texture()
	_vrect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vrect.stretch_mode = TextureRect.STRETCH_SCALE
	_vrect.visible = false
	# (7.12, «просто рисуешь слой с ними поверх всего»: an insect stood on the stone's picture and walked down over it)
	# they are seen in the panel only: they come out from under its lip with the resin, and go back under it
	_vclip = Control.new()
	_vclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vclip.clip_contents = true
	add_child(_vclip)
	_vclip.add_child(_vrect)
	# (the resin reads the screen under it: the panel and its words, copied afresh just before it)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_resin = ColorRect.new()
	_resin.color = Color.WHITE
	_resin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_amber_resin.gdshader")
	m.set_shader_parameter("seed", rng.randf() * 20.0)
	m.set_shader_parameter("tone", Vector3(1.0, 0.44, 0.1))   # (cognac, as the drop: it read as honey)
	_resin.material = m
	_resin.visible = false
	add_child(_resin)
	thaw.thawed.connect(_thawed)
	thaw.called.connect(func() -> void:
		if view.is_visible_in_tree():
			Sfx.play("amber_call")
			Sfx.buzz(120))
	thaw.set_again.connect(func() -> void:
		if view.is_visible_in_tree(): Sfx.play("amber_set"))
	# (7.12) the resin goes back up the bone: off the panel with it, its insects home
	thaw.rising.connect(func() -> void:
		_to = 0.0
		for b: Dictionary in _bugs:
			b.st = 2
			b.to = _lip_pt()
			b.wait = rng.randf_range(0.2, 1.0))
	view.tapped.connect(_rap)

## it thaws: the resin runs out over the panel — or, if it lies there already, back up into the stone
func _thawed() -> void:
	# (7.12: every thaw the drop melts off the skull — what runs off it runs out here; `rising` takes it back)
	_to = FULL
	if view.is_visible_in_tree(): Sfx.play("amber_thaw")
	if _bugs.size() < 3:
		# an insect or two out of the drop, down onto the panel
		var off := get_global_transform().affine_inverse() * info.get_global_rect().position
		for i in 1 + rng.randi() % 2:
			var hold := Node3D.new()
			_vp.add_child(hold)
			# (what crawls: no butterfly or dragonfly walking down the panel)
			var kind: String = Stones.pick_w(SpecFlower.INSECTS.filter(func(g: Array) -> bool: return not String(g[0]) in ["moth", "dragonfly", "wasp"]), Rng32.new(rng.randi()))
			SpecFlower._insect(hold, Rng32.new(rng.randi()), {insect = kind, seed = rng.randi() % 1000})
			hold.visible = false
			_bugs.append({node = hold, p = _lip_pt() + Vector2(rng.randf_range(-16.0, 16.0), 0.0), head = PI * 0.5, st = 0, wait = 0.3 + i * 0.9, ph = rng.randf() * TAU,
				to = off + Vector2(rng.randf_range(40.0, info.size.x - 40.0), rng.randf_range(18.0, info.size.y * 0.42))})

## where the resin comes down onto the panel: under the drop, just above the panel's lip (out of sight there)
func _lip_pt() -> Vector2:
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	return Vector2(clampf(_stone_pt().x, off.x + 50.0, off.x + info.size.x - 50.0), off.y - BUG_PT * 0.7)

## where the drop is on the card
func _stone_pt() -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(thaw.global_transform * thaw.c) * k))

## a tap on the stone: a rap on the amber; the third running wakes it
func _rap() -> void:
	if not is_instance_valid(thaw): return
	Sfx.play("amber_knock")
	Sfx.buzz(18)
	thaw.knock()
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(thaw.global_transform * thaw.c) * k)
	_knock = Vector3(clampf((info.get_global_transform().affine_inverse() * g).x, 20.0, info.size.x - 20.0), 0.0, 0.0)
	_raps = _raps + 1 if _t - _rap_t < 4.0 else 1
	_rap_t = _t
	if _raps >= 3:
		_raps = 0
		if thaw.wake(): _next = rng.randf_range(EVERY.x, EVERY.y)

## a finger over the resin while it runs leaves a furrow in it
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info) or not is_instance_valid(thaw): return
	var pos := Vector2.ZERO
	if e is InputEventScreenDrag: pos = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0: pos = (e as InputEventMouseMotion).position
	else: return
	if thaw.melt < 0.3 or _cover < 0.05: return
	var ip := info.get_global_transform().affine_inverse() * pos
	if ip.x < 0.0 or ip.y < 0.0 or ip.x > info.size.x or ip.y > info.size.y: return
	if not _trail.is_empty() and (_trail[_trail.size() - 1][0] as Vector2).distance_to(ip) < 9.0: return
	_trail.append([ip, 0.0])
	if _trail.size() > 16: _trail.pop_front()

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
	if shown and thaw.at < 0.0 and card.scale.is_equal_approx(Vector2.ONE):
		_next -= dt
		if _next <= 0.0 and thaw.wake(): _next = rng.randf_range(EVERY.x, EVERY.y)
	# the resin moves only while it is thawed: out over the panel, or back; set, it stays as it is
	if thaw.melt > 0.05:
		# (out only once the resin has run down off the skull to the window's foot)
		if _to == 0.0 or thaw.sag > 0.45: _cover = move_toward(_cover, _to, dt * 0.19 * thaw.melt)
		_flow += dt * thaw.melt
	# the insects: out of the drop to a place on the panel in starts and stops, and held there when the resin sets;
	# home again when it is drawn back
	_vrect.visible = not _bugs.is_empty()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _vrect.visible else SubViewport.UPDATE_DISABLED
	if _vrect.visible:
		var want := Vector2i(size * 2.0)
		if _vp.size != want: _vp.size = want
		var ioff := get_global_transform().affine_inverse() * info.get_global_rect().position
		_vclip.position = ioff
		_vclip.size = info.size
		_vrect.position = -ioff
		_vrect.size = size
		var cam := _vp.get_node("cam") as Camera3D
		cam.size = size.y
		cam.position = Vector3(size.x * 0.5, -size.y * 0.5, 600.0)
		for b: Dictionary in _bugs:
			b.wait = float(b.wait) - dt
			# (out with the resin, not before it)
			if int(b.st) == 0 and _cover < FULL * 0.25: b.wait = maxf(float(b.wait), 0.1)
			(b.node as Node3D).visible = float(b.wait) <= 0.0 or int(b.st) != 0
			var moving := float(b.wait) <= 0.0 and thaw.melt > 0.4 and int(b.st) != 1
			if moving:
				var d: Vector2 = (b.to as Vector2) - (b.p as Vector2)
				# (in starts: a run, a stop to feel about)
				var go := 1.0 if fmod(_t * 0.9 + float(b.ph), 1.0) < 0.62 else 0.0
				if d.length() < 3.0:
					if int(b.st) == 0: b.st = 1
					else: b.st = 3
				else:
					b.head = lerp_angle(float(b.head), d.angle() + 0.35 * sin(_t * 5.0 + float(b.ph)), minf(1.0, dt * 5.0))
					b.p = (b.p as Vector2) + Vector2.from_angle(float(b.head)) * 105.0 * go * dt
			var n: Node3D = b.node
			var p: Vector2 = b.p
			# (its back to the eye, its head the way it goes; a little out of true as it walks)
			n.transform = Transform3D(Basis(Vector3.BACK, -float(b.head) + (0.1 * sin(_t * 17.0 + float(b.ph)) if moving else 0.0)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * BUG_PT), Vector3(p.x, -p.y, 0.0))
		for b: Dictionary in _bugs:
			if int(b.st) == 3: (b.node as Node3D).queue_free()
		_bugs = _bugs.filter(func(b: Dictionary) -> bool: return int(b.st) != 3)
	_knock.z += dt
	for tr: Array in _trail: tr[1] = float(tr[1]) + dt * (1.0 if thaw.melt > 0.3 else 0.0)
	_trail = _trail.filter(func(tr: Array) -> bool: return float(tr[1]) < 3.2)
	_resin.visible = _cover > 0.003
	if _resin.visible:
		var off := get_global_transform().affine_inverse() * info.get_global_rect().position
		_resin.position = off
		_resin.size = info.size
		var m := _resin.material as ShaderMaterial
		m.set_shader_parameter("area", info.size)
		m.set_shader_parameter("corner", Reveal.INFO_R)
		m.set_shader_parameter("cover", _cover)
		m.set_shader_parameter("liquid", thaw.melt)
		m.set_shader_parameter("flow_t", _flow)
		m.set_shader_parameter("now", _t)
		m.set_shader_parameter("knock", _knock)
		var tr: Array[Vector4] = []
		for q: Array in _trail: tr.append(Vector4((q[0] as Vector2).x, (q[0] as Vector2).y, float(q[1]), 0.0))
		while tr.size() < 16: tr.append(Vector4(0, 0, -1.0, 0))
		m.set_shader_parameter("trail", tr)
