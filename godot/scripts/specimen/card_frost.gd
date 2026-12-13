class_name CardFrost
extends Node
## The frost bloom (SpecPolar.frost) does not keep to its stone: now and then frost ferns creep over the card's ground
## from its brass rim inward — as the frost blooms on the stone (its cycle: SpecPolar's meta "frost"), holding while it
## holds and thawing in patches as it thaws. Only so far (CAP): a fringe round the rim and over the info panel's edges,
## the stone's oval clear. Only decoration (22.11: the first take froze the buttons and was wiped with a finger — no),
## and only the card's ground frosts: the frost is laid in two pieces under what is on the card — over the stone's
## frame under its name, over the info panel's slate under its words and buttons (shaders/card_frost.gdshader, one
## pattern across both). The frost itself is assets/fx/frost_ferns.png (art/frost_card/gen.sh, GPT).

## the frost grows in from an edge: a strip rooted on its bottom edge (art/frost_card/gen_strip.sh, GPT), laid along
## every side of a zone roots-outward (22.11: a photo of frost revealed near the rim pointed its fronds anywhere)
const TEX := preload("res://assets/fx/frost_strip.png")
## the knobs of the photo frost (the shader's growth map does the rest: along the fronds, tips last)
const K := {
	panel_depth = 0.45,    # the info panel's fringe, of DEPTH
	opacity = 0.45,        # how strong the frost is (22.11: at 0.72 it took all the attention)
	first_late = 0.0,      # the side that starts first
	late = [0.0, 0.45],    # the other sides' start, of the growth
	slow = [0.5, 0.75],    # one side, late or hardly at all
	pace = [0.75, 1.15],
}
const DEPTH := 120.0         # how deep the strip runs in from the stone's frame; the info panel, small, half of it
const CAP := 0.8             # how far it reaches at its fullest (the shader's growth)

static var test_period := 0.0   # a test key (-- frost_period=S): the cycle S s long, starting now
static var test_at := 0.0       # with it (-- frost_at=F): starting F of the way through its cycle (0.7: at the thaw)

## (11.12, user: beside the polar night the plain frost looked weak) three more: its own cold light (cold, in
## card_frost and frost_bloom), the freeze — a crackling front out from the stone over the card at each cycle's start, the
## window frosting white and clearing, rime left on the brass (card_frost_snap) — and the thaw running down the card in
## drops of water (card_amber_splat with `water`, the triceratops's drops)
const DROPS := 16
const SNAP_SHADER := preload("res://shaders/card_frost_snap.gdshader")
var _top: Control
var _snap: ColorRect
var _bbc: BackBufferCopy
var _splat: ColorRect
var _snap_t := 99.0
var _drops := []             # {x, y, r, seed, t0, slide, ph, gone}
var _next_drop := 0.0
var _first := true
var _src: Array[Vector4] = []   # where the frost runs out from: x, y, its start (s after the freeze), drop 1 / stone 0
var _ticks := 0                 # drops left to tick as they freeze
var _snapped := true            # the big crack sounded
var view: Control
var info: Control
## the photo strip (GPT) through shaders/card_frost.gdshader — or, `-- frost_code`, the frost drawn by code
## (FrostFronds; 22.11: tried, "bad" — a vector drawing beside the photo)
static var photo := true
var _fronds: Array[FrostFronds] = []

var card: Control
var phase := 0.0
var period := 16.0
var _pieces: Array[ColorRect] = []
var _was_t := 2.0
var _was_t2 := 2.0
## its own clock, by the frames (the stone's frost runs on the shader's TIME, which a recording slows with the game;
## the wall clock it was read from ran ahead of a recording)
var _now := Time.get_ticks_msec() / 1000.0
var _rng := RandomNumberGenerator.new()
var aurora := 0.0

## p: the built find; view: its stone's frame; info: the panel under it (its first child is its slate)
static func attach(card_: Control, view: Control, info: Control, p: Node3D) -> void:
	if not p.has_meta("frost"): return
	var cf := CardFrost.new()
	var m: Array = p.get_meta("frost")
	cf.phase = float(m[0])
	cf.period = float(m[1])
	cf.card = card_
	cf.aurora = 1.0 if p.has_meta("aurora") else 0.0   # (10.12: the polar night — the frost lit by the aurora)
	cf.view = view
	cf.info = info
	card_.add_child(cf)
	# (11.12, user: the polar night looks right as it is — the freeze and the drops only for the frost on its own)
	# (and in no pair: beside a second legend it would be too much)
	if cf.aurora < 0.5 and String(p.get_meta("pair", "")) == "": cf._make_top()
	card_.set_meta("frost_card", true)
	var at := (view as SpecView)._img.get_index() + 1 if view is SpecView else 1
	if not photo:
		# over the stone's picture, under the name...: from the frame's left, top and right; the stone's oval clear
		cf._fronds_in(view, at, 14, DEPTH, false)
		# over the panel's slate, under its words and buttons: from all four of its sides, shallower
		cf._fronds_in(info, 1, 15, DEPTH * 0.4, true)
		return
	# over the stone's picture, under the name, the shade, the ✕ and the callouts
	cf._piece(view, at)
	# over the panel's slate (its first child), under its words and buttons — a zone of its own: from its own four sides
	cf._piece(info, 1).set_meta("zone", 1.0)

func _fronds_in(host: Control, at: int, sides: int, depth: float, panel: bool) -> void:
	var f := FrostFronds.new()
	f.sides = sides
	f.depth = depth
	f.rng.randomize()
	if panel:
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(hold)
		host.move_child(hold, mini(at, host.get_child_count() - 1))
		hold.add_child(f)
		f.set_meta("whole", host)
	else:
		host.add_child(f)
		host.move_child(f, mini(at, host.get_child_count() - 1))
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		f.set_meta("oval", true)
	_fronds.append(f)

func _piece(host: Control, at: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/card_frost.gdshader")
	sm.set_shader_parameter("strip", TEX)
	r.material = sm
	if host is Container:
		# (a container lays its children out inside its margins: the frost goes in a holder it lays out, and itself
		# covers the whole panel — to its very edge, as the slate is drawn — 22.11: it began in a box inside the panel)
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(hold)
		host.move_child(hold, mini(at, host.get_child_count() - 1))
		hold.add_child(r)
		r.set_meta("whole", host)
	else:
		host.add_child(r)
		host.move_child(r, mini(at, host.get_child_count() - 1))
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pieces.append(r)
	return r

func _ready() -> void:
	if test_period > 0.0:
		period = test_period
		phase = -_now / period + test_at
	_rng.randomize()

## over the whole card (its frame too): the freeze, and the thaw's drops over it all
func _make_top() -> void:
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_top)
	tree_exiting.connect(func() -> void: if is_instance_valid(_top): _top.queue_free())
	_snap = ColorRect.new()
	_snap.color = Color.WHITE
	_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = SNAP_SHADER
	_snap.material = sm
	_top.add_child(_snap)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_bbc.visible = false
	_top.add_child(_bbc)
	_splat = ColorRect.new()
	_splat.color = Color.WHITE
	_splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/card_amber_splat.gdshader")
	dm.set_shader_parameter("water", 1.0)
	dm.set_shader_parameter("tone", Vector3(0.05, 0.08, 0.12))
	_splat.material = dm
	_splat.visible = false
	_top.add_child(_splat)

## the card's own space: the info panel's top, and the stone's middle
func _info_y() -> float:
	if not is_instance_valid(info): return card.size.y * 0.62
	return (card.get_global_transform().affine_inverse() * info.global_position).y

func _stone_at() -> Vector2:
	if not is_instance_valid(view): return card.size * Vector2(0.5, 0.34)
	var r: Rect2 = card.get_global_transform().affine_inverse() * view.get_global_transform() * Rect2(Vector2.ZERO, view.size)
	return Vector2(r.get_center().x, r.position.y + r.size.y * 0.45)

## (11.12, user: "I don't see what happens after the thaw") the freeze has a cause: the drops left by the thaw seize
## where they are and freeze one by one — milky, a star of frost in each — and the frost runs out from them (and from
## the stone), slower, over the card; round each a patch of rime blooms and stays while the ferns grow in
func _freeze() -> void:
	_snap_t = 0.0
	_src.clear()
	var t0 := 0.0
	var order := _drops.duplicate()
	order.shuffle()
	for d: Dictionary in order:
		if float(d.gone) >= 0.0 or float(d.get("frz", -1.0)) >= 0.0: continue
		var p: Vector2 = d.get("pos", Vector2(float(d.x), float(d.y)))
		if _drop_r(d) < 1.5: continue
		d.stop = _now               # it stops sliding at once
		d.frz = _now + t0           # and freezes a moment later, one after another
		_src.append(Vector4(p.x, p.y, t0 + 0.2, 1.0))
		t0 += _rng.randf_range(0.06, 0.14)
	# the stone freezes too (frost_bloom: it whitens from its foot), after the first drops
	var at := _stone_at()
	_src.append(Vector4(at.x, at.y, minf(t0, 0.45) + 0.15, 0.0))
	_ticks = mini(4, _src.size() - 1)
	_snapped = false
	Sfx.buzz(12)

## a drop's size now, without its freezing (gathering, drying)
func _drop_r(d: Dictionary) -> float:
	var x := _now - float(d.t0)
	return float(d.r) * smoothstep(0.0, 0.35, x) * (1.0 - smoothstep(7.0, 10.0, x))

## a drop of the thaw: on the window's glass or the panel, gathering, then running down in starts
func _drop() -> void:
	var iy := _info_y()
	var pad := Reveal.CARD_PAD + 12.0
	var x := _rng.randf_range(pad, card.size.x - pad)
	var y := _rng.randf_range(pad + 24.0, iy - 30.0) if _rng.randf() < 0.6 else _rng.randf_range(iy + 8.0, card.size.y - 80.0)
	var big := _rng.randf() < 0.25
	var r := _rng.randf_range(11.0, 15.0) if big else _rng.randf_range(6.0, 10.0)
	_drops.append({x = x, y = y, r = r, seed = _rng.randf() * 30.0, t0 = _now, slide = r * _rng.randf_range(1.6, 3.6),
		ph = _rng.randf() * TAU, gone = -1.0, floor = card.size.y - Reveal.CARD_PAD - r - 6.0})
	if big: Sfx.play("frost_drip")

func _drops_run(dt: float, thawing: bool) -> void:
	if thawing and card.scale.is_equal_approx(Vector2.ONE):
		_next_drop -= dt
		if _next_drop <= 0.0 and _drops.size() < DROPS:
			_drop()
			_next_drop = _rng.randf_range(0.12, 0.3)
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	for d: Dictionary in _drops:
		var frz := float(d.get("frz", -1.0))
		var x := _now - float(d.t0)
		var r := float(d.r) * smoothstep(0.0, 0.35, x)   # gathering out of the thaw
		var ph := float(d.ph)
		# creeping in starts and stops, never back up, down to the card's foot; a frozen one stopped where it was
		var tl := maxf(0.0, minf(_now, float(d.get("stop", 1e9))) - float(d.t0) - 0.5)
		var slid := minf(float(d.slide) * (tl + 0.6 * (sin(1.7 * tl + ph) - sin(ph)) / 1.7), maxf(0.0, float(d.floor) - float(d.y)))
		var fz := 0.0
		if frz >= 0.0:
			fz = clampf((_now - frz) / 0.45, 0.0, 1.0)
			# a frozen bead holds a while, then fades as the ferns take the card
			r = float(d.r) * (1.0 + 0.08 * fz) * (1.0 - smoothstep(4.5, 7.5, _now - frz))
			if _ticks > 0 and _now >= frz and not d.get("ticked", false):
				d.ticked = true
				_ticks -= 1
				Sfx.play("frost_tick")
		else:
			r *= 1.0 - smoothstep(7.0, 10.0, x)   # (drying, at last)
		if float(d.gone) >= 0.0:
			d.gone = float(d.gone) + dt
			r *= 1.0 - smoothstep(0.0, 0.6, float(d.gone))
		var p := Vector2(float(d.x) + sin(slid * 0.1 + ph) * 1.8, float(d.y) + slid)
		d.pos = p
		# (11.12: the wet track stayed a thin line when its drop had dried — it dries with the drop, shorter and gone)
		var left := clampf(r / maxf(float(d.r), 0.01), 0.0, 1.0) if x > 0.35 else 1.0
		if r < 0.8: r = 0.0
		a.append(Vector4(p.x, p.y, r, float(d.seed)))
		b.append(Vector4(p.x, p.y, -minf(slid, 40.0) * left * left, fz))
	var keep := []
	for i in _drops.size():
		var d: Dictionary = _drops[i]
		var frz := float(d.get("frz", -1.0))
		var alive := _now - frz < 7.5 if frz >= 0.0 else _now - float(d.t0) < 10.0
		if float(d.gone) < 0.6 and alive: keep.append(d)
	_drops = keep
	var any := false
	for q: Vector4 in a:
		if q.z > 0.05: any = true
	_splat.visible = any
	_bbc.visible = any
	if not any: return
	while a.size() < DROPS:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	_splat.position = Vector2.ZERO
	_splat.size = card.size
	var m := _splat.material as ShaderMaterial
	m.set_shader_parameter("area", card.size)
	m.set_shader_parameter("n", mini(DROPS, a.size()))
	m.set_shader_parameter("blob_a", a.slice(0, DROPS))
	m.set_shader_parameter("blob_b", b.slice(0, DROPS))

func _reroll() -> void:
	for r in _pieces:
		if not is_instance_valid(r): continue
		var sm := r.material as ShaderMaterial
		# one side gets going first, the rest after it, one of them late or hardly at all
		var L: Array = K.late
		var d := Vector4(_rng.randf_range(L[0], L[1]), _rng.randf_range(L[0], L[1]), _rng.randf_range(L[0], L[1]), _rng.randf_range(L[0], L[1]))
		d[_rng.randi() % 4] = float(K.first_late)
		d[_rng.randi() % 4] = _rng.randf_range(K.slow[0], K.slow[1])
		sm.set_shader_parameter("sd", d)
		var pc: Array = K.pace
		sm.set_shader_parameter("ss", Vector4(_rng.randf_range(pc[0], pc[1]), _rng.randf_range(pc[0], pc[1]), _rng.randf_range(pc[0], pc[1]), _rng.randf_range(pc[0], pc[1])))
		sm.set_shader_parameter("sa", Vector4(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))

func _process(dt: float) -> void:
	_now += dt
	if not is_instance_valid(card): return
	# the stone's own cycle: grow, hold, thaw (as shaders/frost_bloom.gdshader keeps it)
	var t := fposmod(_now / period + phase, 1.0)
	# a new cycle: each side of each zone its own start, pace and spot along the rim, this time
	if t < _was_t:
		_reroll()
		# and the freeze cracks out over the card (not as it opens: there the cycle is wherever it was)
		if not _first and card.is_visible_in_tree() and is_instance_valid(_top): _freeze()
	_first = false
	_was_t = t
	var grow := CAP * smoothstep(0.0, 0.5, t)
	var thaw := smoothstep(0.76, 0.98, t)
	_snap_t += dt
	if is_instance_valid(_top):
		_top.global_position = card.global_position
		_top.size = card.size
		_snap.position = Vector2.ZERO
		_snap.size = card.size
		var sm := _snap.material as ShaderMaterial
		sm.set_shader_parameter("card", card.size)
		sm.set_shader_parameter("frame_in", Reveal.CARD_PAD)
		sm.set_shader_parameter("frame_r", Reveal.CARD_R)
		sm.set_shader_parameter("info_y", _info_y())
		sm.set_shader_parameter("at", _stone_at())
		sm.set_shader_parameter("snap_t", _snap_t)
		var src := _src.duplicate()
		while src.size() < 17: src.append(Vector4(0, 0, 1e4, 0))
		sm.set_shader_parameter("src", src.slice(0, 17))
		sm.set_shader_parameter("n_src", mini(17, _src.size()))
		# the big crack, as the frost leaves the first drops
		if not _snapped and _src.size() and _snap_t >= _src[0].z:
			_snapped = true
			Sfx.play("frost_snap")
			Sfx.buzz(18)
		var rime := minf(1.0, grow / CAP) * (1.0 - thaw)
		sm.set_shader_parameter("rime", rime)
		# (13.12) the freeze long over: 12 s past its last source the fronts have crossed the card, the blooms, the
		# window's frost and the light are gone (snap: settled) — and with no rime nothing of it shows at all
		var last := -1e9
		for v: Vector4 in _src: last = maxf(last, v.z)
		var settled := _src.is_empty() or _snap_t - last > 12.0
		sm.set_shader_parameter("settled", settled)
		_snap.visible = not (settled and rime <= 0.0)
		_drops_run(dt, t > 0.74 and t < 0.995)
	var inv := card.get_global_transform().affine_inverse()
	for f in _fronds:
		if not is_instance_valid(f): continue
		if f.has_meta("whole"):
			var whole: Control = f.get_meta("whole")
			f.global_position = whole.global_position
			f.size = whole.size
		if t < _was_t2: f.regrow()
		if f.has_meta("oval"):
			# the stone's oval, in the frond layer's own space
			var o := inv * f.global_position
			f.avoid = Rect2(card.size * Vector2(0.5 - 0.36, 0.34 - 0.22) - o, card.size * Vector2(0.72, 0.44))
		# grown out along the fronds as it grows, back along them as it thaws
		f.g = f.full() * minf(1.0, grow / maxf(CAP, 0.001)) * (1.0 - thaw)
	_was_t2 = t
	for r in _pieces:
		if not is_instance_valid(r): continue
		if r.has_meta("whole"):
			var whole: Control = r.get_meta("whole")
			r.global_position = whole.global_position
			r.size = whole.size
		var sm := r.material as ShaderMaterial
		sm.set_shader_parameter("card", card.size)
		sm.set_shader_parameter("origin", inv * r.global_position)
		sm.set_shader_parameter("rsize", r.size)
		sm.set_shader_parameter("grow", grow)
		sm.set_shader_parameter("thaw", thaw)
		var z := float(r.get_meta("zone", 0.0))
		sm.set_shader_parameter("zone", z)
		sm.set_shader_parameter("opacity", float(K.opacity))
		sm.set_shader_parameter("aurora", aurora)
		sm.set_shader_parameter("cold", 1.0 - aurora)
		# (11.12) fire and ice: where lava landed the frost thaws in a ring, and creeps back over it after a while
		var hits: Array = card.get_meta("lava_hits", [])
		var hv: Array[Vector4] = []
		var wall := Time.get_ticks_msec() / 1000.0
		for h: Vector4 in hits: hv.append(Vector4(h.x, h.y, wall - h.z, h.w))
		while hv.size() < 8: hv.append(Vector4(0, 0, 999.0, 0))
		sm.set_shader_parameter("holes", hv)
		sm.set_shader_parameter("depth", DEPTH * (float(K.panel_depth) if z > 0.5 else 1.0))
