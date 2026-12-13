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

const PX := 3.0               # the candles' layer: its pixels a point (as on an iPhone: at 2.5 it was scaled up, its edges stepped)
const PITCH := 0.32           # the camera's look down on them (their tops' craters seen)
const MARGIN := 40.0
const MARGIN_TOP := 70.0
const NIGHT := 0.86
const REACH := 70.0           # a candle's light on the card, in points
const GUST_EVERY := Vector2(20.0, 30.0)
const GUST_T := 1.1           # a draught crosses the card in this long
const PICK_R := 40.0          # how near a flame a finger must press to take it (a finger is wide, the flame sways)
const WICK_R := 16.0          # how near a wick the flame on a finger must come to light it

const SHADOW_TOP := 3           # (9.12) the shadows of the words: of the 3 strongest flames at each point only (all ~10 cost 1 ms)
const BURN_PT := 0.5             # how many points of its height a lit candle burns down a second (9.12: fast
								# enough to see while the card is open — 0.07 took minutes)
static var test_burn := 1.0     # a test key (-- candle_burn=K): K times faster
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
var _held := false            # the flame stays on the finger after a tap on a flame: tap a wick to light it
var _lit_now := false         # this press lit a wick
var _press_at := Vector2.ZERO
var _press_t := 0.0
var _held_t := 0.0
var _crackle: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var _wax_mat: ShaderMaterial
var _noise: FastNoiseLite
var _crusts := []             # [MeshInstance3D, its card height]
# (9.12) the candles' song: each candle rings its own note as it catches — the tallest the lowest, up a pentatonic
# scale to the smallest; now and then the skull's candle hums the scale through, its flame pulsing with each note.
# Light them all in that order (tallest first) — the light turns cold and pale, for good, and a geode waits.
# Nothing tells the player; once a stone
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28, 31, 33, 36]
const SONG_LUCK := 5.0
var COLD := Color(0.55, 0.22, 0.75)     # (9.12) after the song: the light the colour of the find's crystals (_gem_of)
var stone := {}
var _skull_mats := []          # the skull's own candle: its flame's material, its halo's, its light
var _seq := 0                  # how many of the song lit in order so far
var _melody := []              # (9.12) the song: the candles' notes in this stone's own order — not by their heights
var _songs := 0                # how many candles sing (their notes 0 .. _songs - 1)
var _tint := 0.0               # 0 warm .. 1 the cold light after the song
var _tint_to := 0.0
var _hum_next := 10.0
var _hum_t := -1.0             # the skull humming: seconds since it began
var _hum_k := 0.0              # its flame's pulse
var _hum_db := -22.0           # (louder when asked for with a tap)
var _notes: Array[AudioStreamPlayer] = []
var _note_i := 0
static var test_taps := 0.0    # a test key (-- candle_taps=S): at S s every candle goes out, then taps — real touches,
                              # as on the phone — on the skull's flame and on each wick in turn
var _taps_i := -1
static var test_song := 0.0    # a test key (-- candle_song=S): at S s every candle is put out and lit again in the song's order

## the colour of the find's crystals: its crown's (or any crystal's) albedo, brought up to a clear bright hue; none —
## a witch's violet
static func _gem_of(p: Node3D) -> Color:
	for n in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.has_meta("crystal"): continue
		var mat := mi.material_override
		if mat == null and mi.mesh and mi.mesh.get_surface_count() > 0: mat = mi.mesh.surface_get_material(0)
		if mat is ShaderMaterial:
			var a = (mat as ShaderMaterial).get_shader_parameter("albedo")
			if a is Vector3 or a is Color:
				var c := Color(a.x, a.y, a.z) if a is Vector3 else (a as Color)
				# (a pale or grey crystal keeps a hint of its hue, not a white flame)
				return Color.from_hsv(c.h, clampf(c.s * 1.4, 0.6, 1.0), 1.0)
		if mat is StandardMaterial3D:
			var c2 := (mat as StandardMaterial3D).albedo_color
			return Color.from_hsv(c2.h, clampf(c2.s * 1.4, 0.6, 1.0), 1.0)
	return Color(0.55, 0.22, 0.75)

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D, s := {}) -> void:
	# (11.12: or the second of a pair — the witch's fire, its first Yaga's)
	if (fx != "candle" and String(p.get_meta("pair", "")) != "witch") or card_.has_meta("candle_card"): return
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
	cc.stone = s
	if bool(s.get("candle_done", false)):
		cc._tint = 1.0
		cc._tint_to = 1.0
	cc._skull_mats = [m.get("flame"), m.get("halo"), m.get("light")]
	cc.COLD = _gem_of(p)
	p.set_meta("candle_tap", true)
	cc.witch = String(p.get_meta("pair", "")) == "witch"
	card_.add_child(cc)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	rng.randomize()
	if _bench_on: rng.seed = 7   # (one layout for every bench run: the costs comparable)
	_next_gust = test_gust if test_gust > 0.0 else rng.randf_range(10.0, 16.0)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = _rect_of(preload("res://shaders/card_ff_shadow.gdshader"))
	(_shadow.material as ShaderMaterial).set_shader_parameter("by_min", 1.0)   # (12.12: the brass rim casts nothing)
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
	var bell := load("res://assets/audio/sfx/bowl_ping.ogg") as AudioStream
	for k in 5:
		var np := AudioStreamPlayer.new()
		np.stream = bell
		add_child(np)
		_notes.append(np)
	_hum_next = rng.randf_range(8.0, 12.0)
	_place.call_deferred()
	_tune.call_deferred()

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
	# (9.12: 4x — at 2x the candles' and drips' outlines stood out in steps)
	_vp.msaa_3d = Viewport.MSAA_4X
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
	moon.light_energy = 0.7
	_vp.add_child(moon)
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)

## a card point (x right, y down) into the layer's world: the plane z = 0, its height stretched by the camera's tilt
## (the card's size as the main thread last saw it: the altar's builder thread may not ask the card)
var _csz := Vector2.ZERO
func _w(p: Vector2) -> Vector3:
	return Vector3(p.x - _csz.x * 0.5, (_csz.y * 0.5 - p.y) / cos(PITCH), 0.0)

## the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## the altar: a thick crust of old wax along the brass band over the panel, icicles of it hanging over the edge, and
## a lesser one over each button; candles all along it, two deep — fat pillars hollowed round their flames, tall
## tapers, tealights, melted heaps with a wick in them (9.12, after photos of altars: wax everywhere, not a few sticks)
## (13.12) the altar is built on a worker thread, off the tree (on the main one the candles and the crust held the
## card's opening ~0.4 s); what the thread needs of the card is read here first, and the altar goes in whole
var _root: Node3D            # where the candles and crusts are put while they are built
var _cs_b := []
var _crusts_b := []
func _place() -> void:
	if not is_instance_valid(info): return
	var to_card0 := card.get_global_transform().affine_inverse()
	var ig0: Rect2 = to_card0 * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	var brs: Array[Rect2] = []
	for nb in info.find_children("*", "Button", true, false):
		var b := nb as Button
		if not b.is_visible_in_tree(): continue
		brs.append(to_card0 * b.get_global_transform() * Rect2(Vector2.ZERO, b.size))
	_csz = card.size
	_root = Node3D.new()
	_cs_b = []
	_crusts_b = []
	var id := WorkerThreadPool.add_task(func() -> void: _place_build(ig0, brs), true, "candles")
	var tree := get_tree()
	var me: WeakRef = weakref(self)
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	if me.get_ref() == null or not is_instance_valid(_vp):
		_root.free()
		return
	_vp.add_child(_root)
	_cs = _cs_b
	_crusts = _crusts_b

func _place_build(ig: Rect2, brs: Array[Rect2]) -> void:
	_wax_mat = ShaderMaterial.new()
	_wax_mat.shader = preload("res://shaders/candle_wax.gdshader")
	_wax_mat.set_shader_parameter("wax_col", _wax.lerp(Color(0.86, 0.76, 0.56), 0.6))
	_noise = FastNoiseLite.new()
	_noise.seed = rng.randi()
	_noise.frequency = 0.08
	# the candles on the band: spread along it, at two depths, none in another
	var x0 := ig.position.x + 14.0
	var x1 := ig.end.x - 14.0
	var kinds := ["pillar", "pillar", "taper", "tealight", "heap", "twin", "bent"]
	var placed := []   # [x, z, r]
	# (9.12: fewer and bigger — a dozen little ones read as a border strip, not as candles)
	var n := rng.randi_range(5, 7)
	var order := range(n)
	for k in range(n - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t: int = order[k]
		order[k] = order[j]
		order[j] = t
	for k in n * 6:
		if placed.size() >= n: break
		# (the first few are always the big ones: an altar of tealights alone read as a row of dots)
		var kind: String = ["pillar", "pillar", "taper", "twin"][placed.size()] if placed.size() < 4 else kinds[rng.randi() % kinds.size()]
		# (each in its own share of the band, kinds shuffled over them: 9.12, left to chance they bunched up)
		var slot: int = order[placed.size()]
		var x := lerpf(x0, x1, (float(slot) + rng.randf_range(0.2, 0.8)) / float(n))
		var z := rng.randf_range(-6.0, 4.0)
		var r := _radius_of(kind)
		var ok := true
		for q: Array in placed:
			if Vector2(x, z).distance_to(Vector2(float(q[0]), float(q[1]))) < r + float(q[2]) + 1.5: ok = false
		if not ok: continue
		placed.append([x, z, r])
		_cs_b.append(_candle(Vector2(x, ig.position.y), z, kind, r))
	# the band's crust, its mounds round the candles' feet
	var mounds := []
	for c: Dictionary in _cs_b: mounds.append([float((c.spot as Vector2).x), float(c.z), float(c.r)])
	_crust(x0 - 8.0, x1 + 8.0, ig.position.y, -11.0, 8.0, 7.0, 34.0, mounds, ig)
	# the buttons: a lesser crust each, a low candle or two on it
	for br: Rect2 in brs:
		# (9.12: a whole strip of crust along a button read as a white plank — now each candle has its own puddle,
		# its wax run over the button's edge)
		var xs := [br.position.x + br.size.x * rng.randf_range(0.12, 0.3)]
		if rng.randf() < 0.6: xs.append(br.position.x + br.size.x * rng.randf_range(0.7, 0.88))
		for x: float in xs:
			var kind: String = ["tealight", "heap", "pillar", "tealight"][rng.randi() % 4]
			var r := _radius_of(kind) * 0.72
			var c := _candle(Vector2(x, br.position.y + 1.0), rng.randf_range(-1.5, 1.5), kind, r, 20.0 if kind == "pillar" else 0.0)
			_cs_b.append(c)
			var w := r * rng.randf_range(2.4, 3.2)
			_crust(x - w, x + w * rng.randf_range(0.8, 1.2), br.position.y + 1.0, -4.0, 3.0, 2.4, 10.0, [[x, float(c.z), r]], Rect2())

func _radius_of(kind: String) -> float:
	match kind:
		"pillar": return rng.randf_range(10.0, 14.0)
		"taper": return rng.randf_range(4.2, 5.2)
		"tealight": return rng.randf_range(6.5, 8.0)
		"heap": return rng.randf_range(9.0, 12.0)
		"twin": return rng.randf_range(12.0, 15.0)
		"bent": return rng.randf_range(4.2, 5.0)
	return 5.0

## a crust of wax along a ledge from x0 to x1 at card height y (its front at z1, its back at z0), up to hmax thick and
## heaped round the candles' feet; icicles of wax hanging off its front edge, up to drip long (longer by the ends of
## the panel, where nothing is written: `quiet` the panel's rect — none if empty)
func _crust(x0: float, x1: float, y: float, z0: float, z1: float, hmax: float, drip: float, mounds: Array, quiet: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cx := _csz.x * 0.5
	var nx := maxi(4, int((x1 - x0) / 0.5))
	var nz := 7
	# (its front edge wavers: bulges rolled forward, bays between them)
	# (and its ends round off: pulled back and thinned — 9.12: it ended in a square wall over a button's corner)
	var endk := func(x: float) -> float:
		var e := clampf(minf(x - x0, x1 - x) / 14.0, 0.0, 1.0)
		return sqrt(e * (2.0 - e))
	var front := func(x: float) -> float: return lerpf(z0 + 1.0, z1 + 3.5 * _noise.get_noise_2d(x * 0.9, 40.0) + 1.5, float(endk.call(x)))
	var hgt := func(x: float, z: float) -> float:
		# (rolling mounds, no fine teeth: 9.12, a fine noise made its top edge a saw)
		var h := hmax * (0.3 + 0.7 * (_noise.get_noise_2d(x * 0.8, z * 1.4) * 0.5 + 0.5))
		for m: Array in mounds:
			var d := Vector2(x - float(m[0]), (z - float(m[1])) * 1.2).length()
			h += hmax * 0.9 * exp(-pow(d / (float(m[2]) * 1.6), 2.0))
		# (thinning to its sides and its back)
		var e: float = endk.call(x)
		return h * e * smoothstep(z0, z0 + 3.0, z) + 0.3
	var P := func(x: float, z: float) -> Vector3: return Vector3(x - cx, float(hgt.call(x, z)), z)
	var col := func(v: Vector3) -> Color: return Color(clampf(0.55 + v.y / hmax * 0.4, 0.4, 1.0), 0, 0)
	var add := func(v: Vector3) -> void:
		st.set_color(col.call(v))
		st.add_vertex(v)
	for ix in nx:
		var xa := lerpf(x0, x1, float(ix) / nx)
		var xb := lerpf(x0, x1, float(ix + 1) / nx)
		for iz in nz:
			# (each corner on its own x: 9.12, the right corners took the left's front — the edge went in steps, and
			# the sheet below, following the smooth front, showed holes along it)
			var ua := float(iz) / nz
			var ub := float(iz + 1) / nz
			var a: Vector3 = P.call(xa, lerpf(z0, float(front.call(xa)), ua))
			var b: Vector3 = P.call(xb, lerpf(z0, float(front.call(xb)), ua))
			var c2: Vector3 = P.call(xb, lerpf(z0, float(front.call(xb)), ub))
			var d: Vector3 = P.call(xa, lerpf(z0, float(front.call(xa)), ub))
			for v: Vector3 in [a, d, c2, a, c2, b]: add.call(v)
	# its front: one sheet of wax from the crust's top edge down over the brass, and the same sheet runs down in
	# fingers — wide at the root, a rounded drop at the end (9.12: separate icicles stuck out from under the crust's
	# lip, "налеплено одно на другое"; wax runs over as one mass)
	var drips := []   # [x, length below the lip, half width]
	var nd := int((x1 - x0) / 5.5)
	for k in nd:
		# (the wax runs over where candles stand, in bunches)
		var x := rng.randf_range(x0 + 10.0, x1 - 10.0)
		var near := 1e9
		if not mounds.is_empty() and rng.randf() < 0.75:
			var m: Array = mounds[rng.randi() % mounds.size()]
			x = float(m[0]) + rng.randf_range(-1.0, 1.0) * float(m[2]) * 1.4
			x = clampf(x, x0 + 10.0, x1 - 10.0)
		for m: Array in mounds: near = minf(near, absf(x - float(m[0])) / float(m[2]))
		var u := rng.randf() * (1.0 if near < 1.6 else 0.45)
		var len := lerpf(2.0, drip * 0.6, pow(u, 1.6))
		if quiet.size.x > 0.0 and (x < quiet.position.x + 40.0 or x > quiet.end.x - 40.0) and rng.randf() < 0.5:
			len = rng.randf_range(drip * 0.5, drip)
		elif rng.randf() < 0.08: len = rng.randf_range(drip * 0.4, drip * 0.7)
		# (over the panel's words they stay short)
		if quiet.size.x > 0.0 and x > quiet.position.x + 40.0 and x < quiet.end.x - 40.0: len = minf(len, drip * 0.45)
		var w := rng.randf_range(1.1, 2.0) * (1.5 if near < 1.0 and rng.randf() < 0.5 else 1.0)
		drips.append([x, len, w])
	# for each x: how far the wax hangs below the lip, and how thick it stands out there
	var hang := func(x: float) -> Vector2:
		var base := (2.0 + 2.5 * (_noise.get_noise_2d(x * 0.7, 80.0) * 0.5 + 0.5)) * float(endk.call(x)) + 0.3
		var best := 0.0
		var thick := 0.0
		for d: Array in drips:
			var dx := absf(x - float(d[0]))
			var w: float = d[2]
			var root := w * 2.6        # (it widens into the lip: a fillet, not a peg)
			if dx > root: continue
			var body := 1.0 - smoothstep(w * 0.55, w, dx)          # the finger itself
			var fil := pow(1.0 - dx / root, 2.0)                    # the flare at its root
			var cap := sqrt(maxf(0.0, 1.0 - pow(dx / w, 2.0))) * w * 0.9   # its rounded end
			var l: float = maxf(float(d[1]) * body + cap * body, float(d[1]) * 0.18 * fil + fil * 1.5)
			if l > best:
				best = l
				thick = w * 0.85 * sqrt(maxf(0.0, 1.0 - pow(dx / maxf(w, 0.01), 2.0)))
		return Vector2(base + best, thick)
	# (the same columns as the crust's: on the seam their points must be the very same, or pixel cracks show)
	var ncol := nx
	var step := (x1 - x0) / float(nx)
	var rows := 9
	var sheet := []
	for ic in ncol + 1:
		var x := lerpf(x0, x1, float(ic) / nx)
		var zf: float = front.call(x)
		# (starting a little back under the crust's top, so no crack shows where they meet)
		# (tucked a little under the crust's edge: the two meshes, of different steps, leave no pinholes)
		var top: Vector3 = P.call(x, lerpf(z0, zf, 1.0))
		var tuck: Vector3 = P.call(x, zf - 2.5) - Vector3(0, 1.2, 0)
		var hv: Vector2 = hang.call(x)
		var lip := -(2.0 + 2.5 * (_noise.get_noise_2d(x * 0.7, 80.0) * 0.5 + 0.5)) * float(endk.call(x))
		var col_pts := []
		for ir in rows + 1:
			var s := float(ir) / rows
			var yy := lerpf(top.y, -hv.x, s)
			# (the lip rolls forward over the edge; down the finger it stands out round, swelling into its drop)
			var below := clampf((lip - yy) / maxf(hv.x + lip, 0.5), 0.0, 1.0) if yy < lip else 0.0
			var roll := 1.4 * sin(clampf(s * 2.2, 0.0, 1.0) * PI * 0.5) * float(endk.call(x))
			var z := zf + lerpf(roll, hv.y + 0.4, smoothstep(0.0, 0.3, below)) + hv.y * 0.5 * smoothstep(0.75, 1.0, below)
			if ir == rows: z = zf + 0.3
			# (its first row is the tucked top itself: it took the front's z and left a slit under the crust's edge)
			if ir == 0:
				col_pts.append(tuck)
				col_pts.append(top)
				continue
			col_pts.append(Vector3(x - cx, yy, z))
		sheet.append(col_pts)
	for ic in ncol:
		var a: Array = sheet[ic]
		var b: Array = sheet[ic + 1]
		for ir in rows + 1:
			for v: Vector3 in [a[ir], a[ir + 1], b[ir + 1], a[ir], b[ir + 1], b[ir]]:
				# (what stands out catches the light; the sheet between the fingers and under the lip is in shade)
				var zf2: float = front.call(v.x + cx)
				st.set_color(Color(clampf(0.62 + 0.18 * (v.z - zf2), 0.55, 1.0), 0, 0))
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _wax_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	mi.position = _w(Vector2(cx, y))
	_crusts_b.append([mi, y])

## a hanging drip of wax: a tapering, wavering stem with a drop swelling at its end
func _icicle(st: SurfaceTool, top: Vector3, len: float, r0: float, col: Callable) -> void:
	var seg := 6
	var rings := maxi(3, int(len / 2.0))
	var sw := rng.randf() * 10.0
	var ring := func(i: int) -> Array:
		var u := float(i) / float(rings)
		var y := -len * u
		var r := r0 * (1.0 - 0.6 * u) + r0 * 0.55 * exp(-pow((1.0 - u) * 6.0, 2.0))
		var off := Vector3(sin(u * 4.0 + sw) * 0.5, 0, 0)
		var out := []
		for s in seg:
			var a := TAU * s / seg
			out.append(top + off + Vector3(cos(a) * r, y, sin(a) * r * 0.8))
		return out
	var prev: Array = ring.call(0)
	for i in range(1, rings + 1):
		var cur: Array = ring.call(i)
		for s in seg:
			var a: Vector3 = prev[s]
			var b: Vector3 = prev[(s + 1) % seg]
			var c: Vector3 = cur[(s + 1) % seg]
			var d: Vector3 = cur[s]
			for v: Vector3 in [a, b, c, a, c, d]:
				st.set_color(Color(0.85, 0, 0))
				st.add_vertex(v)
		prev = cur
	var tip := top + Vector3(0, -len - r0 * 0.5, 0)
	for s in seg:
		for v: Vector3 in [prev[s], prev[(s + 1) % seg], tip]:
			st.set_color(Color(0.9, 0, 0))
			st.add_vertex(v)

## one candle at a card point on its ledge (z: how deep on it): its body, its wick(s), lights
func _candle(at: Vector2, z: float, kind: String, r: float, hmax := 0.0) -> Dictionary:
	var c := {spot = at, z = z, kind = kind, r = r, seed = rng.randf() * 50.0}
	var node := Node3D.new()
	_root.add_child(node)
	c.node = node
	var h := 0.0
	var bend := 0.0
	var hollow := 0.25
	match kind:
		"pillar":
			h = rng.randf_range(32.0, 66.0)
			hollow = 0.5
		"taper": h = rng.randf_range(50.0, 72.0)
		"tealight":
			h = rng.randf_range(5.0, 7.0)
			hollow = 0.35
		"heap":
			h = rng.randf_range(12.0, 20.0)
			hollow = 0.15
		"twin":
			h = rng.randf_range(26.0, 40.0)
			hollow = 0.45
		"bent":
			h = rng.randf_range(44.0, 60.0)
			bend = rng.randf_range(10.0, 16.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	if hmax > 0.0: h = minf(h, hmax)
	var mi := MeshInstance3D.new()
	mi.mesh = _body_mesh(h, r, bend, rng.randf() * 20.0, kind, hollow)
	mi.material_override = _wax_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	c.body = mi
	c.h = h
	c.burn = 1.0
	c.wicks = []
	var flames := []
	var fy := h - r * hollow * 0.6 if kind in ["pillar", "twin", "tealight"] else h
	if kind == "twin":
		flames = [Vector2(-r * 0.42, fy), Vector2(r * 0.42, fy)]
	else: flames = [Vector2(bend, fy)]
	for f: Vector2 in flames:
		var wk := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.4
		wm.bottom_radius = 0.55
		wm.height = 3.5
		wm.radial_segments = 6
		wk.mesh = wm
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.06, 0.04, 0.03)
		wk.material_override = wmat
		wk.position = Vector3(f.x, f.y + 0.8, 0)
		node.add_child(wk)
		(c.wicks as Array).append(wk)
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
		l.omni_range = 40.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.position = Vector3(f.x, f.y + 6.0, 4.0)
		node.add_child(l)
		c.lights.append(l)
	return c

## a candle's body, lathed: lumpy, wax runs down its side from the rim (a pillar heavy with them), its top hollowed
## round the wick under a ragged lip; a heap is all lumps; bent: its top swept aside (a candle sagged in the heat)
func _body_mesh(h: float, r: float, bend: float, sd: float, kind: String, hollow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 32
	var rings := maxi(4, int(h / 2.5))
	var drips := []
	var nd := 4 + int(fmod(sd * 7.0, 3.0)) + (6 if kind == "pillar" else (4 if kind in ["twin", "heap"] else 1))
	for k in nd:
		# (some run all the way down into the pool at its foot)
		var down := fmod(sd * (k + 3) * 0.618, 1.0)
		var full := fmod(sd * (k + 5) * 0.414, 1.0) < 0.4
		drips.append([fmod(sd * (k + 1) * 2.399, TAU), h * (1.05 if full else 0.2 + 0.7 * down), r * (0.12 + 0.16 * fmod(sd * k * 1.3, 1.0))])
	var lump := 0.25 if kind == "heap" else 0.06
	var pt := func(ri: int, a: float) -> Vector3:
		var y := h * float(ri) / float(rings)
		var u := y / h
		# (9.12: broad slow swellings up its length — with y * 0.9 the outline went in a fine saw)
		var rr := r * (1.0 - 0.05 * u) * (1.0 + lump * sin(a * 3.0 + sd + y * 0.09) + lump * 0.6 * sin(a * 2.0 - sd * 2.0 + y * 0.16))
		if kind == "heap": rr *= 1.0 - 0.55 * u * u
		# (a collar of wax round its foot)
		rr += r * 0.35 * exp(-y * 0.28)
		for d: Array in drips:
			var da := absf(wrapf(a - float(d[0]), -PI, PI))
			if y > h - float(d[1]):
				var tip := clampf((y - (h - float(d[1]))) / 2.5, 0.0, 1.0)
				# (a run swells as it goes down, and spreads at the foot into the pool)
				var swell := 1.0 + 0.7 * (1.0 - u) + 1.6 * exp(-y * 0.35)
				rr += float(d[2]) * swell * exp(-da * da / (0.05 * (1.0 + 2.0 * exp(-y * 0.3)))) * tip
		return Vector3(cos(a) * rr + bend * u * u, y, sin(a) * rr)
	var add := func(v: Vector3, c: float, well := -1.0) -> void:
		# (g: how much of the flame shines through the wax here — all of it in the well, the wall below the lip
		# the less the further down)
		var gl := well if well >= 0.0 else clampf(1.0 - (h - v.y) / (r * 1.8 + 2.0), 0.0, 1.0) * 0.7
		st.set_color(Color(c, gl, 0))
		st.add_vertex(v)
	for ri in rings:
		for si in seg:
			var a0 := TAU * si / seg
			var a1 := TAU * (si + 1) / seg
			for v: Vector3 in [pt.call(ri, a0), pt.call(ri + 1, a0), pt.call(ri + 1, a1), pt.call(ri, a0), pt.call(ri + 1, a1), pt.call(ri, a1)]:
				add.call(v, 0.75 + 0.25 * clampf(v.y / h, 0.0, 1.0))
	# the top: a ragged lip, down into a hollow round the wick
	var c := Vector3(bend, h - r * hollow, 0)
	for si in seg:
		var a0 := TAU * si / seg
		var a1 := TAU * (si + 1) / seg
		var t0: Vector3 = pt.call(rings, a0)
		var t1: Vector3 = pt.call(rings, a1)
		var e0 := t0 + Vector3(0, r * 0.18 * (0.4 + 0.6 * sin(a0 * 4.0 + sd)), 0)
		var e1 := t1 + Vector3(0, r * 0.18 * (0.4 + 0.6 * sin(a1 * 4.0 + sd)), 0)
		var i0 := c + (t0 - c) * 0.75 + Vector3(0, r * hollow * 0.4, 0)
		var i1 := c + (t1 - c) * 0.75 + Vector3(0, r * hollow * 0.4, 0)
		for v: Vector3 in [t0, e0, e1, t0, e1, t1]: add.call(v, 1.0, 0.75)
		for v: Vector3 in [e0, i0, i1, e0, i1, e1]: add.call(v, 0.9, 1.0)
		for v: Vector3 in [i0, c, i1]: add.call(v, 0.7, 1.0)
	st.index()
	st.generate_normals()
	return st.commit()

## a candle's flame on the card: its wick's top (its depth on the ledge seen a little lower: the camera looks down)
func _flame_pt(c: Dictionary, i: int) -> Vector2:
	var f: Vector2 = (c.flames as Array)[i]
	var sp: Vector2 = c.spot
	return sp + Vector2(f.x, -(f.y * float(c.burn) + 2.5) * cos(PITCH) + float(c.z) * sin(PITCH))

func _skull_flame() -> Vector2:
	return _proj(host.global_transform * _tip)

func _blow(c: Dictionary, i: int, dir: float) -> void:
	if not bool((c.lit as Array)[i]): return
	(c.lit as Array)[i] = false
	(c.lean as Array)[i] = dir * 9.0
	_wisps.append({p = _flame_pt(c, i), t = 0.0, seed = rng.randf() * 10.0, dir = dir})
	Sfx.play("candle_out")

## each candle its note: the tallest the lowest
func _tune() -> void:
	var by := _cs.duplicate()
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.h) > float(b.h))
	_songs = mini(by.size(), SCALE.size())
	for k in _songs: (by[k] as Dictionary).note = k
	# the stone's own tune: every note once, in an order of its own (seeded by the stone, the same each time)
	var mr := RandomNumberGenerator.new()
	mr.seed = hash(str(stone.get("id", stone.get("seed", randi()))) + "song")
	_melody = range(_songs)
	for k in range(_songs - 1, 0, -1):
		var j := mr.randi_range(0, k)
		var t: int = _melody[k]
		_melody[k] = _melody[j]
		_melody[j] = t
	# (tapping the stone while every candle is out: the skull hums its tune for you)
	view.tapped.connect(_hum_now)

## a tap on the stone with every candle out: the skull hums its tune now
func _hum_now() -> void:
	if _tint_to >= 1.0 or _songs < 2 or _hum_t >= 0.0: return
	for c: Dictionary in _cs:
		if (c.lit as Array).has(true): return
	_hum_t = 0.0
	_hum_db = -16.0
	_hum_next = rng.randf_range(30.0, 45.0)

## a note of the song: the bowl, rung at its pitch (no Sfx: it shakes every pitch a little)
func _ring(note: int, db: float) -> void:
	if Save.d.get("mute", false): return
	var np := _notes[_note_i]
	_note_i = (_note_i + 1) % _notes.size()
	np.pitch_scale = 0.75 * pow(2.0, float(SCALE[note]) / 12.0)
	np.volume_db = db
	np.play()

## a candle has caught: its note; is the song going right?
func _sing(c: Dictionary) -> void:
	var note: int = c.note
	_ring(note, -13.0)
	if _tint_to >= 1.0: return
	if _seq < _melody.size() and note == int(_melody[_seq]): _seq += 1
	else: _seq = 1 if not _melody.is_empty() and note == int(_melody[0]) else 0
	if _seq >= _songs and _songs > 1: _won()

## the song sung through: every flame flares and turns cold and pale, for good; a geode from the deep waits for
## the card to close
func _won() -> void:
	_tint_to = 1.0
	_seq = 0
	for c: Dictionary in _cs:
		for i in (c.lit_t as Array).size(): (c.lit_t as Array)[i] = _t
	for k in _songs:
		get_tree().create_timer(0.07 * k).timeout.connect(func(): _ring(k, -12.0))
	Sfx.play("reveal", 4)
	Sfx.buzz(70)
	Awards.once("candle_song")
	if bool(stone.get("candle_done", false)): return
	stone.candle_done = true
	# (the prize as the fluorescent stone's code gives: the dearest of a few rolls from the bottom of the farthest
	# mine reached, never a legendary)
	var far := Save.reached()
	var deep := Data.depths(far).size() - 1
	var gs := {}
	for n in 16:
		var g := Stones.roll(Save.next_uid(), far, SONG_LUCK, deep)
		if bool(g.get("legend", false)): continue
		g.area = far
		if gs.is_empty() or int(g.get("value", 0)) > int(gs.get("value", 0)): gs = g
	Save.owe(gs)
	Save.persist()
	Diag.note("candles' song sung: a geode owed")
	var tree := get_tree()
	card.tree_exiting.connect(func():
		tree.create_timer(0.35).timeout.connect(func(): GeodeOpen.run([gs], {title = "The candles' song", short = true})))

## the test: every candle out, then lit again one by one in the song's order
func _test_taps() -> void:
	if test_taps <= 0.0 or _t < test_taps: return
	if _taps_i < 0:
		for c: Dictionary in _cs:
			for i in (c.flames as Array).size(): _blow(c, i, 1.0)
		_taps_i = 0
		return
	# (a tap every 0.4 s: down on one frame, up 0.1 s later)
	var pts: Array[Vector2] = [_skull_flame()]
	for c: Dictionary in _cs:
		for i in (c.flames as Array).size(): pts.append(_flame_pt(c, i))
	var step := _taps_i
	if step >= pts.size() * 2:
		test_taps = 0.0
		print("TAPS done: lit %d of %d, flame on the finger %s, stone turned %.3f" % [_lit_count(), pts.size() - 1, _carry, view.live.rotation.y if view.live else 0.0])
		return
	var due := float(step / 2) * 0.4 + (0.1 if step % 2 == 1 else 0.0)
	if _t - test_taps - 1.0 < due: return
	var e := InputEventScreenTouch.new()
	e.pressed = step % 2 == 0
	e.position = card.get_global_transform() * pts[step / 2] + Vector2(6.0, 5.0)
	Input.parse_input_event(e)
	if step == 0: print("TAPS start: stone turned %.3f" % (view.live.rotation.y if view.live else 0.0))
	_taps_i += 1

func _lit_count() -> int:
	var n := 0
	for c: Dictionary in _cs:
		for l: bool in c.lit: if l: n += 1
	return n

func _test_song() -> void:
	if test_song <= 0.0 or _t < test_song or _songs == 0: return
	test_song = 0.0
	for c: Dictionary in _cs:
		for i in (c.flames as Array).size(): _blow(c, i, 1.0)
	var by := _cs.filter(func(c: Dictionary) -> bool: return c.has("note"))
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _melody.find(int(a.note)) < _melody.find(int(b.note)))
	for k in by.size():
		var c: Dictionary = by[k]
		get_tree().create_timer(1.0 + 0.45 * k).timeout.connect(func(): _light(c, 0))

func _light(c: Dictionary, i: int) -> void:
	if bool((c.lit as Array)[i]): return
	# (the candle catching — not its twin's second wick: that one is already singing)
	var first := not (c.lit as Array).has(true)
	if first and c.has("note"): _sing(c)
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
			_press_at = cp
			_press_t = _t
			_lit_now = false
			if _held:
				# the flame already on the finger: this press carries it on (a tap on a wick lights it)
				_carry = true
				_carry_at = cp
				_light_near(cp, WICK_R * 1.8)
				# (a tap on any candle, lit or not, or on the skull's: the flame stays on the finger)
				if cp.distance_to(_skull_flame()) < PICK_R: _lit_now = true
				for c: Dictionary in _cs:
					for i in (c.flames as Array).size():
						if cp.distance_to(_flame_pt(c, i)) < PICK_R: _lit_now = true
				get_viewport().set_input_as_handled()
				return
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
				var tap := _t - _press_t < 0.4 and cp.distance_to(_press_at) < 16.0
				# a tap on a flame leaves it on the finger; a tap that lit a wick keeps it there for the next; a drag,
				# or a tap on nothing, lets it go
				if tap and (not _held or _lit_now):
					_held = true
					_held_t = _t
				else:
					_drop_flame()
				get_viewport().set_input_as_handled()
		return
	if _carry:
		_carry_at = cp
		_light_near(cp, WICK_R)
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

## the flame on the finger lights the unlit wicks it comes near
func _light_near(cp: Vector2, r: float) -> void:
	for c: Dictionary in _cs:
		for i in (c.flames as Array).size():
			if not bool((c.lit as Array)[i]) and cp.distance_to(_flame_pt(c, i)) < r:
				_light(c, i)
				_lit_now = true
				_held_t = _t

func _drop_flame() -> void:
	_carry = false
	_held = false
	_wisps.append({p = _carry_at, t = 0.0, seed = rng.randf() * 10.0, dir = 0.0})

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
	var us := Time.get_ticks_usec()
	_process_body(dt)
	if _bench_on and is_instance_valid(view): _bench(dt, (Time.get_ticks_usec() - us) / 1000.0)

func _process_body(dt: float) -> void:
	if is_instance_valid(card): _csz = card.size
	_test_finger()
	_test_song()
	_test_taps()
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
	var was := -1e9
	if _gust >= 0.0:
		var u0 := _gust / GUST_T
		was = lerpf(-30.0, card.size.x + 30.0, u0) if _gust_dir > 0.0 else lerpf(card.size.x + 30.0, -30.0, u0)
		_gust += dt
		var u := _gust / GUST_T
		front = lerpf(-30.0, card.size.x + 30.0, u) if _gust_dir > 0.0 else lerpf(card.size.x + 30.0, -30.0, u)
		if u > 1.2: _gust = -1.0
	var flames: Array[Vector4] = []
	var flames2: Array[Vector2] = []
	var lights := []
	var lit_n := 0
	var wf: Array[Vector4] = []   # (the flames in the wax's world: it glows from within near them)
	for cr: Array in _crusts: (cr[0] as Node3D).position = _w(Vector2(card.size.x * 0.5, float(cr[1])))
	for c: Dictionary in _cs:
		var node: Node3D = c.node
		node.position = _w(c.spot) + Vector3(0, 0, float(c.z))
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
				# (crossed since the last frame: a slow frame must not let the front jump over a candle)
				var crossed := (fp.x - was) * _gust_dir >= 0.0 and d <= 0.0
				if lit and crossed and not c.has("spared_%d" % i):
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
			var h: float = 10.0 + float(c.r) * 0.4
			if lit or k > 0.02:
				flames.append(Vector4(fp.x, fp.y, h, k * flick))
				flames2.append(Vector2(lean, float(c.seed) + i * 7.0))
				lights.append(Vector4(fp.x, fp.y - h * 0.5, REACH, k * flick * (1.0 - g * 0.4)))
			var l: OmniLight3D = (c.lights as Array)[i]
			l.light_energy = 0.9 * k * flick
			var f0: Vector2 = (c.flames as Array)[i]
			l.position.y = f0.y * float(c.burn) + 6.0
			((c.wicks as Array)[i] as Node3D).position.y = f0.y * float(c.burn) + 0.8
			if lit:
				any = true
				lit_n += 1
		for i in (c.flames as Array).size():
			if float((c.k as Array)[i]) > 0.02:
				var f: Vector2 = (c.flames as Array)[i]
				wf.append(Vector4(node.position.x + f.x, node.position.y + f.y * float(c.burn) + 3.0, node.position.z, float((c.k as Array)[i])))
		# (burning, it goes down: slowly — a few minutes take a third off it — and no lower than a stub)
		if any:
			var low := maxf(0.3, 6.0 / float(c.h))
			# (a tealight is a stub already: it stays)
			if float(c.burn) > low: c.burn = maxf(low, float(c.burn) - dt * BURN_PT * test_burn / float(c.h))
			(c.body as Node3D).scale.y = float(c.burn)
	if _wax_mat:
		if wf.size() > 16: wf.resize(16)
		var nwf := wf.size()
		while wf.size() < 16: wf.append(Vector4.ZERO)
		_wax_mat.set_shader_parameter("flames", wf)
		_wax_mat.set_shader_parameter("nf", nwf)
	# the flame on a finger
	# (a flame left on the finger goes out if it is not used)
	if _held and not _down and _t - _held_t > 8.0: _drop_flame()
	if _carry:
		_carry_k = move_toward(_carry_k, 1.0, dt * 6.0)
		flames.append(Vector4(_carry_at.x, _carry_at.y, 9.0, _carry_k))
		flames2.append(Vector2(0.0, 3.3))
		lights.append(Vector4(_carry_at.x, _carry_at.y - 4.0, REACH * 0.8, _carry_k))
	# the skull's candle hums the song now and then — the stone's own tune, note by note — its flame swelling with each
	if shown and _tint_to < 1.0 and _songs > 1 and not _carry:
		_hum_next -= dt
		if _hum_next <= 0.0 and _hum_t < 0.0:
			_hum_t = 0.0
			_hum_db = -22.0
			_hum_next = rng.randf_range(30.0, 45.0)
	_hum_k = maxf(0.0, _hum_k - dt * 3.0)
	if _hum_t >= 0.0:
		var was_n := int(floor(_hum_t / 0.34))
		_hum_t += dt
		var n := int(floor(_hum_t / 0.34))
		if n != was_n or (was_n == 0 and _hum_t - dt <= 0.0):
			if n < _songs:
				_ring(int(_melody[n]), _hum_db)
				_hum_k = 1.0
			else: _hum_t = -1.0
	# (11.12) the witch's fire: they burn her colour; her gaze lights the wicks it passes
	if witch:
		_witch(dt)
	# its light, cold after the song
	_tint = move_toward(_tint, _tint_to, dt * 0.6)
	# (its light dimmer than its flame: bright, it washed the card out)
	var warm := Color(1.0, 0.62, 0.28).lerp(COLD.darkened(0.4), _tint)
	for r: ColorRect in [_night, _glow, _shadow]: (r.material as ShaderMaterial).set_shader_parameter("ff_col", warm)
	# (the witch's light dimmer: 9.12, pink light added over the white bone and the brass washed them out)
	(_glow.material as ShaderMaterial).set_shader_parameter("gain", lerpf(0.3, 0.18, _tint))
	(_flames.material as ShaderMaterial).set_shader_parameter("cold", _tint)
	(_flames.material as ShaderMaterial).set_shader_parameter("gem", COLD)
	if _wax_mat: _wax_mat.set_shader_parameter("gem", COLD)
	if _wax_mat: _wax_mat.set_shader_parameter("cold", _tint)
	for c: Dictionary in _cs:
		for l: OmniLight3D in c.lights: l.light_color = Color(1.0, 0.68, 0.35).lerp(COLD.darkened(0.3), _tint)
	if _skull_mats.size() == 3:
		var fm0 = _skull_mats[0]
		var hm0 = _skull_mats[1]
		var sl = _skull_mats[2]
		if fm0 is ShaderMaterial: (fm0 as ShaderMaterial).set_shader_parameter("col", Vector3(1.0, 0.55, 0.15).lerp(Vector3(COLD.r, COLD.g, COLD.b) * 0.6, _tint) * (1.0 + 0.6 * _hum_k))
		if hm0 is ShaderMaterial: (hm0 as ShaderMaterial).set_shader_parameter("col", Vector3(1.0, 0.55, 0.2).lerp(Vector3(COLD.r, COLD.g, COLD.b), _tint) * (1.0 + 1.2 * _hum_k))
		# (its light on the bone only tinged: in full colour, the skull went that colour)
		if sl is OmniLight3D: (sl as OmniLight3D).light_color = Color(1.0, 0.7, 0.35).lerp(Color(1, 1, 1).lerp(COLD, 0.4), _tint)
	# the skull's own candle: its light on the card round the stone
	var sf := _skull_flame()
	lights.append(Vector4(sf.x, sf.y, REACH * 1.3 * (1.0 + 0.4 * _hum_k), (0.9 + 0.1 * sin(_t * 11.0)) * (1.0 + 0.8 * _hum_k)))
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
	(_night.material as ShaderMaterial).set_shader_parameter("card_r", Reveal.CARD_R)
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	_shadow.position = ig.position
	_shadow.size = ig.size
	_shadow.visible = shown
	_bbc.visible = shown
	if witch:
		# (her night is the card's: one darkness, not two — the flames are lights in hers, CardYaga reads them)
		_night.visible = false
		_glow.visible = false
		_shadow.visible = false
		_bbc.visible = false
		var ws: Array[Vector4] = []
		for l: Vector4 in lights:
			if l.w > 0.05: ws.append(Vector4(l.x, l.y, 30.0, minf(1.2, l.w * 0.9)))
		card.set_meta("witch_spots", ws)
	var sm := _shadow.material as ShaderMaterial
	sm.set_shader_parameter("org", ig.position)
	sm.set_shader_parameter("area", ig.size)
	sm.set_shader_parameter("lights", la)
	sm.set_shader_parameter("nl", nl)
	sm.set_shader_parameter("top", SHADOW_TOP)
	# smoke off the wicks just blown out
	for w: Dictionary in _wisps: w.t = float(w.t) + dt
	_wisps = _wisps.filter(func(w: Dictionary) -> bool: return float(w.t) < 2.6)
	_smoke.queue_redraw()
	if is_instance_valid(_crackle):
		var want_db := (-34.0 + 2.0 * minf(float(lit_n), 6.0)) if shown and lit_n > 0 else -80.0
		_crackle.volume_db = move_toward(_crackle.volume_db, want_db, dt * 30.0)

## smoke off a wick just blown out: soft puffs rising one after another, curling, swelling and thinning out
## (9.12: one grey line was poor)
func _draw_smoke() -> void:
	# (9.12: a thin strand off the wick — every bit of it at one height sways the same way, so it reads as one
	# winding thread, not puffs; it widens and thins out as it climbs; the wick stops smoking after a second)
	var tex := FxLayer.puff()
	for w: Dictionary in _wisps:
		var t: float = w.t
		var p0: Vector2 = w.p
		var sd: float = w.seed
		var dir: float = w.dir
		for j in 60:
			var born := float(j) * 0.03
			if born > 1.4: break
			var age := t - born
			if age <= 0.0 or age > 2.4: continue
			var rise := age * 20.0
			var sway := sin(rise * 0.13 - t * 1.8 + sd) * (1.0 + rise * 0.16) + sin(rise * 0.27 - t * 2.9 + sd * 2.0) * rise * 0.04 + dir * rise * 0.3
			var size := 2.2 + rise * 0.15
			var a := (1.0 - smoothstep(0.0, 46.0, rise)) * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(1.0, 1.4, born)) * 0.24
			var p := p0 + Vector2(sway, -rise)
			_smoke.draw_texture_rect(tex, Rect2(p - Vector2(size, size), Vector2(size, size) * 2.0), false, Color(0.75, 0.73, 0.7, a))

# ------------------------------------------------------------------ a test key: what each layer costs

## (-- candle_bench[=all,no_shadow,…]) from 3 s, in phases of 2 s, each phase with some of its layers off: the mean GPU
## ms of the whole frame, of the stone's studio and of the candles' 3D layer, and its own script ms — printed
## «CANDLEBENCH». The difference between «all» and «no_x» is what x costs. Run in an iPhone-sized window: `winsize=1170x2532`
var _bench_on: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("candle_bench"))
var _bph := -1
var _bn := 0
var _bsum := {}
const BENCH_PHASES := ["all", "no_shadow", "no_night", "no_flames", "no_omni", "msaa2", "no_3d", "none", "all"]
func _bench_list() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("candle_bench="): return Array(a.get_slice("=", 1).split(","))
	return BENCH_PHASES
func _bench(dt: float, own: float) -> void:
	var vps := {frame = get_tree().root, stone = view.studio.vp, candles = _vp}
	for k in vps: RenderingServer.viewport_set_measure_render_time((vps[k] as Viewport).get_viewport_rid(), true)
	var list := _bench_list()
	if _t < 3.0: return
	var ph := int((_t - 3.0) / 2.0)
	if ph != _bph:
		if _bph >= 0 and _bph < list.size() and _bn > 0:
			var line := "CANDLEBENCH %-10s n %d" % [list[_bph], _bn]
			for k in _bsum: line += "  %s %.2f" % [k, float(_bsum[k]) / _bn]
			print(line)
		if _bph < 0:
			var nl := 0
			for c: Dictionary in _cs: nl += (c.lights as Array).size()
			print("CANDLEBENCH window ", get_tree().root.size, " card ", card.size, " layer ", _vp.size, " candles ", _cs.size(), " omni ", nl)
		_bph = ph
		_bn = 0
		_bsum = {}
	if ph >= list.size(): return
	var m: String = list[ph]
	var none := m == "none"
	if none or m == "no_shadow":
		_shadow.visible = false
		_bbc.visible = false
	else: _bbc.visible = true
	if none or m == "no_night":
		_night.visible = false
		_glow.visible = false
	if none or m == "no_flames":
		_flames.visible = false
		_smoke.visible = false
	# (the shadows' layer drawn, but with no lights: what reading the screen costs by itself)
	if m == "shadow_copy": (_shadow.material as ShaderMaterial).set_shader_parameter("nl", 0)
	for c: Dictionary in _cs:
		for l: OmniLight3D in c.lights: l.visible = not (none or m == "no_omni")
	_vp.msaa_3d = Viewport.MSAA_2X if m == "msaa2" else Viewport.MSAA_4X
	if none or m == "no_3d":
		_rect.visible = false
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# (the first quarter second of a phase is let pass: the layers just switched)
	if fmod(_t - 3.0, 2.0) < 0.25: return
	_bn += 1
	for k in vps: _bsum[k] = float(_bsum.get(k, 0.0)) + RenderingServer.viewport_get_measured_render_time_gpu((vps[k] as Viewport).get_viewport_rid())
	_bsum["cpu_ms"] = float(_bsum.get("cpu_ms", 0.0)) + dt * 1000.0
	_bsum["own_ms"] = float(_bsum.get("own_ms", 0.0)) + own


# ------------------------------------------------------------------ the witch's fire (11.12)
## A pair of legends (SpecLegend.PAIRS "witch": Yaga's skull with a candle on its crown): the candles burn her fire —
## the colour of the flames in her sockets, drifting with them — and where her gaze falls on a blown-out wick, it lights
var witch := false

func _witch(_dt: float) -> void:
	var yc: Color = card.get_meta("yaga_col", COLD)
	COLD = yc
	_tint_to = 1.0
	_tint = 1.0
	var g: Vector3 = card.get_meta("yaga_gaze", Vector3.ZERO)
	if g.z < 0.3: return
	# (her beam runs from her eyes down to the panel, over the candles on the ribbon: any wick it crosses catches)
	var at := Vector2(g.x, g.y)
	var from: Vector2 = card.get_meta("yaga_eyes", at)
	for c: Dictionary in _cs:
		for i in (c.lit as Array).size():
			if bool((c.lit as Array)[i]): continue
			var fp := _flame_pt(c, i)
			if Geometry2D.get_closest_point_to_segment(fp, from, at).distance_to(fp) < 22.0 or at.distance_to(fp) < 40.0:
				_light(c, i)
