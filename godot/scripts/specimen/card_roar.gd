class_name CardRoar
extends Control
## (12.12) The lion's roar (a beast skull's legend «roar», SpecBeastFx.Roarer) and its card:
## - at rest its mane's golden light breathes on the brass of the frame and the panel's ribbon;
## - a tap on the stone: it roars — its head of light thrown forward, and a shock wave goes out from its muzzle
##   over the card: a ring of light, the words and badges bent away as it reaches them (grass in a gust) and
##   springing back, the buttons rattled, the brass humming in rings; a heavy buzz;
## - a second tap while it roars (or just after): a swipe of its paw — three glowing gashes slashed across the card,
##   white-hot at first, cooling to orange and a dark red, then closing up;
## - left alone a while it lies down: its light sinks to a smoulder, a low growl now and then; a tap wakes it.
## Keys: `roar_tap=S` a tap every S seconds (a second one after it — a swipe — if `roar_swipe`).

const SWIPE_IN := 1.6         # how long after a roar a tap is a swipe
const REST_AFTER := 18.0      # seconds untouched before it lies down
const WAVE := 760.0           # the shock wave's pace, pt/s
const GASH_LIFE := 9.0

var card: Control
var view: SpecView
var info: Control
var lion: SpecBeastFx.Roarer
var _in: Control              # the gashes' dark cuts, in the panel: over its slate, under its words
var _pelt: ColorRect          # (12.12) the panel's slate is its pelt (card_pelt.gdshader), under the cuts and the words
const NAP_PX := 3.0           # points of the panel per pixel of the nap
var _nap_img: Image           # which side of the fur shows (a two-sided sequin): 0 sand .. 1 the dark side
var _nap_tex: ImageTexture
var _nap_cur := PackedFloat32Array()
var _nap_tgt := PackedFloat32Array()
var _nap_w := 0
var _nap_h := 0
var _nap_busy := 0.0          # seconds the nap is still turning
var _last_at := Vector2.INF
var _g_from := Vector2.INF   # where and when this touch began (a quick sideways flick is the stack's, not the fur's)
var _g_t := 0.0
var _test_stroke := false
var _test_leo := false
var _test_care := -2.0        # a test: a finger combing the whole pelt blind, row by row; careful pauses while it growls
var _test_blind := false
var _test_pos := Vector2(-1, -1)
var _test_vex := false
var _test_pet := false
var _bristle := 0.0
var _glow: Control            # the mane's light, the wave, the hot edges: added light over the card
var _t := 0.0
var _idle := 0.0
var _wave := -1.0             # seconds since the roar
var _wave_at := Vector2.ZERO  # where it went out from (card space)
var _bend := []               # [Control, its centre in card space, own colour, k]
var _rattle := []             # [Control, rest position]
var _gashes := []             # {a, b, age, w}: card space
var _last_roar := -99.0
var _tap_every := 0.0
var _tap_in := 0.0
var _tap_swipe := false
# (12.12) its mood, from how the pelt is stroked: with the grain it calms — purrs, the fur warms, it lies down and
# sleeps; ruffled against it, it is vexed — its coat twitches, it growls, it roars, and at last it rakes the pelt
var _calm := 0.0
var _ire := 0.0
var _ire_was := 0.0
var _petted := -99.0          # when it was last stroked with the grain
var _pet_x := 0.5             # where (0..1 across the panel)
var _pet_k := 0.0
var _purr_in := 0.0
var _twitch := 0.0
# (12.12) a secret in its fur: the stars of Leo, each lit where the fur is turned to its dark side over it; all nine
# found, they join into the constellation and it roars in gold — once, a geode when the card is closed
const LEO := [Vector2(0.78, 0.86), Vector2(0.75, 0.6), Vector2(0.7, 0.4), Vector2(0.75, 0.2), Vector2(0.86, 0.1),
	Vector2(0.93, 0.25), Vector2(0.38, 0.36), Vector2(0.4, 0.72), Vector2(0.1, 0.55)]
const LEO_N := ["Regulus", "Eta Leonis", "Algieba", "Adhafera", "Rasalas", "Ras Elased", "Zosma", "Chertan", "Denebola"]
const LEO_LINES := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [2, 6], [6, 8], [8, 7], [7, 0], [6, 7]]
const LEO_LUCK := 5.0
var stone := {}
var _found := [false, false, false, false, false, false, false, false, false]
var _star_t := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _leo := -1.0              # seconds since the last star was found (the lines drawing, the golden roar)
var _angered := false         # (12.12) it roared in anger this time (the award: the stars found without that)
var _ire_max := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D, s := {}) -> void:
	if fx != "roar" or card_.has_meta("roar_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Roarer)
	if found.is_empty(): return
	card_.set_meta("roar_card", true)
	p.set_meta("roar_tap", true)
	var cr := CardRoar.new()
	cr.card = card_
	cr.view = view_
	cr.info = info_
	cr.lion = found[0]
	cr.stone = s
	# (found before: the stars shine on — unless the award is still to win: then they hide again to be found anew,
	# without a second geode)
	if bool(s.get("leo_done", false)) and Awards.n("leo_calm") > 0:
		cr._found = [true, true, true, true, true, true, true, true, true]
		cr._leo = 99.0
	card_.add_child(cr)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("roar_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar == "roar_swipe": _tap_swipe = true
		if ar == "pelt_stroke": _test_stroke = true
		if ar == "leo_all": _test_leo = true
		if ar == "leo_careful": _test_care = 0.0
		if ar == "leo_blind": _test_care = -1.0; _test_blind = true
		if ar == "pelt_vex": _test_vex = true
		if ar == "pelt_pet": _test_pet = true
	_tap_in = _tap_every
	_pelt = ColorRect.new()
	_pelt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/card_pelt.gdshader")
	pm.set_shader_parameter("fur", preload("res://assets/specimen/lion/fur.jpg"))
	pm.set_shader_parameter("seed", rng.randf() * 20.0)
	_pelt.material = pm
	info.add_child(_pelt)
	_in = Control.new()
	_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_in)
	info.move_child(_pelt, mini(1, info.get_child_count() - 1))
	info.move_child(_in, mini(2, info.get_child_count() - 1))
	_nap_fit.call_deferred()
	# (12.12: the panel is a container — when it lays its children out it puts these inside its margins, a strip of
	# its slate left at each side until the next frame; they go back over the whole panel right after it)
	if info is Container: (info as Container).sort_children.connect(func() -> void:
		for n: Control in [_in, _pelt]:
			if is_instance_valid(n) and is_instance_valid(info):
				n.position = Vector2.ZERO
				n.size = info.size)
	_in.draw.connect(_draw_cuts)
	_in.draw.connect(_draw_tufts)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	# (12.12, the user: the drawn eye — away too; its mood is in its sounds, the pelt's warmth and its anger)
	add_child(_glow)
	lion.roared.connect(_roared)
	view.tapped.connect(_tap)
	tree_exiting.connect(_rest)

func _rest() -> void:
	if is_instance_valid(_in): _in.queue_free()
	if is_instance_valid(_pelt): _pelt.queue_free()
	_unbend()

## the words and the buttons back as they were
func _unbend() -> void:
	for b: Array in _bend:
		if is_instance_valid(b[0]):
			(b[0] as Control).rotation = 0.0
			(b[0] as Control).self_modulate = b[2]
	for r: Array in _rattle:
		if is_instance_valid(r[0]): (r[0] as Control).position = r[1]

## a tap on the stone: a roar — or, while it roars, a swipe of its paw
func _tap() -> void:
	_idle = 0.0
	if not is_instance_valid(lion): return
	if _t - _last_roar < SWIPE_IN and _t - _last_roar > 0.25:
		_swipe()
		return
	if lion.roar(): _last_roar = _t + SpecBeastFx.Roarer.T_ROAR

## the nap's picture, its size the panel's (made again if the panel is resized)
func _nap_fit() -> void:
	var w := maxi(8, int(ceil(info.size.x / NAP_PX)))
	var h := maxi(8, int(ceil(info.size.y / NAP_PX)))
	if w == _nap_w and h == _nap_h: return
	_nap_w = w
	_nap_h = h
	_nap_cur.resize(w * h)
	_nap_cur.fill(0.0)
	_nap_tgt.resize(w * h)
	_nap_tgt.fill(0.0)
	_nap_img = Image.create(w, h, false, Image.FORMAT_L8)
	_nap_tex = ImageTexture.create_from_image(_nap_img)
	var pm := _pelt.material as ShaderMaterial
	pm.set_shader_parameter("nap", _nap_tex)
	pm.set_shader_parameter("nap_px", Vector2(NAP_PX, NAP_PX))

## a dab of the finger: the fur under it turned — brushed up (against the grain) it shows its dark side, brushed
## down or across it lies smooth and sand-coloured again
func _dab(at: Vector2, dv: Vector2) -> void:
	_nap_fit()
	# (12.12, the user: draw any way, wipe downward) only a stroke with the grain — the way the fur lies, down and a
	# little fanned out to the sides (as card_pelt's `base`) — lays it smooth; any other way turns it to its dark side
	var lie := Vector2.from_angle(PI * 0.5 + (at.x - info.size.x * 0.5) / maxf(info.size.x, 1.0) * 0.55)
	var to := 0.0 if dv.normalized().dot(lie) > 0.7 else 1.0
	# its mood: each dab a little calmer (with the grain) or more vexed (against it)
	if to == 0.0:
		_calm = minf(1.0, _calm + 0.012)
		_ire = maxf(0.0, _ire - 0.01)
		_petted = _t
		_pet_x = at.x / maxf(info.size.x, 1.0)
	else:
		_ire = minf(1.2, _ire + 0.011)
		_calm = maxf(0.0, _calm - 0.04)
	# (a finger is not a round pen: a few smaller touches scattered round its path, each its own size)
	for j in 3:
		var r := rng.randf_range(7.0, 16.0) / NAP_PX
		var off := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * 9.0
		var cx := (at.x + off.x) / NAP_PX
		var cy := (at.y + off.y) / NAP_PX
		for y in range(maxi(0, int(cy - r - 1)), mini(_nap_h, int(cy + r + 2))):
			for x in range(maxi(0, int(cx - r - 1)), mini(_nap_w, int(cx + r + 2))):
				var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
				if d > r: continue
				var i := y * _nap_w + x
				_nap_tgt[i] = lerpf(_nap_tgt[i], to, smoothstep(r, r * 0.4, d) * rng.randf_range(0.6, 1.0))
	_nap_busy = 0.6
	_seek_stars()

## the nap turning toward what the finger left (quick, a flip), and the picture sent on
func _nap_turn(dt: float) -> void:
	if _nap_busy <= 0.0: return
	_nap_busy -= dt
	var k := minf(1.0, dt * 14.0)
	for i in _nap_cur.size():
		var c := _nap_cur[i]
		var g := _nap_tgt[i]
		if c == g: continue
		c = move_toward(c, g, k) if absf(g - c) < 0.02 else lerpf(c, g, k)
		_nap_cur[i] = c
		_nap_img.set_pixel(i % _nap_w, i / _nap_w, Color(c, c, c))
	_nap_tex.update(_nap_img)

## the roar shakes the coat: its wave lays the fur smooth again as it passes
func _nap_shake() -> void:
	if _nap_w == 0 or _wave < 0.0: return
	var front := _wave * WAVE
	var at := (info.get_global_transform().affine_inverse() * get_global_transform()) * _wave_at
	for y in _nap_h:
		for x in _nap_w:
			var i := y * _nap_w + x
			if _nap_tgt[i] > 0.0 and Vector2((x + 0.5) * NAP_PX, (y + 0.5) * NAP_PX).distance_to(at) < front:
				_nap_tgt[i] = 0.0
				_nap_busy = 0.6

## a star of Leo's: where it is in the panel (points)
func _star_at(i: int) -> Vector2:
	var v: Vector2 = LEO[i]
	return Vector2(info.size.x * (0.07 + 0.86 * v.x), info.size.y * (0.08 + 0.52 * v.y))

## a star is found where the fur over it is turned to the dark side
func _seek_stars() -> void:
	if _leo >= 0.0 or _nap_w == 0: return
	var all := true
	for i in LEO.size():
		if _found[i]:
			continue
		var p := _star_at(i)
		var x := clampi(int(p.x / NAP_PX), 0, _nap_w - 1)
		var y := clampi(int(p.y / NAP_PX), 0, _nap_h - 1)
		if _nap_tgt[y * _nap_w + x] > 0.6:
			_found[i] = true
			_star_t[i] = _t
			Sfx.play("ff_chime")
			Sfx.buzz(12)
		else:
			all = false
	if all: _leo_found()

## all nine: the lines join them, it roars in gold — and once a stone, a geode when the card is closed
func _leo_found() -> void:
	_leo = 0.0
	_ire = 0.0
	Sfx.play("reveal", 4)
	Sfx.buzz(80)
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(lion):
			lion.roar())
	Awards.once("leo_stars")
	Diag.note("lion's stars found, its anger at most %.2f%s" % [_ire_max, ", it roared" if _angered else ""])
	print("LEO found angered=%s ire_max=%.2f t=%.1f" % [_angered, _ire_max, _t])
	if not _angered: Awards.once("leo_calm")
	if stone.is_empty() or bool(stone.get("leo_done", false)): return
	stone.leo_done = true
	var far := Save.reached()
	var deep := Data.depths(far).size() - 1
	var gs := {}
	for n in 16:
		var g := Stones.roll(Save.next_uid(), far, LEO_LUCK, deep)
		if bool(g.get("legend", false)): continue
		g.area = far
		if gs.is_empty() or int(g.get("value", 0)) > int(gs.get("value", 0)): gs = g
	Save.owe(gs)
	Save.persist()
	Diag.note("the lion's stars found: a geode owed")
	var tree := get_tree()
	card.tree_exiting.connect(func():
		tree.create_timer(0.35).timeout.connect(func(): GeodeOpen.run([gs], {title = "The lion's stars", short = true})))

## its mood each frame: calm or vexed
func _mood(dt: float, shown: bool) -> float:
	_calm = maxf(0.0, _calm - dt * 0.012)
	_ire = maxf(0.0, _ire - dt * 0.05)
	_twitch = maxf(0.0, _twitch - dt * 2.5)
	# vexed: the coat twitches, it growls, it roars, it rakes the pelt
	if shown:
		if _ire_was < 0.35 and _ire >= 0.35:
			_twitch = 1.0
			Sfx.play("lion_growl")
			Sfx.buzz(20)
		if _ire_was < 0.7 and _ire >= 0.7:
			_twitch = 1.0
			if _leo < 0.0: _angered = true
			if lion.roar(): _last_roar = _t + SpecBeastFx.Roarer.T_ROAR
		if _ire_was < 1.0 and _ire >= 1.0:
			_swipe()
			_ire = 0.35
	_ire_was = _ire
	_ire_max = maxf(_ire_max, _ire)
	# calm: while stroked it purrs (a low rumble, a soft buzz in time)
	var stroking := _t - _petted < 0.7
	if shown and stroking and _calm > 0.12:
		_purr_in -= dt
		if _purr_in <= 0.0:
			_purr_in = 1.25
			Sfx.play("lion_purr")
			Sfx.buzz(6)
	return smoothstep(0.45, 0.95, _calm)

## a finger over the pelt turns its nap like a two-sided sequin: up against the grain it shows the dark side (the touch is not taken — but the
## stack of cards in the inventory does not flip to the next stone on a stroke)
func _input(e: InputEvent) -> void:
	if not is_instance_valid(info) or not info.is_visible_in_tree(): return
	var at := Vector2.INF
	if e is InputEventScreenDrag: at = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0: at = (e as InputEventMouseMotion).position
	elif (e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and not (e as InputEventMouseButton).pressed):
		_last_at = Vector2.INF
		return
	if at == Vector2.INF: return
	var lp := info.get_global_transform_with_canvas().affine_inverse() * at
	if not Rect2(Vector2.ZERO, info.size).has_point(lp):
		_last_at = Vector2.INF
		return
	if _last_at == Vector2.INF:
		_last_at = lp
		_g_from = lp
		_g_t = Time.get_ticks_msec() / 1000.0
		return
	var dv := lp - _last_at
	if dv.length() < 6.0: return
	# (along the way it went, a dab every few points)
	var n := int(dv.length() / 6.0) + 1
	for k in n:
		_dab(_last_at + dv * (float(k + 1) / n), dv)
	_last_at = lp
	_idle = 0.0
	# (12.12, «I can't flip to the next lion card»: every stroke held the stack still) a quick flick mostly sideways is
	# the inventory's swipe to the next stone — only a slower stroke, or one that goes up or down, keeps it
	var g := lp - _g_from
	var flick := Time.get_ticks_msec() / 1000.0 - _g_t < 0.45 and absf(g.x) > absf(g.y) * 1.5
	if not flick: Engine.set_meta("card_turn_ms", Time.get_ticks_msec())

## (12.12, «the lion itself barely shows»: its head is behind the skull) its eyes in the skull's sockets answer the
## hand: half-shut gold slits while it is petted, wide and burning red-orange when vexed, a soft ember otherwise;
## on the card, where the sockets are (only those turned to us)
func _eyes() -> Array:
	var out := []
	var gh: SpecBeastFx.Ghost = lion.ghost
	if gh == null: return out
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var inv := get_global_transform().affine_inverse()
	for e: Array in gh.eye_pts:
		var w: Vector3 = lion.global_transform * (e[0] as Vector3)
		var out_dir: Vector3 = (lion.global_transform.basis * ((e[1] as Vector3) - (e[2] as Vector3))).normalized()
		var face := out_dir.dot((cam.global_position - w).normalized())
		if face < 0.05: continue
		var c := inv * (view.get_global_transform() * (cam.unproject_position(w) * k))
		var rim: Vector3 = lion.global_transform * ((e[0] as Vector3) + lion.global_transform.basis.inverse() * cam.global_transform.basis.x * float(e[3]))
		var r := (inv * (view.get_global_transform() * (cam.unproject_position(rim) * k))).distance_to(c)
		out.append([c, maxf(r, 3.0), face])
	return out

func _draw_eyes() -> void:
	var pet := lion.pet
	var vex := lion.vex
	var calm := 0.3 * (1.0 - lion.rest)
	var on := maxf(maxf(pet, vex), calm)
	if on < 0.02: return
	for e: Array in _eyes():
		var c: Vector2 = e[0]
		var r: float = float(e[1]) * 1.6
		var face: float = e[2]
		# open: a slit when petted, wide when vexed; it blinks now and then
		var blink := 1.0 - smoothstep(0.93, 1.0, absf(sin(_t * 0.7)))
		var h := lerpf(lerpf(0.45, 0.14, pet), 0.95, vex) * blink
		var col := Color(1.0, 0.78, 0.35).lerp(Color(1.0, 0.3, 0.08), vex)
		var a := minf(1.0, on * 1.8) * (0.4 + 0.6 * face) * (0.85 + 0.15 * sin(_t * (3.0 + 20.0 * vex)))
		# the glow round it, then the almond itself, then a hot pupil
		for i in 3:
			var g := 1.0 + i * 0.9
			_glow.draw_set_transform(c, 0.0, Vector2(1.0, h * (1.0 + i * 0.4)))
			_glow.draw_circle(Vector2.ZERO, r * g, Color(col, a * (0.45 - i * 0.13)))
		_glow.draw_set_transform(c, 0.0, Vector2(1.0, h))
		_glow.draw_circle(Vector2.ZERO, r * 0.8, Color(col.lightened(0.3), a))
		_glow.draw_set_transform(c, 0.0, Vector2(lerpf(0.35, 0.18, vex), h))
		_glow.draw_circle(Vector2.ZERO, r * 0.7, Color(1.0, 0.95, 0.8, a * 0.8))
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## the skull's muzzle on the card (where the wave goes out from)
func _muzzle() -> Vector2:
	var cam := view.studio.cam
	var gh: SpecBeastFx.Ghost = lion.ghost
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(lion.global_transform * gh.nose) * k)
	var c := get_global_transform().affine_inverse() * g
	return Vector2(clampf(c.x, 20.0, size.x - 20.0), clampf(c.y, 20.0, size.y - 20.0))

func _roared() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("lion_roar")
	Sfx.buzz(140)
	_wave = 0.0
	_wave_at = _muzzle()
	_last_roar = _t
	_bristle = 1.0
	# what bends in its wind: the words and the badges; what rattles: the buttons
	_unbend()
	_bend.clear()
	_rattle.clear()
	var inv := get_global_transform().affine_inverse()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		l.pivot_offset = Vector2(l.size.x * 0.5, l.size.y)
		_bend.append([l, inv * l.get_global_rect().get_center(), l.self_modulate, rng.randf_range(0.7, 1.2)])
	for n in info.find_children("*", "BaseButton", true, false):
		var bt := n as Control
		if bt.is_visible_in_tree(): _rattle.append([bt, bt.position])

## a swipe of its paw: three gashes slashed across the card
func _swipe() -> void:
	if not view.is_visible_in_tree(): return
	lion.swipe()
	Sfx.play("lion_swipe")
	Sfx.buzz(70)
	# (12.12, «just white stripes»: the claws tear the pelt itself — card_pelt.gdshader's `rips`: torn open to the
	# dark hide beneath, the fur at the lips ragged and lifted; four claws, bowed alike, raking down across it)
	var ps := info.size
	var dir := Vector2(rng.randf_range(0.35, 0.8) * (1.0 if rng.randf() < 0.5 else -1.0), 1.0).normalized()
	var across := Vector2(-dir.y, dir.x)
	var mid := Vector2(ps.x * rng.randf_range(0.3, 0.7), ps.y * rng.randf_range(0.35, 0.55))
	var ln := ps.y * rng.randf_range(0.8, 1.0)
	var bow := rng.randf_range(6.0, 14.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	for i in 4:
		var k := float(i) - 1.5
		var o := across * k * 26.0 + dir * (-absf(k) * 6.0 + rng.randf_range(-5.0, 5.0))
		var ll := ln * rng.randf_range(0.82, 1.0) * (1.0 - 0.12 * absf(k))
		_gashes.append({a = mid + o - dir * ll * 0.5, b = mid + o + dir * ll * 0.5, age = -0.03 * i,
			w = rng.randf_range(8.0, 11.0) * (1.0 - 0.15 * absf(k)), bow = bow, seed = rng.randf() * 50.0})
	while _gashes.size() > 8: _gashes.pop_front()
	_tufts(mid, dir)

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(lion) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	# (a test: a finger drawn across the pelt, left to right in an arc, at 2 s)
	if _test_stroke and _t > 2.0 and _t < 2.8:
		var k := (_t - 2.0) / 0.8
		var p := Vector2(info.size.x * (0.1 + 0.8 * k), info.size.y * (0.55 - 0.25 * sin(k * PI)))
		var p0 := Vector2(info.size.x * (0.1 + 0.8 * (k - 0.02)), info.size.y * (0.55 - 0.25 * sin((k - 0.02) * PI)))
		_dab(p, p - p0)
	# (tests: every star found at 2 s; ruffling, zig-zag across, from 2 s; petting, down strokes, from 2 s)
	if _test_leo and _t > 2.0 and _leo < 0.0:
		for i in LEO.size():
			var sp := _star_at(i)
			_dab(sp + Vector2(-3, 0), Vector2(1, 0))
	if (_test_vex or _test_pet) and _t > 2.0 and _t < 9.0:
		var ph := fmod((_t - 2.0) * 1.3, 1.0)
		var xx := info.size.x * (0.15 + 0.7 * fmod(floor((_t - 2.0) * 1.3) * 0.37, 1.0))
		var p := Vector2(xx + (sin(ph * 25.0) * 30.0 if _test_vex else 0.0), info.size.y * (0.1 + 0.6 * ph))
		var p0 := Vector2(xx + (sin((ph - 0.02) * 25.0) * 30.0 if _test_vex else 0.0), info.size.y * (0.1 + 0.6 * (ph - 0.02)))
		var dv := (p - p0) if _test_pet else Vector2(p.x - p0.x, -(p.y - p0.y))
		_dab(p, dv)
	if _test_care > -2.0 and _t > 2.0 and _leo < 0.0:
		var care := not _test_blind
		if care and _ire > 0.3: _test_care = 1.0      # it growled: wait for it to settle
		if _test_care > 0.0:
			_test_care -= dt
			if _ire > 0.05: _test_care = maxf(_test_care, 0.05)
		else:
			# rows 14 pt apart, right then left, a slight lift on each stroke (so the fur turns), 140 pt/s
			if _test_pos.x < 0.0: _test_pos = Vector2(8.0, 6.0)
			var row := int(_test_pos.y / 14.0)
			var dirx := 1.0 if row % 2 == 0 else -1.0
			var np := _test_pos + Vector2(dirx * 140.0 * dt, 0.0)
			if np.x > info.size.x - 8.0 or np.x < 8.0:
				np = Vector2(clampf(np.x, 8.0, info.size.x - 8.0), _test_pos.y + 14.0)
				if np.y > info.size.y * 0.75: np.y = 6.0
			_dab(np, Vector2(dirx, -0.35))
			_test_pos = np
			if Engine.get_process_frames() % 120 == 0: print("CARE t=%.1f pos=%s ire=%.2f found=%d" % [_t, _test_pos, _ire, _found.count(true)])
	position = Vector2.ZERO
	size = card.size
	_glow.size = size
	_in.position = Vector2.ZERO
	_in.size = info.size
	_pelt.position = Vector2.ZERO
	_pelt.size = info.size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tap()
			if _tap_swipe:
				get_tree().create_timer(SpecBeastFx.Roarer.T_ROAR + 0.5).timeout.connect(func() -> void:
					if is_instance_valid(self): _tap())
	# left alone, it lies down; a growl now and then while it lies
	_idle += dt
	var lying := maxf(smoothstep(REST_AFTER, REST_AFTER + 3.0, _idle), _mood(dt, shown))
	if _ire > 0.3: lying = 0.0
	lion.rest = lying
	# its head answers the hand: leaning to it while petted, dropped and trembling when vexed
	_pet_k = move_toward(_pet_k, (1.0 if _t - _petted < 0.7 else 0.0) * smoothstep(0.05, 0.4, _calm + 0.15), dt * 2.0)
	lion.pet = _pet_k
	lion.pet_side = lerpf(lion.pet_side, clampf((_pet_x - 0.5) * 2.0, -1.0, 1.0), minf(1.0, dt * 4.0))
	lion.vex = smoothstep(0.25, 0.95, _ire)
	if _leo >= 0.0: _leo += dt
	if shown and lying > 0.9 and rng.randf() < dt / 9.0: Sfx.play("lion_growl")
	# the wave going out: the words bend away as it reaches them and spring back
	if _wave >= 0.0:
		_wave += dt
		var front := _wave * WAVE
		for b: Array in _bend:
			var l := b[0] as Control
			if not is_instance_valid(l): continue
			var c: Vector2 = b[1]
			var d := c.distance_to(_wave_at)
			var since := (front - d) / WAVE
			var k := 0.0
			if since > 0.0: k = exp(-since * 3.2) * sin(since * 11.0 + 1.2) * float(b[3])
			var away := signf(c.x - _wave_at.x)
			l.rotation = away * 0.32 * k
			var hot := clampf(absf(k) * 1.4, 0.0, 1.0)
			l.self_modulate = (b[2] as Color).lerp(Color(1.0, 0.85, 0.5), hot * 0.6)
		for r: Array in _rattle:
			var bt := r[0] as Control
			if not is_instance_valid(bt): continue
			var d2 := (get_global_transform().affine_inverse() * bt.get_global_rect().get_center()).distance_to(_wave_at)
			var since2 := (front - d2) / WAVE
			var j := exp(-maxf(since2, 0.0) * 4.0) * (1.0 if since2 > 0.0 else 0.0)
			bt.position = (r[1] as Vector2) + Vector2(sin(_t * 90.0), cos(_t * 77.0)) * 2.6 * j
		if _wave > 2.4:
			_wave = -1.0
			_unbend()
	for g: Dictionary in _gashes: g.age = float(g.age) + dt
	for f: Dictionary in _tuft:
		f.age = float(f.age) + dt
		f.v = (f.v as Vector2) * (1.0 - dt * 1.5) + Vector2(0, 220.0) * dt
		f.p = (f.p as Vector2) + (f.v as Vector2) * dt
		f.a = float(f.a) + dt * 4.0
	_tuft = _tuft.filter(func(f: Dictionary) -> bool: return float(f.age) < float(f.life))
	_gashes = _gashes.filter(func(g: Dictionary) -> bool: return float(g.age) < GASH_LIFE)
	_bristle = maxf(0.0, _bristle - dt * 0.55)
	# the pelt: its strokes slowly standing up again (a stroke lasts ~6 s), the roar's wave through it
	var pm := _pelt.material as ShaderMaterial
	pm.set_shader_parameter("size", info.size)
	_nap_shake()
	_nap_turn(dt)
	pm.set_shader_parameter("warm", smoothstep(0.1, 0.8, _calm) * (0.6 + 0.4 * (1.0 if _t - _petted < 0.7 else 0.0)))
	pm.set_shader_parameter("twitch", _twitch)
	var ra := PackedVector4Array()
	var rb := PackedVector4Array()
	for g: Dictionary in _gashes:
		var gk := _gash_k(g)
		var a: Vector2 = g.a
		var b: Vector2 = a.lerp(g.b as Vector2, gk.x)
		ra.append(Vector4(a.x, a.y, b.x, b.y))
		# w: width; y: how open (heals: the fur closing over it); z: seed; w: the bow
		rb.append(Vector4(float(g.w), gk.y * (1.0 - 0.5 * smoothstep(2.0, GASH_LIFE, float(g.age))), float(g.get("seed", 0.0)), float(g.get("bow", 0.0))))
	while ra.size() < 8:
		ra.append(Vector4.ZERO)
		rb.append(Vector4.ZERO)
	pm.set_shader_parameter("rips", ra)
	pm.set_shader_parameter("rips2", rb)
	pm.set_shader_parameter("rip_n", _gashes.size())
	pm.set_shader_parameter("vex", smoothstep(0.2, 0.9, _ire))
	var st := PackedVector4Array()
	for i in LEO.size():
		var sp := _star_at(i)
		var k := 0.0
		if _found[i]: k = smoothstep(0.0, 0.25, _t - float(_star_t[i])) if _leo < 0.0 or _leo > 90.0 else 1.0
		st.append(Vector4(sp.x, sp.y, k, 1.0 if _found[i] else 0.0))
	pm.set_shader_parameter("stars", st)
	# (12.12: the stars and lines went across the words — «Value 371» struck through) the words' boxes: the stars and
	# lines fade under them
	var wr := PackedVector4Array()
	var to_panel := info.get_global_transform().affine_inverse()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or wr.size() >= 16: continue
		var rr := l.get_global_rect()
		var a0 := to_panel * rr.position
		var a1 := to_panel * rr.end
		wr.append(Vector4(a0.x, a0.y, a1.x, a1.y))
	var wn := wr.size()
	while wr.size() < 16: wr.append(Vector4.ZERO)
	pm.set_shader_parameter("words", wr)
	pm.set_shader_parameter("word_n", wn)
	var ln := PackedVector4Array()
	for l: Array in LEO_LINES:
		var a := _star_at(int(l[0]))
		var b := _star_at(int(l[1]))
		ln.append(Vector4(a.x, a.y, b.x, b.y))
	pm.set_shader_parameter("lines", ln)
	pm.set_shader_parameter("leo", clampf(_leo / 1.6, 0.0, 1.0) if _leo >= 0.0 else 0.0)
	pm.set_shader_parameter("leo_flash", exp(-maxf(_leo - 1.6, 0.0) * 1.5) * smoothstep(1.4, 1.7, _leo) if _leo >= 0.0 and _leo < 90.0 else 0.0)

	pm.set_shader_parameter("wave_at", (info.get_global_transform().affine_inverse() * get_global_transform()) * _wave_at)
	pm.set_shader_parameter("wave_r", _wave * WAVE if _wave >= 0.0 else -1.0)
	pm.set_shader_parameter("wave_k", 1.0 - smoothstep(1.0, 2.2, _wave) if _wave >= 0.0 else 0.0)
	pm.set_shader_parameter("settle", lying)
	_glow.queue_redraw()
	_in.queue_redraw()

## how much of a gash is drawn yet (a slash: fast), and how it fades as it closes
func _gash_k(g: Dictionary) -> Vector2:
	var age := float(g.age)
	return Vector2(clampf(age / 0.14, 0.0, 1.0), 1.0 - smoothstep(GASH_LIFE - 3.0, GASH_LIFE, age))

## the gashes' dark cuts in the slate (under the words)
func _draw_cuts() -> void:
	var off := info.get_global_transform().affine_inverse() * get_global_transform().origin
	for g: Dictionary in []:
		var k := _gash_k(g)
		if k.x <= 0.0: continue
		var a: Vector2 = off + (g.a as Vector2)
		var b: Vector2 = a.lerp(off + (g.b as Vector2), k.x)
		_slash(_in, a, b, float(g.w) * 1.6, Color(0.04, 0.02, 0.02, 0.85 * k.y))
		# the torn slate's pale lip along one side
		var n := (b - a).normalized().orthogonal()
		_slash(_in, a + n * float(g.w) * 0.9, b + n * float(g.w) * 0.9, float(g.w) * 0.35, Color(0.75, 0.7, 0.62, 0.35 * k.y))

## tufts of fur torn out by the claws: flung off and falling, turning (drawn over the pelt, under the words)
var _tuft := []
func _tufts(mid: Vector2, dir: Vector2) -> void:
	for i in 14:
		_tuft.append({p = mid + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)),
			v = (dir.orthogonal() * rng.randf_range(-1.0, 1.0) + Vector2(0, -0.6)) * rng.randf_range(60.0, 170.0),
			a = rng.randf() * TAU, s = rng.randf_range(7.0, 13.0), life = rng.randf_range(0.7, 1.3), age = 0.0,
			dark = rng.randf() < 0.4})

func _draw_tufts() -> void:
	for f: Dictionary in _tuft:
		var k := 1.0 - float(f.age) / float(f.life)
		if k <= 0.0: continue
		var p: Vector2 = f.p
		var col := Color(0.25, 0.12, 0.05, 0.9 * k) if bool(f.dark) else Color(0.85, 0.62, 0.32, 0.9 * k)
		# a clump: a dozen hairs from one root, fanned a little, curving
		for j in 12:
			var an := float(f.a) + (float(j) - 5.5) * 0.06
			var l := float(f.s) * (0.6 + 0.5 * fmod(float(j) * 0.37, 1.0))
			var q := p + Vector2.from_angle(an) * l * 0.5
			var e := q + Vector2.from_angle(an + 0.25) * l * 0.5
			_in.draw_polyline(PackedVector2Array([p, q, e]), Color(col, col.a * (0.5 + 0.5 * fmod(float(j) * 0.61, 1.0))), 0.7, true)

## a tapered stroke: thin at both ends
func _slash(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	var m := a.lerp(b, 0.45)
	ci.draw_colored_polygon(PackedVector2Array([a, m + n * w, b, m - n * w]), c)

func _draw_glow() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# the mane's light on the brass: a warm breath round the frame, dimmer as it lies down
	var lie := lion.rest if is_instance_valid(lion) else 0.0
	var br := (0.16 + 0.07 * sin(_t * 1.3)) * lerpf(1.0, 0.35, lie)
	if _wave >= 0.0: br += 0.5 * exp(-_wave * 2.0)
	var gold := Color(1.0, 0.7, 0.25)
	for i in 4:
		var inset := 3.0 + i * 3.0
		_glow.draw_rect(r.grow(-inset), Color(gold, br * (0.55 - i * 0.12)), false, 3.0)
	# the shock wave: a ring of light going out from its muzzle, and a fainter one behind it
	if _wave >= 0.0:
		for j in 2:
			var w2 := _wave - j * 0.16
			if w2 <= 0.0: continue
			var rad := w2 * WAVE
			var fade := exp(-w2 * 1.6)
			_glow.draw_arc(_wave_at, rad, 0.0, TAU, 96, Color(1.0, 0.8, 0.45, 0.55 * fade), 9.0 - j * 3.0, true)
			_glow.draw_arc(_wave_at, rad * 0.97, 0.0, TAU, 96, Color(1.0, 0.6, 0.2, 0.25 * fade), 18.0, true)
	# (the gashes are torn in the pelt now: card_pelt.gdshader)
	for g: Dictionary in []:
		var k := _gash_k(g)
		if k.x <= 0.0: continue
		var a: Vector2 = g.a
		var b: Vector2 = a.lerp(g.b, k.x)
		var heat := 1.0 - smoothstep(0.0, 4.0, float(g.age))
		var col := Color(1.0, 0.95, 0.8).lerp(Color(1.0, 0.45, 0.1), smoothstep(0.0, 0.5, 1.0 - heat)).lerp(Color(0.6, 0.08, 0.04), smoothstep(0.5, 1.0, 1.0 - heat))
		_slash(_glow, a, b, float(g.w) * (0.8 + heat), Color(col, (0.35 + 0.65 * heat) * k.y))
		_slash(_glow, a, b, float(g.w) * 3.0, Color(col, 0.18 * heat * k.y))
