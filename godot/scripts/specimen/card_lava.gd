class_name CardLava
extends Control
## The lava stone's lava (SpecLegend.lava) does not keep to its frame: now and then a drop swells under the stone where
## its own drips fall, lets go, falls and splashes on the brass ribbon between the stone and the info panel — spreads
## along it, hangs over its lower edge as a drip with a bead at its tip, cools from white-yellow through orange and red
## to a dark crust with its cracks still lit, and crumbles away after a while. The brass round each drop glows red
## while it is hot, and the card's whole frame warms with the lava on it. All drawn by one shader in two passes
## (shaders/card_lava.gdshaderinc): the lava itself, and the light it gives, added - each in two pieces: over the card
## down to the ribbon, and below it inside the info panel, over its slate and under its words (the drips hang under
## the lettering). A drop landing hisses and puffs steam; the slate round a drip is left sooty.

const SLOTS := 8
const FIRST := 1.4            # the first drop, this long after the stone is built
const EVERY := [2.2, 4.6]     # then one every so often

static var test_every := 0.0  # a test key (-- lava_every=S): a drop every S s

var card: Control
var view: SpecView
var info: Control
var drips: CPUParticles3D
var _lava: ColorRect
var _glow: ColorRect
var _pieces: Array[ColorRect] = []
var _now := 0.0
var _next := FIRST
var _slot := 0
var _a: Array[Vector4] = []
var _b: Array[Vector4] = []
var _c: Array[Vector4] = []
var _land: Array[float] = []
var rng := RandomNumberGenerator.new()

## p: the built find; only a lava stone (its drips marked by SpecLegend.lava)
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	var found := p.find_children("*", "CPUParticles3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("lava_drips"))
	if found.is_empty(): return
	var cl := CardLava.new()
	cl.card = card_
	cl.view = view_
	cl.info = info_
	cl.drips = found[0]
	card_.add_child(cl)

var _hole_k := 0.0
var _pump := false           # (11.12) the heart of the volcano: a beat pumps the drops out
var _was_t := 9.0
var _since := 0.0
var _hot := 0.0              # the beat's heat on the brass
var _settled := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 5
	rng.randomize()
	for i in SLOTS:
		_a.append(Vector4(0, 0, -9.0, 0))
		_b.append(Vector4.ZERO)
		_c.append(Vector4(0, 1, 0, 0))
		_land.append(-1.0)
	_lava = _pass(preload("res://shaders/card_lava.gdshader"), 0, 0, self)
	_glow = _pass(preload("res://shaders/card_lava_glow.gdshader"), 1, 0, self)
	# inside the info panel, over its slate (its first child) and under its words: a holder it lays out, the pieces
	# themselves placed over the whole card each frame (as CardFrost's)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	_pass(preload("res://shaders/card_lava.gdshader"), 0, 1, hold)
	_pass(preload("res://shaders/card_lava_glow.gdshader"), 1, 1, hold)
	tree_exiting.connect(func() -> void: if is_instance_valid(hold): hold.queue_free())

func _pass(sh: Shader, g: int, part: int, host: Control) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("glow", g)
	m.set_shader_parameter("part", part)
	r.material = m
	host.add_child(r)
	_pieces.append(r)
	return r

## a point of the stone's scene on the card (as CardBolt finds its own)
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## the ribbon in the card's own space: [top, bottom, left, right] of its straight stretch (Reveal._info_rim draws it)
func _rim() -> Array:
	var ig: Rect2 = card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	const WIDE := 20.0 / 3.6
	return [ig.position.y - WIDE, ig.position.y, ig.position.x + Reveal.INFO_R + 6.0, ig.end.x - Reveal.INFO_R - 6.0]

func _drop(rim: Array) -> void:
	# from under the stone, where its own drips fall (SpecLegend.lava's points), straight down onto the ribbon
	var src := Vector2(card.size.x * 0.5, float(rim[0]) - 150.0)
	var pts := drips.emission_points
	for tries in 6:
		var q := _proj(drips.global_transform * (pts[rng.randi() % pts.size()] if pts.size() else Vector3.ZERO))
		if q.x > float(rim[2]) + 10.0 and q.x < float(rim[3]) - 10.0 and q.y < float(rim[0]) - 40.0:
			src = q
			break
	# each its own: small and quick, or big and slow; a thin drip or a fat one; leaning; a lopsided puddle
	var sz := rng.randf_range(4.0, 9.5) if rng.randf() < 0.75 else rng.randf_range(9.5, 12.0)
	var i := _slot
	_slot = (_slot + 1) % SLOTS
	_a[i] = Vector4(src.x, src.y, _now, sz)
	# its own seed, how long its drip hangs, where along the puddle the drip is, how wide the puddle spreads
	var long := rng.randf()
	var L := rng.randf_range(44.0, 62.0) if long < 0.15 else rng.randf_range(26.0, 44.0) if long < 0.5 else rng.randf_range(8.0, 24.0)
	_b[i] = Vector4(rng.randf(), L, rng.randf_range(-0.7, 0.7), rng.randf_range(9.0, 28.0))
	_c[i] = Vector4(rng.randf_range(-0.45, 0.45), rng.randf_range(0.55, 1.6) * (1.25 if long < 0.15 else 1.0), rng.randf_range(-1.0, 1.0), 0)
	_land[i] = _now + 0.45 + sqrt(2.0 * maxf(float(rim[0]) - src.y - sz, 1.0) / 1100.0)

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(drips) or not is_instance_valid(info):
		queue_free()
		return
	_now += dt
	var rim := _rim()
	if _now < 0.1 and is_instance_valid(view.live): _pump = String(view.live.get_meta("pair", "")) == "lavaheart"
	# (11.12) the heart of the volcano: the drops come on the heart's beat — one in two or three, never two too close;
	# the brass's heat throbs with each beat (its veins, the ribbon round the drops)
	_since += dt
	# opened and settled once (it opens with a scale tween); after that the heart's own beat swells the card a hair,
	# and that must not hold the drops back (12.12, the user: the heart of the volcano dropped no lava at all)
	if not _settled and view.is_visible_in_tree() and card.scale.is_equal_approx(Vector2.ONE): _settled = true
	var open_ := _settled and view.is_visible_in_tree()
	if _pump:
		_hot = Spec.beat
		var lub := _was_t < 0.07 and Spec.heart_t >= 0.07
		_was_t = Spec.heart_t
		_next = 99.0
		if lub and _since > (test_every if test_every > 0.0 else 1.9) and rng.randf() < (1.0 if test_every > 0.0 else 0.45) \
				and open_ and _now > FIRST:
			_since = 0.0
			_drop(rim)
	# only while the card is open and settled (it opens with a scale tween)
	if open_:
		_next -= dt
		if _next <= 0.0:
			_drop(rim)
			_next = test_every if test_every > 0.0 else rng.randf_range(EVERY[0], EVERY[1])
	# a hiss and a puff of steam as each one lands on the brass
	for i in SLOTS:
		if _land[i] > 0.0 and _now >= _land[i]:
			_land[i] = -1.0
			Sfx.play("sh_flame")
			# (11.12) fire and ice: onto frost — a cloud of steam, a louder hiss, and the frost thaws round it (CardFrost
			# reads where: the card's meta "lava_hits" — x, y, when, size)
			var iced := bool(card.get_meta("frost_card", false))
			_steam(Vector2(_a[i].x, float(rim[0])), _a[i].w * (2.0 if iced else 1.0))
			if iced:
				Sfx.play("steam_hiss")
				var hits: Array = card.get_meta("lava_hits", [])
				hits.append(Vector4(_a[i].x, float(rim[0]), Time.get_ticks_msec() / 1000.0, _a[i].w))
				if hits.size() > 8: hits = hits.slice(hits.size() - 8)
				card.set_meta("lava_hits", hits)
	# (a kintsugi's block broken off — seams of fire: no lava over the hole, gone at once, back as the seams fill)
	_hole_k = 1.0 if card.get_meta("kin_hole", false) else move_toward(_hole_k, 0.0, dt / 0.6)
	var hole_y := info.global_position.y - card.global_position.y
	for r in _pieces:
		# over the whole card, frame and all (this layer is laid out inside the card's padding: the brass rim is
		# outside it - 23.11: the veins ran inside the rim; the panel's pieces likewise, wherever they sit)
		r.global_position = card.global_position
		r.size = card.size
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("frame_in", Reveal.CARD_PAD)
		m.set_shader_parameter("now", _now)
		m.set_shader_parameter("hole_y", hole_y)
		m.set_shader_parameter("hole_k", _hole_k)
		m.set_shader_parameter("rim_top", float(rim[0]))
		m.set_shader_parameter("rim_bot", float(rim[1]))
		m.set_shader_parameter("rim_l", float(rim[2]))
		m.set_shader_parameter("rim_r", float(rim[3]))
		m.set_shader_parameter("heat", 0.22 + (0.15 + 0.75 * _hot if _pump else 0.0))
		m.set_shader_parameter("chill", 1.0 if card.get_meta("frost_card", false) else 0.0)
		m.set_shader_parameter("da", _a)
		m.set_shader_parameter("db", _b)
		m.set_shader_parameter("dc", _c)

## a puff of steam where a drop lands on the ribbon, rising up over the stone's frame and spreading as it fades; a bigger
## drop, a bigger puff
func _steam(at: Vector2, sz: float) -> void:
	var ps := CPUParticles2D.new()
	ps.texture = FxLayer.puff()
	ps.one_shot = true
	ps.amount = int(10 + sz * 1.6)
	ps.lifetime = 2.0
	ps.explosiveness = 0.55
	ps.direction = Vector2.UP
	ps.spread = 28.0
	ps.initial_velocity_min = 14.0
	ps.initial_velocity_max = 30.0
	ps.gravity = Vector2(0, -22.0)
	ps.damping_min = 6.0
	ps.damping_max = 10.0
	ps.scale_amount_min = 0.18 + sz * 0.02
	ps.scale_amount_max = 0.3 + sz * 0.035
	ps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ps.emission_rect_extents = Vector2(sz * 1.2, 1.0)
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 1.6))
	ps.scale_amount_curve = sc
	var gr := Gradient.new()
	gr.set_color(0, Color(0.95, 0.93, 0.9, 0.75))
	gr.set_color(1, Color(0.85, 0.85, 0.85, 0.0))
	ps.color_ramp = gr
	ps.position = at - position
	add_child(ps)
	ps.emitting = true
	get_tree().create_timer(2.5).timeout.connect(ps.queue_free)
