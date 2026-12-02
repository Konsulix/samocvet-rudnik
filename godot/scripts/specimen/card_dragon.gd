class_name CardDragon
extends Control
## (2.12) The dragon fire (the ammonite's legend) and its card — the two things a legendary card does (out past the
## stone's frame; the interface played with). The stone is not alone on its card: something large sleeps behind it.
## Now and then a long scaled body slides by under the info panel's slate, head first — its scales the ammonite's own
## ammolite, of its fire's colour, lit from between like embers (card_dragon.gdshader, part 1: over the slate, under
## the words). Having passed, it breathes: a jet of flame runs out along the brass ribbon between the stone and the
## panel, from the side it left by; the brass it passed glows and cools, and the panel's badges, figures and buttons
## shrink from the heat as the flame goes over them (part 0, over the card). A tap on the stone stirs it: it comes at
## once, its embers flaring.
## Still to come (a second pass): its eye opening in the panel, following a finger.

const FIRST := 2.2            # the first passing, this long after the stone is built
const REST := [5.0, 9.0]      # between its comings
const PASS_T := 5.2           # the body sliding by
const GAP := 0.45             # then a breath held
const BREATH_T := 1.9         # the flame
const COOL_T := 5.5           # the brass cooling
## each fire of the ammolite (SpecFossil.FIRE): its colour, and the one it shifts toward
const FIRES := {
	red = [Vector3(1.0, 0.2, 0.03), Vector3(1.0, 0.66, 0.08)],
	green = [Vector3(0.12, 1.0, 0.2), Vector3(0.85, 0.95, 0.1)],
	blue = [Vector3(0.08, 0.42, 1.0), Vector3(0.1, 0.95, 0.75)],
	violet = [Vector3(0.6, 0.16, 1.0), Vector3(0.2, 0.4, 1.0)],
}

static var test_every := 0.0  # a test key (-- dragon_every=S): it comes every S s
static var test_show := ""    # a test key (-- dragon_show=pass|breath|cool): held midway, for a still

var card: Control
var view: SpecView
var info: Control
var fire := "red"
var seed_v := 0.0
var _over: ColorRect
var _slate: ColorRect
var _k := 0.0
var _t := 0.0
var _state := 0               # 0 resting, 1 passing, 2 the held breath, 3 breathing
var _at := 0.0
var _next := FIRST
var _dir := 1.0
var _by := 0.5
var _amp := 12.0
var _heat := 0.0
var _reach := 0.7
var _wake := 0.0
var _from_right := false
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, gene: Dictionary, s: Dictionary) -> void:
	if String(gene.get("fx", "")) != "dragonfire" or card_.has_meta("dragon_card"): return
	card_.set_meta("dragon_card", true)
	var cd := CardDragon.new()
	cd.card = card_
	cd.view = view_
	cd.info = info_
	cd.fire = String((gene.get("fossil", {}) as Dictionary).get("fire", "red"))
	if not FIRES.has(cd.fire): cd.fire = "red"
	cd.seed_v = float(int(s.get("id", 1)) % 977) * 0.37
	card_.add_child(cd)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dragon_every="): test_every = float(ar.get_slice("=", 1))
		if ar.begins_with("dragon_show="): test_show = ar.get_slice("=", 1)
	_over = _piece(0, self)
	# inside the info panel, over its slate (its first child) and under its words
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(hold)
	info.move_child(hold, mini(1, info.get_child_count() - 1))
	_slate = _piece(1, hold)
	tree_exiting.connect(func() -> void: if is_instance_valid(hold): hold.queue_free())
	# a tap on the stone stirs it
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
	r.material = m
	host.add_child(r)
	return r

func _stir() -> void:
	_wake = 1.0
	if _state == 0: _next = minf(_next, 0.15)
	Sfx.buzz(12)

func _begin() -> void:
	_state = 1
	_at = 0.0
	_dir = 1.0 if rng.randf() < 0.5 else -1.0
	_by = rng.randf_range(0.34, 0.66)
	_amp = rng.randf_range(8.0, 16.0)
	_reach = rng.randf_range(0.62, 0.88)
	Sfx.buzz(8)

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card):
		queue_free()
		return
	var shown := view.is_visible_in_tree()
	_t += dt
	_k = minf(1.0, _k + dt / 1.0) if shown else 0.0
	_wake = maxf(0.0, _wake - dt / 2.5)
	_heat = maxf(0.0, _heat - dt / COOL_T)
	var ig: Rect2 = card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	const WIDE := 20.0 / 3.6
	var rl := ig.position.x + Reveal.INFO_R + 6.0
	var rr := ig.end.x - Reveal.INFO_R - 6.0
	var blen := card.size.x * 1.55
	var bw := clampf(ig.size.y * 0.24, 26.0, 46.0)
	# its round: rest, slide by, hold, breathe
	if shown:
		_at += dt
		match _state:
			0:
				if _at >= _next: _begin()
			1:
				if _at >= PASS_T:
					_state = 2
					_at = 0.0
			2:
				if _at >= GAP:
					_state = 3
					_at = 0.0
					# from the side it left by, back across
					_from_right = _dir > 0.0
					Sfx.play("br_bellows")
					Sfx.play("sh_flame")
					Sfx.buzz(45)
			3:
				_heat = maxf(_heat, minf(1.0, _at / 0.5))
				if _at >= BREATH_T:
					_state = 0
					_at = 0.0
					_next = test_every if test_every > 0.0 else rng.randf_range(REST[0], REST[1])
	var pass_k := clampf(_at / PASS_T, 0.0, 1.0) if _state == 1 else -1.0
	var br := _at if _state == 3 else -1.0
	if test_show != "":
		_k = 1.0
		pass_k = 0.42 if test_show == "pass" else -1.0
		br = 0.95 if test_show == "breath" else -1.0
		_heat = 1.0 if test_show == "breath" else 0.6 if test_show == "cool" else 0.0
		_from_right = false
	# the snout's place: from off one side to the tail's end off the other
	var head := -1e5
	if pass_k >= 0.0:
		var run := card.size.x + blen + 80.0
		head = (-40.0 + run * pass_k) if _dir > 0.0 else (card.size.x + 40.0 - run * pass_k)
	# the flame: out fast, held, dying back
	var span := (rr - rl + 48.0) * _reach
	var bpow := 0.0
	var bfront := 0.0
	if br >= 0.0:
		bpow = clampf(br / 0.18, 0.0, 1.0) * clampf((BREATH_T - br) / 0.55, 0.0, 1.0)
		bfront = span * (1.0 - pow(1.0 - clampf(br / 0.75, 0.0, 1.0), 2.2)) + 30.0
	var bx0 := (rr + 24.0) if _from_right else (rl - 24.0)
	var bdir := -1.0 if _from_right else 1.0
	for r: ColorRect in [_over, _slate]:
		# in the card's own space, over the whole card (these are laid out inside the card's padding, the panel's)
		r.position = ((r.get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
		r.size = card.size
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("frame_in", Reveal.CARD_PAD)
		m.set_shader_parameter("rim_top", ig.position.y - WIDE)
		m.set_shader_parameter("rim_bot", ig.position.y)
		m.set_shader_parameter("rim_l", rl)
		m.set_shader_parameter("rim_r", rr)
		m.set_shader_parameter("k", _k)
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("head", head)
		m.set_shader_parameter("dirx", _dir)
		m.set_shader_parameter("by", ig.position.y + ig.size.y * _by)
		m.set_shader_parameter("amp", _amp)
		m.set_shader_parameter("bw", bw)
		m.set_shader_parameter("blen", blen)
		m.set_shader_parameter("wake", _wake)
		m.set_shader_parameter("bx0", bx0)
		m.set_shader_parameter("bdir", bdir)
		m.set_shader_parameter("bfront", bfront)
		m.set_shader_parameter("bpow", bpow)
		m.set_shader_parameter("heat", _heat)
		m.set_shader_parameter("breach", span)
	# the panel's badges, figures and buttons shrink from the flame as it goes over them, the nearer the more
	for n in info.find_children("*", "", true, false):
		if not (n is Label or n is Button) or not (n as Control).is_visible_in_tree(): continue
		var c := n as Control
		if c.get_parent() is Button: continue
		var at: Vector2 = card.get_global_transform().affine_inverse() * (c.get_global_transform() * (c.size * 0.5))
		var along := (at.x - bx0) * bdir
		var f := bpow * smoothstep(bfront + 10.0, bfront - 50.0, along) * exp(-maxf(0.0, at.y - ig.position.y) / 110.0)
		c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
		c.scale = Vector2(1.0, 1.0 - 0.14 * f) * (1.0 - 0.04 * f)
