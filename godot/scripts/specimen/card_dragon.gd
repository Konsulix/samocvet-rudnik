class_name CardDragon
extends Control
## (2.12) The dragon fire (the ammonite's legend) and its card — the two things a legendary card does (out past the
## stone's frame; the interface played with). Two layers (card_dragon.gdshader):
## — the info panel's slate (under its words) and the card's brass are covered with ammolite as it lies on the shell:
##   big angular plates with dark cracks between, each a colour of its own — and they turn from colour to colour on
##   the stone's own clock, as its nacre flows (the stone goes green, the card goes green with it);
## — round the stone, in its window and on the frame beside it (never on the panel), the shell's spiral winds on
##   outward: its chamber walls, and the wave that lights the stone's chambers one after another running on along them.
## Every so often the wave in the stone's chambers spills over the shell's edge: a ring runs out along the coil,
## through the frame and down the whole card, the plates blazing as it goes over them, the panel's badges and figures
## starting and lighting in the ammolite's colour (which they wear faintly all the while), a bowl note with it.
## The stone is the handle: turn it and the spiral and the plates turn with it, flick it round and the wave races; a
## tap and it all flares at once, and a surge goes out.
## (A first try the same day — a scaled body sliding by under the slate and a jet of flame along the ribbon — was
## thrown out: neither came from the stone, «not tied to what is on the screen».)

## each fire of the ammolite (SpecFossil.FIRE): its colour, and the one it shifts toward
const FIRES := {
	red = [Vector3(1.0, 0.2, 0.03), Vector3(1.0, 0.66, 0.08)],
	green = [Vector3(0.12, 1.0, 0.2), Vector3(0.85, 0.95, 0.1)],
	blue = [Vector3(0.08, 0.42, 1.0), Vector3(0.1, 0.95, 0.75)],
	violet = [Vector3(0.6, 0.16, 1.0), Vector3(0.2, 0.4, 1.0)],
}
## each fire's hue on the wheel, and how far its plates stray from it (red runs to gold and green, not to purple)
const HUES := {red = [0.075, 0.24], green = [0.33, 0.3], blue = [0.6, 0.28], violet = [0.76, 0.3]}
const BASE := 0.5             # how bright the ammolite lies in the panel and the brass
const SEPT := 0.26            # the angle between chamber walls (the shell's own is 0.48: at the card's size its
                              # chambers were great petals, a pinwheel and not a shell)
const TURN := 0.5             # how much of the stone's turning the card's spiral takes
const FLICK := 1.2            # the stone turning faster than this drives the wave on

## (a test key, -- dragon_mode=plain: without the coil round the stone)
static var mode := "both"
static var test_every := 0.0  # a test key (-- dragon_every=S): a surge every S s
const FIRST := 3.0            # the first surge, this long after the stone is built
const EVERY := [8.0, 12.0]    # then one every so often
const RUN := 250.0            # its ring, points a second
const FADE := 3.2             # and how long it lasts
static var test_tap := 0.0    # a test key (-- dragon_tap=S): a tap every S s

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var fire := "red"
var seed_v := 0.0
var grow := 2.0
var hand := 1.0
var _over: ColorRect
var _slate: ColorRect
var _k := 0.0
var _ph := 0.0
var _wake := 0.0
var _tap_at := 0.0
var _lit: Array[Control] = []
var _next := FIRST
var _b := -1.0                # the surge: seconds since it began (< 0: none)

static func attach(card_: Control, view_: SpecView, info_: Control, gene: Dictionary, s: Dictionary, p: Node3D) -> void:
	if String(gene.get("fx", "")) != "dragonfire" or card_.has_meta("dragon_card"): return
	card_.set_meta("dragon_card", true)
	var cd := CardDragon.new()
	cd.card = card_
	cd.view = view_
	cd.info = info_
	cd.find = p
	var f: Dictionary = gene.get("fossil", {})
	cd.fire = String(f.get("fire", "red"))
	if not FIRES.has(cd.fire): cd.fire = "red"
	var id := int(s.get("id", 1))
	cd.seed_v = float(id % 977) * 0.37
	# (tighter than the shell's own: more turns of it on the card, so it reads as a coil)
	cd.grow = clampf(pow(float(f.get("grow", 2.0)), 0.6), 1.4, 1.75)
	cd.hand = 1.0 if id % 2 == 0 else -1.0
	card_.add_child(cd)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dragon_tap="): test_tap = float(ar.get_slice("=", 1))
		if ar.begins_with("dragon_every="): test_every = float(ar.get_slice("=", 1))
		if ar.begins_with("dragon_mode="): mode = ar.get_slice("=", 1)
	_over = _piece(0, self)
	# inside the info panel, over its slate (its first child) and under its words
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	_slate = _piece(1, hold)
	tree_exiting.connect(func() -> void:
		if is_instance_valid(hold): hold.queue_free()
		for c in _lit:
			if is_instance_valid(c):
				c.self_modulate = Color.WHITE
				c.scale = Vector2.ONE)
	view.tapped.connect(_stir)

func _piece(part: int, host: Control) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_dragon.gdshader")
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("seed", seed_v)
	m.set_shader_parameter("col_a", FIRES[fire][0])
	m.set_shader_parameter("col_b", FIRES[fire][1])
	m.set_shader_parameter("grow", grow)
	m.set_shader_parameter("hand", hand)
	m.set_shader_parameter("sept", SEPT)
	m.set_shader_parameter("fh", HUES[fire][0])
	m.set_shader_parameter("fspread", HUES[fire][1])
	r.material = m
	host.add_child(r)
	return r

func _stir() -> void:
	_wake = 1.0
	Sfx.buzz(14)
	# (and a surge with it, if none has just gone)
	if _b < 0.0 or _b > 1.2: _surge()

func _surge() -> void:
	_b = 0.0
	Sfx.play("dragon_ring")
	Sfx.buzz(22)

## a point of the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var kk := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * kk))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card) or not is_instance_valid(find) \
			or not is_instance_valid(view.live):
		queue_free()
		return
	var shown := view.is_visible_in_tree()
	_k = minf(1.0, _k + dt / 1.2) if shown else 0.0
	_wake = maxf(0.0, _wake - dt / 1.6)
	if test_tap > 0.0:
		_tap_at += dt
		if _tap_at >= test_tap:
			_tap_at = 0.0
			_stir()
	# flicked round, the stone drives the wave on
	_ph += dt * clampf(absf(view.spin_v) - FLICK, 0.0, 8.0) * 1.6
	var t := float(Time.get_ticks_msec()) / 1000.0
	# the surge, every so often: the wave spills over the shell's edge and runs out through the card
	if shown:
		if _b >= 0.0:
			_b += dt
			if _b >= FADE: _b = -1.0
		_next -= dt
		if _next <= 0.0:
			_next = test_every if test_every > 0.0 else randf_range(EVERY[0], EVERY[1])
			_surge()
	var burst_k := clampf(_b / 0.15, 0.0, 1.0) * clampf((FADE - _b) / 1.4, 0.0, 1.0) if _b >= 0.0 else 0.0
	var rot := view.live.rotation.y * TURN
	var ctr := _proj(view.live.global_position)
	# (2.12, asked: zoomed in, the coil lay over the stone) the coil begins at the shell's edge as it is shown: it
	# widens with the zoom, out of the stone's way
	# (the zoom narrows the camera's angle: SpecView, fov = _fov0 / _zoom)
	var zk := tan(deg_to_rad(view._fov0) * 0.5) / tan(deg_to_rad(view._fov0 / maxf(1.0, view._zoom)) * 0.5)
	var r0 := view.size.x * 0.23 * zk
	var ig: Rect2 = card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	const WIDE := 20.0 / 3.6
	for r: ColorRect in [_over, _slate]:
		# in the card's own space, over the whole card (these are laid out inside the card's padding, the panel's)
		r.position = ((r.get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
		r.size = card.size
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("frame_in", Reveal.CARD_PAD)
		m.set_shader_parameter("rim_top", ig.position.y - WIDE)
		m.set_shader_parameter("rim_bot", ig.position.y)
		m.set_shader_parameter("rim_l", ig.position.x + Reveal.INFO_R + 6.0)
		m.set_shader_parameter("rim_r", ig.end.x - Reveal.INFO_R - 6.0)
		m.set_shader_parameter("k", _k)
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("ctr", ctr)
		m.set_shader_parameter("r0", r0)
		m.set_shader_parameter("rot", rot)
		m.set_shader_parameter("ph", _ph)
		m.set_shader_parameter("wake", _wake)
		m.set_shader_parameter("burst", r0 + _b * RUN if _b >= 0.0 else -1.0)
		m.set_shader_parameter("burst_k", burst_k)
		m.set_shader_parameter("base_k", BASE)
		m.set_shader_parameter("coil_k", 0.0 if mode == "plain" else 1.0)
	# the panel's badges and figures take the colour of the ammolite under them — faintly all the while, as it flows,
	# and brightly, with a start, as the surge's ring goes over them; its buttons only start
	var front := r0 + _b * RUN
	_lit.clear()
	for n in info.find_children("*", "", true, false):
		if not (n is Label or n is Button) or not (n as Control).is_visible_in_tree(): continue
		var c := n as Control
		if c.get_parent() is Button: continue
		var at: Vector2 = card.get_global_transform().affine_inverse() * (c.get_global_transform() * (c.size * 0.5))
		var dd := at - ctr
		var a := (atan2(dd.y, dd.x) * hand + rot) / TAU
		a -= floorf(a + 0.5)
		var db := front - dd.length() * pow(grow, -a * 0.6)
		var hit := 0.0
		if _b >= 0.0: hit = (exp(-db * db / (2.0 * 22.0 * 22.0)) + (exp(-db / 110.0) * 0.35 if db > 0.0 else 0.0)) * burst_k
		var b := minf(1.0, hit + _wake) * _k
		# (the stone's flow at this place, as the shader has it)
		var sp := dd / r0 * 0.45
		var h := float(HUES[fire][0]) + t * 0.05 + sin(t * 0.4 + sp.x * 3.0 + sp.y * 2.0) * 0.12
		var tint := Color.from_hsv(fposmod(h, 1.0), 1.0, 1.0).lerp(Color.WHITE, 0.68)
		c.pivot_offset = c.size / 2.0
		c.scale = Vector2.ONE * (1.0 + (0.03 if c is Button else 0.07) * b)
		if c is Label: c.self_modulate = Color.WHITE.lerp(tint * 1.2, (0.18 + 0.35 * b) * _k)
		_lit.append(c)
