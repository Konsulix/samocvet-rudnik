class_name CardDen
extends Control
## (12.12) The cave bear's den (a beast skull's legend «den», SpecBeastFx.Denner) and its card:
## - the panel's slate is a cave wall (card_den_wall.gdshader: a scan of rock, its relief lit per pixel by two torches
##   flickering at the panel's top corners, a damp sheen, the dark of the cave below); the words and badges throw
##   shadows from the torches (card_ff_shadow, as the candles' card);
## - the torches: a wrapped stick, a real flame (the candles' card_candle_flame), smoke, sparks; they duck in a draught;
## - on the wall, what the old hunters painted (the bear walks, its legs drawn twice, as in Chauvet; hunters with
##   spears; rows of dots) — drawn to a texture the shader soaks into the rock in patchy ochre (a sheet of real
##   paintings drawn by GPT is to replace them: art/cave_paintings/);
## - the bear comes out of the dark now and then and at a tap on the stone: a growl, the torches ducking; its paw
##   rakes the wall — four gouges cut into it (lit on one wall, shadowed on the other, fresh pale stone; flowstone
##   crusting them white), chips of rock flying, the card knocked; a third tap on the stone and it strikes at once;
## - a finger on the wall leaves a hand sprayed round in ochre; and the bear answers it — beside your hand, its paw;
##   a finger held on the wall: its eyes light in the dark over the stone, it growls low, the paintings stir.
## Keys: `den_every=S` the first coming after S s (then every 14–20 s), `den_tap=S`, `den_hand=x,y` a hand at 3 s, `den_kind=0..3` how it comes (strike, looks, both paws, ambush)
## (panel points).

const FIRST := 4.0
const EVERY := Vector2(14.0, 20.0)
const GOUGE_LIFE := 9.5
const OCHRE := Color(0.62, 0.16, 0.07)
const CHAR := Color(0.12, 0.08, 0.06)
const REACH := 0.85           # a torch's reach, of the panel's width

var card: Control
var view: SpecView
var info: Control
var bear: SpecBeastFx.Denner
var _wall: ColorRect          # the cave wall, in the panel: over its slate, under its words
var _paint_vp: SubViewport    # the paintings, drawn to a texture the wall soaks in
var _paint: Control
var _bbc: BackBufferCopy
var _shadow: ColorRect        # the words' shadows from the torches
var _sticks: Control          # the flying chips (over the card)
var _glow: Control            # sparks, the warmth on the brass (added)
var _t := 0.0
var _next := FIRST
var _tap_every := 0.0
var _tap_in := 0.0
var _taps := []               # times of the last taps on the stone
var _dip := 0.0               # the torches ducking in a draught
var _figs := []               # {kind, r, flip, rot}: panel space
var _hands := []              # {p, ang, s, age, kind, seed}: panel space
var _gouges := []             # {a, b, w, age}: panel space
var _chips := []              # {p, v, rot, w, age, life, pts}: card space
var _sparks := []             # {p, v, age, life}: card space
var _jolt := -1.0             # the card knocked by the strike
var _hold := -1.0             # how long a finger has been on the wall
var _answer := []             # [time, panel point]: the bear's paw to come beside a hand
var _test_hand := Vector2(-1, -1)
var _amb: Array[AudioStreamPlayer] = []   # (12.12) the cave's hum, the torches crackling — while the card is up
var _drip_in := 2.0
var _steps := []              # its steps out of the dark, still to come (times)
var _sil_x := 0.0             # (12.12) the bear's shadow on the wall: where it stands (panel x), how dark, its pose
var _sil_k := 0.0
var _shake := 0.0             # the paintings jolted by the strike
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "den" or card_.has_meta("den_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Denner)
	if found.is_empty(): return
	card_.set_meta("den_card", true)
	p.set_meta("den_tap", true)
	var cd := CardDen.new()
	cd.card = card_
	cd.view = view_
	cd.info = info_
	cd.bear = found[0]
	card_.add_child(cd)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("den_every="): _next = float(ar.get_slice("=", 1))
		if ar.begins_with("den_kind="): bear.force = int(ar.get_slice("=", 1))
		if ar.begins_with("den_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("den_hand="):
			var xy := ar.get_slice("=", 1).split(",")
			_test_hand = Vector2(float(xy[0]), float(xy[1]))
	_tap_in = _tap_every
	# the paintings' texture
	_paint_vp = SubViewport.new()
	_paint_vp.transparent_bg = true
	_paint_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_paint_vp.size = Vector2i(64, 64)
	add_child(_paint_vp)
	_paint = Control.new()
	_paint.draw.connect(_draw_paintings)
	_paint_vp.add_child(_paint)
	# the wall
	_wall = ColorRect.new()
	_wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/card_den_wall.gdshader")
	wm.set_shader_parameter("rock_d", Keep.res("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
	wm.set_shader_parameter("rock_n", Keep.res("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
	wm.set_shader_parameter("paint", _paint_vp.get_texture())
	var st := _paint_tex("bear_stand")
	wm.set_shader_parameter("sil", st)
	wm.set_shader_parameter("sil_asp", float(st.get_width()) / st.get_height())
	_wall.material = wm
	info.add_child(_wall)
	info.move_child(_wall, mini(1, info.get_child_count() - 1))
	# (the panel is a container: when it lays out its children it puts the wall inside its margins — a strip of slate
	# was left at each side, and the words' shadows stopped at the wall's edge; it goes back over the whole panel)
	if info is Container: (info as Container).sort_children.connect(_place_wall)
	# over the card: the words' shadows, the sticks and smoke, the flames, the sparks
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = _rect_of(preload("res://shaders/card_ff_shadow.gdshader"))
	(_shadow.material as ShaderMaterial).set_shader_parameter("ff_col", Color(1.0, 0.6, 0.3))
	(_shadow.material as ShaderMaterial).set_shader_parameter("top", 2)
	(_shadow.material as ShaderMaterial).set_shader_parameter("k", 0.85)
	(_shadow.material as ShaderMaterial).set_shader_parameter("by_min", 1.0)
	(_shadow.material as ShaderMaterial).set_shader_parameter("held_on", 0.0)
	_sticks = Control.new()
	_sticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticks.draw.connect(_draw_sticks)
	add_child(_sticks)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	bear.growled.connect(_growled)
	bear.clawed.connect(_clawed)
	bear.rumbled.connect(_rumbled)
	view.tapped.connect(_call)
	for pair: Array in [["res://assets/audio/amb/cave.ogg", -24.0], ["res://assets/audio/amb/fire/burn.ogg", -30.0]]:
		var ap := AudioStreamPlayer.new()
		var snd := load(String(pair[0])) as AudioStreamOggVorbis
		if snd:
			snd = snd.duplicate() as AudioStreamOggVorbis
			snd.loop = true
		ap.stream = snd
		ap.volume_db = float(pair[1])
		add_child(ap)
		if not Save.d.get("mute", false): ap.play()
		_amb.append(ap)
	tree_exiting.connect(_rest)
	_lay_paintings.call_deferred()

func _place_wall() -> void:
	if is_instance_valid(_wall) and is_instance_valid(info):
		_wall.position = Vector2.ZERO
		_wall.size = info.size

func _rect_of(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	return r

func _rest() -> void:
	if is_instance_valid(_wall): _wall.queue_free()
	if is_instance_valid(card): card.rotation = 0.0

## the paintings on the wall (12.12: drawn by GPT, art/cave_paintings/ → assets/specimen/den/paint_*.png): the cave bear
## big, walking (when the wall comes alive it walks — the sheet has it twice, its legs drawn again, as at Chauvet), and
## three or four others about it — beasts of the ice age, hunters, rows of dots — each its own size, turned this way or
## that, a little askew; they may overlap a little, as on a real wall
const PAINT_DIR := "res://assets/specimen/den/paint_%s.png"
const OTHERS := ["bear_walk", "bear_stand", "lion_head", "bison", "horse", "lions", "reindeer", "hunters", "dots", "mammoth", "claws"]
static var _ptex := {}

static func _paint_tex(n: String) -> Texture2D:
	if not _ptex.has(n): _ptex[n] = load(PAINT_DIR % n)
	return _ptex[n]

## a frame of its walk (or its one drawing, for those that do not walk)
static func _fig_tex(n: String, frame: int) -> Texture2D:
	if not WALK_OF.has(n): return _paint_tex(n)
	var key := "%s_%d" % [WALK_OF[n], frame]
	if not _ptex.has(key): _ptex[key] = load(WALK_DIR % [WALK_OF[n], frame])
	return _ptex[key]

## (12.12) their walk cycles: 8 frames each, drawn by GPT (art/cave_paintings/walk/, cut by cut_walk.py), all facing
## right, feet on one line — the painting's legs move as it goes along the wall
const WALK_OF := {bear_walk = "bear", horse = "horse", lions = "lions", reindeer = "reindeer", bison = "bison",
	mammoth = "mammoth", hunters = "hunters"}
const WALK_FPS := {bear = 2.6, mammoth = 2.4, bison = 2.8, reindeer = 3.2, lions = 3.2, horse = 5.0, hunters = 5.0}
## how far a cycle of its walk carries it, by its length: a walk a little over half, a gallop and a run more
const STRIDE := {bear = 0.5, mammoth = 0.45, bison = 0.5, reindeer = 0.6, lions = 0.6, horse = 1.1, hunters = 0.75}
const WALKERS := ["bear_walk", "horse", "lions", "reindeer", "bison", "mammoth", "hunters"]
const FACES_RIGHT := ["bear_stand", "lion_head", "horse", "lions", "reindeer", "hunters", "mammoth", "bear_walk", "bison"]
const WALK_DIR := "res://assets/specimen/den/walk/%s_%d.png"

## a painting on the wall: where, how big, which way, how long it has been there (12.12: they come and go — soaking up
## out of the stone in patches, fading back into it; the beasts and hunters walk slowly along the wall the way they
## face, bobbing to their step; the bear stays)
func _put_fig(n: String, width: float, at: Vector2, age := 0.0, dir := 1.0) -> bool:
	var t := _fig_tex(n, 0)
	if t == null: return false
	var sz := Vector2(width, width * t.get_height() / t.get_width())
	var r := Rect2(at - sz * 0.5, sz)
	var walker := n in WALKERS
	for f: Dictionary in _figs:
		var o: Rect2 = (f.r as Rect2)
		o.position += f.get("pos", Vector2.ZERO) as Vector2
		var c := o.intersection(r)
		if c.get_area() > 0.3 * minf(o.get_area(), r.get_area()): return false
	# (12.12, the user: «turning round by a mirror mid-walk looks awful» — its way is chosen once, when it comes: right
	# as drawn, or left, mirrored; it keeps to it until it is past the wall's other edge)
	# (which way it faces as drawn: the walk sheets' bear looks left, the rest right)
	var face := -1.0 if n == "bear_walk" or (not walker and not n in FACES_RIGHT) else 1.0
	_figs.append({kind = n, r = r, flip = dir < 0.0, dir = dir, rot = rng.randf_range(-0.04, 0.04) if walker else rng.randf_range(-0.1, 0.1),
		sx = dir * face, off = Vector2.ZERO, seed = rng.randf() * 10.0, age = age,
		dur = INF if walker else rng.randf_range(7.0, 12.0), walk = 1.0 if walker else 0.0, drift = 0.0, gone = false,
		step = rng.randf() * 8.0})
	return true

func _width_of(n: String) -> float:
	var w := info.size.x
	if n == "bear_walk": return w * rng.randf_range(0.26, 0.32)
	return w * (rng.randf_range(0.13, 0.18) if n in ["dots", "claws"] else rng.randf_range(0.2, 0.28))

## another painting: a walker comes in from behind the wall's left edge; the rest soak up somewhere on it
func _spawn_fig(age := 0.0, kind := "") -> void:
	var w := info.size.x
	var h := info.size.y
	var pool: Array = [kind]
	if kind == "":
		var have := _figs.map(func(f: Dictionary) -> String: return String(f.kind))
		pool = OTHERS.filter(func(n: String) -> bool: return not n in have)
		pool.shuffle()
	for n: String in pool:
		var wd := _width_of(n)
		for k in 12:
			# (above the buttons: what is under them is never seen)
			var y := rng.randf_range(h * 0.16, h * 0.6)
			var dir := 1.0 if rng.randf() < 0.5 else -1.0
			var x := rng.randf_range(wd * 0.5 + 8.0, w - wd * 0.5 - 8.0)
			# (12.12, the user: the paintings that stand still come up only by the wall's left or right edge)
			if not n in WALKERS:
				x = rng.randf_range(wd * 0.5 + 6.0, wd * 0.5 + w * 0.1) if rng.randf() < 0.5 else rng.randf_range(w - wd * 0.5 - w * 0.1, w - wd * 0.5 - 6.0)
			if n in WALKERS and age <= 0.0: x = -wd * 0.5 + 2.0 if dir > 0.0 else w + wd * 0.5 - 2.0
			if _put_fig(n, wd, Vector2(x, y), age, dir):
				return

func _lay_paintings() -> void:
	_figs.clear()
	# (12.12, the user: no place of its own for the bear — one of them all, coming and going as they do)
	for i in rng.randi_range(2, 3): _spawn_fig(rng.randf_range(2.0, 6.0))

## it comes out of the dark: heavy steps, a breath out
func _coming() -> void:
	if not view.is_visible_in_tree(): return
	_steps = [_t + 0.05, _t + 0.42, _t + 0.78]
	Sfx.play("den_huff")

## a tap on the stone: it comes; a third tap in a row and it strikes at once
func _call() -> void:
	if not is_instance_valid(bear): return
	_taps.append(_t)
	_taps = _taps.filter(func(x: float) -> bool: return _t - x < 4.0)
	if bear.come():
		_next = rng.randf_range(EVERY.x, EVERY.y)
		_coming()
	elif _taps.size() >= 3:
		bear.pounce()

func _growled() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_growl")
	Sfx.play("den_torch")
	Sfx.buzz(40)
	_dip = 1.0

## the one that only looks: a low rumble out of the dark, a breath; the torches stir
func _rumbled() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_lurk")
	get_tree().create_timer(0.9).timeout.connect(func() -> void: if is_instance_valid(self) and view.is_visible_in_tree(): Sfx.play("den_huff"))
	Sfx.buzz(15)
	_dip = 0.4

func _panel_off() -> Vector2:
	return get_global_transform().affine_inverse() * info.get_global_rect().position

## its paw rakes the wall: four gouges cut into it, chips flying, the card knocked
func _clawed() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("bear_claw")
	Sfx.play("den_scrape")
	Sfx.buzz(120)
	get_tree().create_timer(0.7).timeout.connect(func() -> void: if is_instance_valid(self) and view.is_visible_in_tree(): Sfx.play("den_huff"))
	_jolt = 0.0
	_shake = 1.0
	var w := info.size.x
	var h := info.size.y
	# (12.12, the user: «not like claw marks»: as the bears' scratches on the walls at Chauvet — four or five thin
	# arcs side by side, spreading a little as the paw drags down, all bowed the same way, thin at both ends)
	var dir := Vector2(rng.randf_range(-0.5, 0.5), 1.0).normalized()
	var across := Vector2(-dir.y, dir.x)
	# (where its shadow's paw comes down)
	var mid := Vector2(clampf(_sil_x + w * 0.2, w * 0.25, w * 0.8), h * 0.48)
	# (its second strike, the other paw: beside the first)
	if bear.claw_i == 1: mid.x = clampf(mid.x + (w * 0.24 if mid.x < w * 0.5 else -w * 0.24), w * 0.2, w * 0.8)
	var ln := h * rng.randf_range(0.48, 0.66)
	var bow := rng.randf_range(5.0, 10.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	var nc := 4 if rng.randf() < 0.4 else 5
	for i in nc:
		var k := float(i) - (nc - 1) * 0.5
		var ll := ln * rng.randf_range(0.8, 1.0) * (1.0 - 0.1 * absf(k))
		var a := mid + across * k * 6.5 - dir * ll * 0.5 + dir * absf(k) * 3.0
		var b := mid + across * k * 9.5 + dir * ll * 0.5
		_gouges.append({a = a, b = b, w = rng.randf_range(1.5, 2.3), c = bow * rng.randf_range(0.85, 1.1), age = -0.04 * i})
	while _gouges.size() > 12: _gouges.pop_front()
	var off := _panel_off()
	for i in 22:
		var at := off + mid + across * rng.randf_range(-30.0, 30.0) + dir * rng.randf_range(-ln * 0.45, ln * 0.45)
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 5)
		var sz := rng.randf_range(1.6, 4.2)
		for k in n:
			pts.append(Vector2.from_angle(TAU * k / n + rng.randf_range(-0.3, 0.3)) * sz * rng.randf_range(0.6, 1.2))
		_chips.append({p = at, v = Vector2(rng.randf_range(-120.0, 120.0), rng.randf_range(-220.0, -40.0)), rot = rng.randf() * TAU, w = rng.randf_range(-12.0, 12.0), age = 0.0, life = rng.randf_range(0.7, 1.3), pts = pts})
	for i in 14:
		_sparks.append({p = off + mid + across * rng.randf_range(-24.0, 24.0), v = Vector2(rng.randf_range(-160.0, 160.0), rng.randf_range(-200.0, -30.0)), age = 0.0, life = rng.randf_range(0.3, 0.7)})

## a hand on the wall: sprayed round in ochre; the bear answers with its paw beside it
func _hand_at(p: Vector2, by_bear := false) -> void:
	_hands.append({p = p, ang = rng.randf_range(-0.45, 0.45), s = rng.randf_range(14.0, 18.0) * (1.15 if by_bear else 1.0), age = 0.0, kind = 1.0 if by_bear else 0.0, seed = rng.randf()})
	while _hands.size() > 10: _hands.pop_front()
	if by_bear:
		Sfx.play("den_paw")
		Sfx.buzz(30)
	else:
		Sfx.play("den_spray")
		Sfx.buzz(12)
		# (it answers — a little after, beside your hand, toward the middle of the wall)
		if bear.at < 0.0 and rng.randf() < 0.85:
			var side := 1.0 if p.x < info.size.x * 0.5 else -1.0
			var q := p + Vector2(side * rng.randf_range(34.0, 46.0), rng.randf_range(-10.0, 10.0))
			q.x = clampf(q.x, 18.0, info.size.x - 18.0)
			q.y = clampf(q.y, 18.0, info.size.y - 18.0)
			_answer.append([_t + rng.randf_range(1.0, 1.6), q])

func _on_button(pos: Vector2) -> bool:
	for n in info.find_children("*", "BaseButton", true, false):
		if (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_point(pos): return true
	return false

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var pos := Vector2.ZERO
	var press := 0
	if e is InputEventScreenTouch:
		pos = (e as InputEventScreenTouch).position
		press = 1 if (e as InputEventScreenTouch).pressed else -1
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (e as InputEventMouseButton).position
		press = 1 if (e as InputEventMouseButton).pressed else -1
	else: return
	if press < 0:
		_hold = -1.0
		return
	if not info.get_global_rect().has_point(pos) or _on_button(pos): return
	_hand_at(info.get_global_transform().affine_inverse() * pos)
	_hold = 0.0

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(bear) or not is_instance_valid(card):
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
			_call()
	if _test_hand.x >= 0.0 and _t > 3.0:
		_hand_at(_test_hand)
		_test_hand = Vector2(-1, -1)
	for st: float in _steps.duplicate():
		if _t >= st:
			_steps.erase(st)
			if shown: Sfx.play("den_step")
	_drip_in -= dt
	if _drip_in <= 0.0:
		_drip_in = rng.randf_range(2.5, 7.0)
		if shown: Sfx.play("den_drip")
	for ap: AudioStreamPlayer in _amb: ap.stream_paused = not shown
	if shown and bear.at < 0.0:
		_next -= dt
		if _next <= 0.0: _call()
	# a finger held on the wall: its eyes light in the dark, it growls low, the paintings stir
	if _hold >= 0.0: _hold += dt
	var watch := smoothstep(0.6, 1.4, _hold) if _hold >= 0.0 else 0.0
	bear.lurk = move_toward(bear.lurk, watch, dt * 1.5)
	if watch > 0.9 and shown and rng.randf() < dt / 3.0: Sfx.play("bear_lurk")
	for a: Array in _answer.duplicate():
		if _t >= float(a[0]):
			_answer.erase(a)
			if shown: _hand_at(a[1], true)
	_dip = maxf(0.0, _dip - dt * 0.8)
	# the card knocked by the strike, and steadying
	if _jolt >= 0.0:
		_jolt += dt
		card.pivot_offset = card.size * 0.5
		card.rotation = 0.03 * exp(-_jolt * 6.0) * sin(_jolt * 38.0)
		if _jolt > 1.0:
			_jolt = -1.0
			card.rotation = 0.0
	for g: Dictionary in _gouges: g.age = float(g.age) + dt
	_gouges = _gouges.filter(func(g: Dictionary) -> bool: return float(g.age) < GOUGE_LIFE)
	for hd: Dictionary in _hands: hd.age = float(hd.age) + dt
	_hands = _hands.filter(func(hd: Dictionary) -> bool: return float(hd.age) < HAND_LIFE)
	for c: Dictionary in _chips:
		c.age = float(c.age) + dt
		c.v = (c.v as Vector2) + Vector2(0, 520.0) * dt
		c.p = (c.p as Vector2) + (c.v as Vector2) * dt
		c.rot = float(c.rot) + float(c.w) * dt
	_chips = _chips.filter(func(c: Dictionary) -> bool: return float(c.age) < float(c.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) + Vector2(0, -30.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	# sparks off the torches out of sight drift in over the card's edge, now and then
	var off := _panel_off()
	for i in 2:
		var tp := off + _torch_pos(i)
		if shown and rng.randf() < dt * (1.2 + 3.0 * _dip):
			var inward := 1.0 if i == 0 else -1.0
			_sparks.append({p = tp + Vector2(inward * rng.randf_range(10.0, 22.0), rng.randf_range(-6.0, 10.0)), v = Vector2(inward * rng.randf_range(14.0, 40.0), rng.randf_range(-40.0, -8.0)), age = 0.0, life = rng.randf_range(0.8, 1.6)})
	_drive_shadow(dt)
	for f: Dictionary in _figs.duplicate(): _drive_fig(f, dt)
	_figs = _figs.filter(func(f: Dictionary) -> bool: return not bool(f.gone))
	_drive(shown, watch)

## (12.12) the bear's shadow on the wall, from the torches: as it comes out of the dark its shadow rises up the wall from
## below, over the paintings; it rears on the growl, leans in and swipes on the strike (the gouges come down where its
## paw falls), sinks away as it goes. A finger held on the wall: its shadow stirs, faint, deep down
func _drive_shadow(dt: float) -> void:
	var w := info.size.x
	var h := info.size.y
	var t := bear.at
	var k := 0.0
	var height := h
	var lean := 0.0
	var feet := h * 1.25
	if t >= 0.0:
		if _sil_k <= 0.01 and t < 0.3: _sil_x = w * rng.randf_range(0.28, 0.5)
		var rise := bear.k_rise
		var rear := bear.k_rear
		var swipe := bear.k_swipe
		var go := bear.k_go
		k = rise * (1.0 - go)
		height = h * (0.78 + 0.24 * rise + 0.14 * rear + 0.06 * swipe) * (1.0 - 0.3 * go)
		feet = h * (1.5 - 0.48 * rise + 0.5 * go)
		lean = -0.12 * rear + 0.42 * swipe
	elif bear.lurk > 0.01:
		if _sil_k <= 0.01: _sil_x = w * rng.randf_range(0.3, 0.6)
		k = 0.35 * bear.lurk
		height = h * (0.85 + 0.05 * sin(_t * 1.3))
		feet = h * 1.5
	_sil_k = move_toward(_sil_k, k, dt * 3.0)
	var wm := _wall.material as ShaderMaterial
	wm.set_shader_parameter("sil_box", Vector4(_sil_x, feet, height, _sil_k))
	wm.set_shader_parameter("sil_lean", lean)
	_shake = maxf(0.0, _shake - dt * 1.6)

## (12.12) the paintings answer it: the beasts it hunts turn from its shadow and shy away, the hunters turn to face it;
## gone, they all drift back. And they live: come, walk their way, go
func _drive_fig(f: Dictionary, dt: float) -> void:
	var n := String(f.kind)
	var r: Rect2 = f.r
	f.age = float(f.age) + dt
	# (when its shadow is on the wall, the beasts it hunts break into a run; the hunters run to it — the same way)
	var scared := _sil_k > 0.3 and n in ["horse", "lions", "reindeer", "bison", "mammoth", "hunters"]
	if WALK_OF.has(n):
		var fps := float(WALK_FPS.get(WALK_OF[n], 3.2)) * (1.8 if scared else 1.0)
		if n == "bear_walk": fps *= 1.0 + 1.2 * (smoothstep(0.6, 1.4, _hold) if _hold >= 0.0 else 0.0)
		f.step = fmod(float(f.step) + dt * fps, 8.0)
		# (12.12, «why do they tread on the spot»: it goes a stride a cycle — as far as its legs carry it, not a few
		# points a second while they stride along)
		var stride := float(STRIDE.get(WALK_OF[n], 0.5)) * r.size.x
		f.drift = float(f.drift) + float(f.get("dir", 1.0)) * stride * fps / 8.0 * dt
		# out past the wall's other edge: gone; another comes (the bear itself, round again)
		var x0 := r.position.x + float(f.drift)
		if (x0 > info.size.x + 4.0 or x0 + r.size.x < -4.0) and not bool(f.gone):
			f.gone = true
			_spawn_fig()
	f.pos = Vector2(float(f.drift), 0.0)
	# its time on the wall up: it fades back into the stone, and another soaks up somewhere
	if float(f.age) > float(f.dur) + 4.0 and not bool(f.gone):
		f.gone = true
		_spawn_fig()

## how much of a painting shows: soaking up for 2 s; one that stands still dissolves slowly back into the stone through
## its time, then is gone in 4 s
func _fig_k(f: Dictionary) -> float:
	var a := float(f.age)
	var d := float(f.dur)
	var slow := 1.0 if is_inf(d) else 1.0 - 0.45 * clampf(a / d, 0.0, 1.0)
	return smoothstep(0.0, 2.0, a) * slow * (1.0 - smoothstep(d, d + 4.0, a))

## the torches' flicker: ~0.6..1, each its own, ducking in a draught
func _flame(i: int) -> float:
	var f := 0.84 + 0.09 * sin(_t * 7.3 + i * 2.1) + 0.05 * sin(_t * 17.9 + i * 0.7) + 0.03 * sin(_t * 31.0 + i * 1.3)
	return f * (1.0 - 0.45 * _dip * (0.6 + 0.4 * sin(_t * 23.0 + i)))

## (12.12: the torches stand out of sight — past the card's sides, above the panel: on it, sticks with a flame were
## poor beside the rest, and stood on the bookmarks; their light, their warmth on the brass, their sparks are seen)
func _torch_pos(i: int) -> Vector2:
	return Vector2(-26.0 if i == 0 else info.size.x + 26.0, -34.0)

func _drive(shown: bool, watch: float) -> void:
	var off := _panel_off()
	var w := info.size.x
	# the wall
	_wall.position = Vector2.ZERO
	_wall.size = info.size
	_wall.visible = shown
	var vs := Vector2i(maxi(8, int(info.size.x * 2.0)), maxi(8, int(info.size.y * 2.0)))
	if _paint_vp.size != vs: _paint_vp.size = vs
	_paint.size = info.size * 2.0
	_paint.queue_redraw()
	var wm := _wall.material as ShaderMaterial
	wm.set_shader_parameter("area", info.size)
	wm.set_shader_parameter("now", _t)
	wm.set_shader_parameter("alive", watch)
	var ta: Array[Vector4] = []
	for i in 2:
		var tp := _torch_pos(i)
		ta.append(Vector4(tp.x, tp.y - 8.0, w * REACH, _flame(i) * 1.15))
	wm.set_shader_parameter("torch", ta)
	var ga: Array[Vector4] = []
	var gb: Array[Vector4] = []
	for g: Dictionary in _gouges:
		ga.append(Vector4((g.a as Vector2).x, (g.a as Vector2).y, (g.b as Vector2).x, (g.b as Vector2).y))
		gb.append(Vector4(float(g.w), maxf(0.0, float(g.age)), clampf(float(g.age) / 0.12, 0.0, 1.0), float(g.get("c", 0.0))))
	var ng := ga.size()
	while ga.size() < 12:
		ga.append(Vector4.ZERO)
		gb.append(Vector4.ZERO)
	wm.set_shader_parameter("gouge", ga)
	wm.set_shader_parameter("gouge2", gb)
	wm.set_shader_parameter("ng", ng)
	var ha: Array[Vector4] = []
	var hb: Array[Vector4] = []
	for hd: Dictionary in _hands:
		ha.append(Vector4((hd.p as Vector2).x, (hd.p as Vector2).y, float(hd.ang), float(hd.s)))
		hb.append(Vector4(float(hd.age), float(hd.kind), float(hd.seed), smoothstep(0.0, 0.45, float(hd.age))))
	var nh := ha.size()
	while ha.size() < 10:
		ha.append(Vector4.ZERO)
		hb.append(Vector4.ZERO)
	wm.set_shader_parameter("hand", ha)
	wm.set_shader_parameter("hand2", hb)
	wm.set_shader_parameter("nh", 0)   # (12.12: the prints go into the paintings' texture now — see _draw_paintings)
	# the words' shadows from the torches
	var la: Array[Vector4] = []
	for i in 2:
		var tp := off + _torch_pos(i) + Vector2(0, -8)
		la.append(Vector4(tp.x, tp.y, w * 0.5, _flame(i)))
	while la.size() < 16: la.append(Vector4.ZERO)
	var sm := _shadow.material as ShaderMaterial
	_shadow.position = off
	_shadow.size = info.size
	sm.set_shader_parameter("org", off)
	sm.set_shader_parameter("area", info.size)
	sm.set_shader_parameter("lights", la)
	sm.set_shader_parameter("nl", 2)
	_shadow.visible = shown
	_bbc.visible = shown
	_sticks.size = size
	_glow.size = size
	_sticks.queue_redraw()
	_glow.queue_redraw()

## the paintings, to the wall's texture (2 px a point): full pigment, the wall soaks it in patchily; when the wall comes
## alive the bear walks — its two drawings by turns
func _draw_paintings() -> void:
	var alive := smoothstep(0.6, 1.4, _hold) if _hold >= 0.0 else 0.0
	for f: Dictionary in _figs:
		var n := String(f.kind)
		var k := _fig_k(f)
		if k <= 0.0: continue
		var t := _fig_tex(n, int(float(f.get("step", 0.0))) % 8)
		var r: Rect2 = f.r
		var sh := Vector2(sin(_t * 47.0 + float(f.seed)), cos(_t * 39.0 + float(f.seed))) * 1.6 * _shake
		var c := (r.get_center() + (f.get("pos", Vector2.ZERO) as Vector2) + sh) * 2.0
		var sz := r.size * 2.0 * (0.97 + 0.03 * k)
		# (they breathe in the torchlight: the pigment comes and goes a little, each in its own time)
		var br := 0.84 + 0.16 * sin(_t * 0.9 + float(f.seed)) * (0.6 + 0.4 * sin(_t * 0.37 + float(f.seed) * 2.0))
		_paint.draw_set_transform(c, float(f.rot), Vector2(float(f.sx), 1.0))
		_paint.draw_texture_rect(t, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, br * k))
	# (12.12) the hands and the bear's paws: prints drawn by GPT (art/cave_paintings/prints/, cut_prints.py) —
	# stencils blown in ochre or soot round an empty hand, palms pressed in paint; the bear's own paw with its claws.
	# Into the same texture as the paintings: the wall soaks them in alike
	for hd: Dictionary in _hands:
		var ag := float(hd.age)
		var k := smoothstep(0.0, 0.45, ag) * (1.0 - smoothstep(HAND_LIFE - 6.0, HAND_LIFE, ag))
		if k <= 0.0: continue
		var names: Array = PAWS if float(hd.kind) > 0.5 else HANDS
		var t := _print_tex(String(names[int(float(hd.seed) * 997.0) % names.size()]))
		var sz := float(hd.s) * (4.2 if float(hd.kind) > 0.5 else 4.4) * 2.0
		_paint.draw_set_transform((hd.p as Vector2) * 2.0, float(hd.ang), Vector2.ONE)
		# (twice: the pigment thick enough to hold on the rock — blown ochre is thin)
		for rep in 2: _paint.draw_texture_rect(t, Rect2(-Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, k))
	_paint.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const HAND_LIFE := 20.0
const HANDS := ["stencil_0", "stencil_1", "stencil_2", "stencil_soot", "print_0", "print_1"]
const PAWS := ["paw_0", "paw_1", "paw_2"]

static func _print_tex(n: String) -> Texture2D:
	var key := "print:" + n
	if not _ptex.has(key): _ptex[key] = load("res://assets/specimen/den/prints/%s.png" % n)
	return _ptex[key]

## the chips of rock flying off the strike
func _draw_sticks() -> void:
	for c: Dictionary in _chips:
		var k := 1.0 - float(c.age) / float(c.life)
		var pts := PackedVector2Array()
		for q: Vector2 in c.pts as PackedVector2Array: pts.append((c.p as Vector2) + q.rotated(float(c.rot)))
		_sticks.draw_colored_polygon(pts, Color(0.55, 0.47, 0.38, k))

static var _warm: GradientTexture2D

static func _warm_tex() -> GradientTexture2D:
	if _warm == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_warm = GradientTexture2D.new()
		_warm.gradient = gr
		_warm.fill = GradientTexture2D.FILL_RADIAL
		_warm.fill_from = Vector2(0.5, 0.5)
		_warm.fill_to = Vector2(1.0, 0.5)
		_warm.width = 128
		_warm.height = 128
	return _warm

func _draw_glow() -> void:
	var off := _panel_off()
	# the fire's warmth spilling over the card's edge from the torches out of sight: on the brass of its sides and the
	# panel's corners, flickering with them
	for i in 2:
		var tp := off + _torch_pos(i)
		var f := _flame(i)
		# (one soft radial falloff — five stacked discs read as rings)
		var r := 130.0 * (0.92 + 0.08 * f)
		_glow.draw_texture_rect(_warm_tex(), Rect2(tp - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.5, 0.16, 0.3 * f))
	for s: Dictionary in _sparks:
		var k := 1.0 - float(s.age) / float(s.life)
		_glow.draw_circle(s.p, 1.4, Color(1.0, 0.7, 0.3, k))
		_glow.draw_circle(s.p, 3.5, Color(1.0, 0.45, 0.12, 0.25 * k))
