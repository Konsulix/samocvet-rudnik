class_name CardBloom
extends Control
## Crystal bloom (30.11) — the living druse grown to a legend. A tap on the stone and its crystals grow out of its rock
## (SpecView._sprout); with this legend the growth does not keep to the stone's window: a moment later crystals of the
## same kind — the stone's own shapes, its own glass — grow in out of the brass frame round the stone, then up from
## the ribbon over the panel, a wave running out from the stone. As it passes, the genes' badges, the figures and the
## buttons are pushed up a little. They stand while the stone's stand, and go back into the brass with them.
##  A tap while they stand: more of them and bigger — out of the card's own rim, at the buttons' corners; a third
## tap and the card is overgrown, and at the end they do not go back but break off and fall.
## The crystals are 3D, in a layer of their own over the card (as CardLevitate's shards): the meshes the builder made
## for the stone's living druse, each with its own copy of the glass (its heat as it grows: spec.gdshaderinc grow_*).

const MARGIN := 70.0          # how far past the card the layer reaches
const WAVE := 250.0           # the growth's wave out from the stone, points a second
const BEAT := 0.2             # one layer of growth
const STEPS := 4
const GROW_K := [1.0, 1.0, 1.1, 1.2]   # how big they stand, by the level of the bloom (1..3)
## (30.11, the iPhone: "very heavy, freezes badly". Each of the three layers was the whole card and its margins at
## the screen's density - some 4 million pixels each there, smoothed x4, with a glow, and the glass read "what is
## behind it" 27 times a pixel where nothing is behind it.) Now each layer is only its own part of the card, at the
## density the stone's own picture has, smoothed x2, no glow, and the glass reads nothing behind (see_k 0)
const DENS := 2.0             # the layers' pixels to a point (the stone's own picture: 800 px to ~376 points)
const TOP_H := 170.0          # how high over the panel's lower rim the layer of the torn buttons' crystals reaches
const TOP_SIDE := 24.0        # and how far past the card's sides

static var test_tap := 0.0    # a test key (-- bloom_tap=S): a tap on the stone S s after the card opens...
static var test_push := false # (-- bloom_push) the first growth always under a button
static var test_taps := 1     # ...(-- bloom_taps=N) and N-1 more while it grows, 1.3 s apart

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var _holder: Control
## three layers of one 3D world (render layers, a camera each): IN inside the stone's window itself, over its
## picture and under its name and the info panel - what grows there comes out from under the brass and from behind
## the panel's rounded top (30.11: cut by a straight line over the panel it looked sawn off); BACK behind the card -
## out past its rim; TOP over the card - what grows up out of the panel's lower rim under a button, tearing it up
## out of its place (30.11; the button itself is shown by a copy laid over that layer: _ghosts)
const IN := 1
const BACK := 2
const TOP := 4
var _layers := {}             # bit -> {vp, cam, clip, tex}
var _world: Node3D
var _seal: Panel
var _src: Array = []          # the stone's druse crystals: [mesh, material, its height], the big ones first
var _cs: Array = []           # the card's crystals (dictionaries)
var _t := 0.0                 # since the bloom began
var _on := false
var _wake := 1.0
var _hold := 9.0
var _hot := Vector3.ONE
var _level := 0
var _mul := 1.0               # their size now (eases to GROW_K[_level])
var _break := false           # the third level's end: they break off and fall
var _drift := {}
## a button torn up by what grows under it (30.11: "as if the crystals tore them out of the ground" - a lift of a
## few points read as nothing): lifted high and thrown askew, one side higher. It is carried by the crystals' own
## tips (30.11: lifted by how far they had grown, it rose before any of them reached it): each side of it rests on
## the highest tip under that side, on a stiff spring - it does not stir until a crystal reaches it, jolts with
## every layer they grow by, and drops back when they go. What moves is a copy of the button laid over the
## crystals' layer (a press on it presses the real one, which stays in its place unseen)
const EMBED := 5.0            # how far a tip goes in behind the button before it lifts it, points
const LIFT_MAX := 78.0
var _pushed: Array = []       # the buttons with crystals under them (instance ids), this bloom
var _pushing := 0             # the formation being made now is under this button (its id; 0: none)
var _ghosts := {}             # id -> {bt, ghost, dx, l, vl, r, vr, filter, alpha}: its left and right sides' lift
var _in: Array = []           # the places round the stone not grown over yet (this bloom)
var _outp: Array = []         # and those outside the card
var _lvl_at := -9.0
var _test_t := 0.0
var _test_n := 0
var rng := RandomNumberGenerator.new()

## p: the built find; only a blooming one (SpecimenBuilder marks it)
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	if not p.has_meta("bloom"): return
	var cb := CardBloom.new()
	cb.card = card_
	cb.view = view_
	cb.info = info_
	cb.find = p
	card_.add_child(cb)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	_holder = card.get_parent() as Control
	var ns: Array = find.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool:
		return n.has_meta("sprout") and (n as MeshInstance3D).material_override is ShaderMaterial and (n as MeshInstance3D).mesh != null)
	ns.sort_custom(func(x: Node, y: Node) -> bool: return float(x.get_meta("sprout_k")) < float(y.get_meta("sprout_k")))
	for n: MeshInstance3D in ns:
		var h := n.mesh.get_aabb().end.y
		if h > 0.0001: _src.append([n.mesh, n.material_override, h])
	if _src.is_empty():
		queue_free()
		return
	for bit: int in [IN, BACK, TOP]:
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_2X
		vp.size = Vector2i(64, 64)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)
		if bit == IN:
			vp.own_world_3d = true
			_world = Node3D.new()
			vp.add_child(_world)
		else:
			vp.world_3d = (_layers[IN].vp as SubViewport).find_world_3d()
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.position = Vector3(0, 0, 400)
		cam.near = 1.0
		cam.far = 1000.0
		cam.cull_mask = bit
		vp.add_child(cam)
		cam.current = true
		var clip := Control.new()
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.clip_contents = bit == TOP
		clip.visible = false
		var tex := TextureRect.new()
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.texture = vp.get_texture()
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		clip.add_child(tex)
		if bit == IN:
			view.add_child(clip)
			view.move_child(clip, view._img.get_index() + 1)
			# (30.11: between the panel's slate and its brass rim there are a couple of pixels of the stone's picture -
			# a crystal showed through them) a dark backing a little larger than the panel's top, under it, over the
			# crystals, while they stand
			_seal = Panel.new()
			_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#1c1812")
			sb.corner_radius_top_left = int(Reveal.INFO_R) + 3
			sb.corner_radius_top_right = int(Reveal.INFO_R) + 3
			sb.anti_aliasing = true
			_seal.add_theme_stylebox_override("panel", sb)
			_seal.visible = false
			view.add_child(_seal)
			view.move_child(_seal, clip.get_index() + 1)
		else:
			_holder.add_child(clip)
			if bit == BACK: _holder.move_child(clip, card.get_index())
		_layers[bit] = {vp = vp, cam = cam, clip = clip, tex = tex}
	# lit as the stone's studio lights the stone (CardLevitate): its sky for the glass to reflect, a warm key, a cold
	# and a warm rim, a fill from below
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
	env.environment = e
	_world.add_child(env)
	# (30.11: a dark metal's crystals - stibnite - came out pale silver on the card: with nothing dark round them they
	# mirror the bright sky and the lamps whole, while the stone's own stand before the studio's dark backdrop) a metal
	# is lit low here, and mirrors less
	var mk := 0.0
	for sr: Array in _src:
		var mv: Variant = (sr[1] as ShaderMaterial).get_shader_parameter("metal")
		if mv != null: mk = maxf(mk, float(mv))
	if mk > 0.3:
		e.ambient_light_energy = 0.14
		e.tonemap_exposure = 0.8
		for n in _world.get_children():
			if n is DirectionalLight3D: (n as DirectionalLight3D).light_energy *= 0.45
	# (what the video chip has to prepare to draw them - in each layer, for each of the stone's shapes - it prepares
	# now, as the card opens, not at the tap: each layer drawn once, small, with them all)
	var warm: Array = []
	for bit: int in [IN, BACK, TOP]:
		for i in _src.size():
			var mi := MeshInstance3D.new()
			mi.mesh = (_src[i] as Array)[0]
			mi.material_override = _glass((_src[i] as Array)[1] as ShaderMaterial)
			mi.layers = bit
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.scale = Vector3.ONE * (20.0 / float((_src[i] as Array)[2]))
			_world.add_child(mi)
			warm.append(mi)
		(_layers[bit].cam as Camera3D).size = 64.0
		(_layers[bit].vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		for n: Node in warm:
			if is_instance_valid(n): n.queue_free())
	view.sprouted.connect(_begin)
	view.tapped.connect(_tap)
	tree_exiting.connect(func() -> void:
		_drop_ghosts()
		if is_instance_valid(_seal): _seal.queue_free()
		for L: Dictionary in _layers.values():
			if is_instance_valid(L.clip): (L.clip as Node).queue_free())

# ---------------------------------------------------------------- where they grow

## a formation at a place of the card (points, from its corner), growing along `dir`, `size` points long at its
## longest; its foot sunk back out of sight (under the brass, behind the panel, behind the card). One glass for it all.
## (30.11: an even ring of like fans all round read as untidy spikes - now a few formations, each of its own kind
## and size, close-grown, with bare frame between them)
##  druse  a tall crystal in a close crowd of shorter ones leaning out from the same foot
##  spire  one long slim crystal, a few tiny ones at its foot
##  block  two or three short thick ones side by side
##  brush  a low crowd of tiny crystals along the edge
func _formation(kind: String, at: Vector2, dir: Vector2, size: float, layer: int, delay := -1.0) -> void:
	dir = dir.normalized()
	var stone := _rel(view.get_global_rect().get_center())
	# (never as far as the stone: room is left round it)
	if layer == IN: size = minf(size, maxf(18.0, (at.distance_to(stone) - 108.0) / (1.45 if kind == "spire" else 1.2)))
	var when := delay if delay >= 0.0 else _wake + 0.15 + at.distance_to(stone) / WAVE + rng.randf() * 0.12
	var side := dir.orthogonal()
	var foot := at - dir * 7.0
	var m := _glass((_src[rng.randi() % _src.size()] as Array)[1] as ShaderMaterial)
	var late := func() -> float: return when + 0.1 + rng.randf() * 0.35
	match kind:
		"druse":
			_crystal(foot, dir.rotated(rng.randf_range(-0.1, 0.1)), size + 7.0, rng.randf_range(0.3, 0.36), when, true, layer, m)
			var n := 7 + rng.randi() % 5
			for k in n:
				# the further out to a side, the shorter and the more it leans
				var u := (float(k) + rng.randf_range(0.15, 0.85)) / n * 2.0 - 1.0
				var ln := size * lerpf(0.86, 0.36, absf(u)) * rng.randf_range(0.8, 1.1)
				_crystal(foot + side * u * size * 0.34, dir.rotated(u * rng.randf_range(0.4, 0.75)), ln + 7.0,
					rng.randf_range(0.3, 0.42), late.call(), false, layer, m)
		"spire":
			_crystal(foot, dir.rotated(rng.randf_range(-0.08, 0.08)), size * 1.2 + 7.0, rng.randf_range(0.24, 0.32), when, true, layer, m)
			for k in 3 + rng.randi() % 3:
				var u := rng.randf_range(-1.0, 1.0)
				_crystal(foot + side * u * size * 0.16, dir.rotated(u * 0.9), size * rng.randf_range(0.2, 0.42) + 7.0,
					rng.randf_range(0.4, 0.6), late.call(), false, layer, m)
		"block":
			var n := 2 + rng.randi() % 2
			for k in n:
				var u := (float(k) + 0.5) / n * 2.0 - 1.0
				_crystal(foot + side * u * size * 0.3, dir.rotated(u * rng.randf_range(0.2, 0.4)), size * rng.randf_range(0.7, 1.0) + 7.0,
					rng.randf_range(0.5, 0.66), when + rng.randf() * 0.2, k == 0, layer, m)
			for k in 3 + rng.randi() % 3:
				var u := rng.randf_range(-1.0, 1.0)
				_crystal(foot + side * u * size * 0.5, dir.rotated(u * 0.7), size * rng.randf_range(0.22, 0.4) + 7.0,
					rng.randf_range(0.45, 0.65), late.call(), false, layer, m)
		"brush":
			var n := 9 + rng.randi() % 6
			for k in n:
				var u := (float(k) + rng.randf_range(0.1, 0.9)) / n * 2.0 - 1.0
				_crystal(foot + side * u * size * 1.1, dir.rotated(u * 0.25 + rng.randf_range(-0.3, 0.3)),
					size * rng.randf_range(0.35, 0.7) * (1.0 - 0.5 * u * u) + 7.0, rng.randf_range(0.42, 0.62),
					when + absf(u) * 0.3 + rng.randf() * 0.15, false, layer, m)

## a formation's glass: a copy of the stone's own; nothing is behind it in its layer - it reads nothing there
func _glass(from: ShaderMaterial) -> ShaderMaterial:
	var m := SpecUtil.mat_copy(from)
	m.set_shader_parameter("grow_on", 1.0)
	m.set_shader_parameter("grow_h", 10000.0)
	m.set_shader_parameter("grow_w", 0.0001)
	m.set_shader_parameter("grow_sweep", -1000.0)
	m.set_shader_parameter("grow_col", _hot)
	m.set_shader_parameter("grow_heat", 0.0)
	m.set_shader_parameter("see_k", 0.0)
	return m

## one crystal: `thick` its width to its length (the stone's own are stubby: each is drawn out to its own slimness)
func _crystal(at: Vector2, dir: Vector2, len_pt: float, thick: float, when: float, big: bool, layer: int, m: ShaderMaterial) -> void:
	# (30.11: a foot showed here and there - a wide crystal leaning along the edge had a corner of its base inside
	# it) sunk back by its own width, and as much longer; none where the window's rounded top corners would bare it
	var sink := len_pt * thick * 0.75 + 3.0
	at -= dir.normalized() * sink
	len_pt += sink
	if layer == IN:
		var vr := Rect2(_rel(view.get_global_rect().position), view.size)
		if at.y < vr.position.y + 30.0 and (at.x < vr.position.x + 30.0 or at.x > vr.end.x - 30.0): return
	var nb := mini(3, _src.size())
	var s: Array = _src[rng.randi() % nb] if big or _src.size() <= nb else _src[nb + rng.randi() % (_src.size() - nb)]
	var mi := MeshInstance3D.new()
	mi.mesh = s[0]
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_world.add_child(mi)
	# its long axis along the direction (the card's y is down, the layer's world's up), leaning out of the card a
	# little towards the eye; turned about itself by chance
	var up := Vector3(dir.x, -dir.y, rng.randf_range(0.1, 0.35)).normalized()
	var x := up.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var b := Basis(x, up, x.cross(up)).rotated(up, rng.randf() * TAU)
	var sc := len_pt / float(s[2])
	var wide := (s[0] as Mesh).get_aabb().size.x * sc
	var slim := clampf(len_pt * thick / maxf(wide, 0.01), 0.2, 1.3)
	_cs.append({node = mi, mat = m, b = b, s = sc, slim = slim, at = when, p = at, heat = 0.0, layer = layer, push = _pushing, d2 = dir.normalized(), len = len_pt,
		vel = Vector2.ZERO, spin = 0.0, ang = 0.0, gone = false, out = rng.randf() * 0.25})

## the places round the stone's window a formation can grow from, shuffled once a bloom: [where, which way]. The
## corners (a formation there grows across the corner), the sides, the top clear of the name, the panel's top
func _in_places() -> Array:
	var vr := Rect2(_rel(view.get_global_rect().position), view.size)
	var it := _rel(info.get_global_rect().position).y
	var l := vr.position.x
	var r := vr.end.x
	var t := vr.position.y
	var mid_y := lerpf(t + Reveal.TITLE_H, it, 0.5)
	var out := [
		[Vector2(l + 4.0, it + 6.0), Vector2(0.75, -0.66)], [Vector2(r - 4.0, it + 6.0), Vector2(-0.75, -0.66)],
		[Vector2(l, mid_y + rng.randf_range(-50.0, 40.0)), Vector2(1.0, rng.randf_range(-0.35, 0.1))],
		[Vector2(r, mid_y + rng.randf_range(-70.0, 40.0)), Vector2(-1.0, rng.randf_range(-0.35, 0.1))],
		[Vector2(lerpf(l, r, rng.randf_range(0.3, 0.45)), it + 8.0), Vector2(rng.randf_range(-0.3, 0.3), -1.0)],
		[Vector2(lerpf(l, r, rng.randf_range(0.6, 0.78)), it + 8.0), Vector2(rng.randf_range(-0.3, 0.3), -1.0)],
		[Vector2(lerpf(l, r, rng.randf_range(0.5, 0.72)), t), Vector2(rng.randf_range(-0.3, 0.3), 1.0)],
		[Vector2(l, t + Reveal.TITLE_H + rng.randf_range(16.0, 40.0)), Vector2(1.0, 0.25)],
		[Vector2(r, it - rng.randf_range(60.0, 90.0)), Vector2(-1.0, -0.3)]]
	out.shuffle()
	return out

## outside the card, from behind its rim
func _out_places() -> Array:
	var cs := card.size
	var it := _rel(info.get_global_rect().position).y
	var out := [
		[Vector2(4.0, lerpf(it + 20.0, cs.y - 40.0, rng.randf())), Vector2(-1.0, rng.randf_range(-0.5, 0.1))],
		[Vector2(cs.x - 4.0, lerpf(it + 20.0, cs.y - 40.0, rng.randf())), Vector2(1.0, rng.randf_range(-0.5, 0.1))],
		[Vector2(lerpf(50.0, cs.x - 50.0, rng.randf()), cs.y - 4.0), Vector2(rng.randf_range(-0.4, 0.4), 1.0)],
		[Vector2(lerpf(cs.x * 0.45, cs.x - 60.0, rng.randf()), 4.0), Vector2(rng.randf_range(-0.4, 0.4), -1.0)],
		[Vector2(8.0, cs.y - 8.0), Vector2(-0.7, 0.7)], [Vector2(cs.x - 8.0, cs.y - 8.0), Vector2(0.7, 0.7)],
		[Vector2(4.0, lerpf(120.0, it - 60.0, rng.randf())), Vector2(-1.0, rng.randf_range(-0.3, 0.3))],
		[Vector2(cs.x - 4.0, lerpf(60.0, it - 60.0, rng.randf())), Vector2(1.0, rng.randf_range(-0.3, 0.3))]]
	out.shuffle()
	return out

## the bloom's formations of a level: a few, each its own kind and size, bare frame between them
func _sites(level: int, now := false) -> void:
	var d := (_t + 0.05) if now else -1.0
	var stagger := func() -> float:
		return (d + rng.randf() * 0.6) if now else -1.0
	var grow := func(pl: Array, kinds: Array, sizes: Array, layer: int) -> void:
		for i in mini(kinds.size(), pl.size()):
			var e: Array = pl[i]
			_formation(String(kinds[i]), e[0] as Vector2, e[1] as Vector2, rng.randf_range(float((sizes[i] as Array)[0]), float((sizes[i] as Array)[1])), layer, stagger.call())
	const BIG := [84.0, 112.0]
	const MID := [54.0, 72.0]
	const SMALL := [32.0, 44.0]
	match level:
		1:
			# round the stone: one big druse and four more of every kind - where, by chance
			_in = _in_places()
			_outp = _out_places()
			var kinds := ["spire", "block", "brush", "druse"]
			kinds.shuffle()
			grow.call(_in.slice(0, 5), ["druse"] + kinds, [BIG, MID, MID, MID, SMALL], IN)
			_in = _in.slice(5)
			# and, every other time, up out of the panel's lower rim under one of the buttons
			if rng.randf() < 0.5 or test_push: _under_button(1, -1.0)
		2:
			# two more round the stone, two out past the card's rim, one at a button's corner
			var kinds := ["druse", "spire", "block", "brush"]
			kinds.shuffle()
			grow.call(_in.slice(0, 2), kinds, [MID, SMALL], IN)
			_in = _in.slice(2)
			grow.call(_outp.slice(0, 2), ["druse", "spire"], [MID, SMALL], BACK)
			_outp = _outp.slice(2)
			_under_button(1, stagger.call())
		3:
			# overgrown: every place left round the stone, all round the card's rim, the buttons' other corners
			var kinds := ["druse", "block", "spire", "brush", "druse", "brush"]
			kinds.shuffle()
			grow.call(_in, kinds, [BIG, MID, MID, SMALL, MID, SMALL], IN)
			_in = []
			grow.call(_outp, ["druse", "spire", "block", "druse", "brush", "spire"], [MID, MID, SMALL, SMALL, SMALL, SMALL], BACK)
			_outp = []
			_under_button(99, stagger.call())

## crystals grow up out of the panel's lower rim under `n` more of the buttons and tear them up: a druse under the
## side that goes higher, a block under the other, a brush between
func _under_button(n: int, delay: float) -> void:
	var bts := _buttons().filter(func(b: Button) -> bool: return not b.get_instance_id() in _pushed)
	bts.shuffle()
	var low := card.size.y - Reveal.CARD_PAD - 1.0
	for bt: Button in bts.slice(0, n):
		var id := bt.get_instance_id()
		_pushed.append(id)
		var r := Rect2(_rel(bt.get_global_rect().position), bt.size)
		var sg := -1.0 if rng.randf() < 0.5 else 1.0          # which side goes higher
		var when := delay if delay >= 0.0 else _wake + 0.9 + rng.randf() * 0.4
		_pushing = id
		_formation("druse", Vector2(r.get_center().x + r.size.x * 0.24 * sg, low), Vector2(0.14 * sg, -1.0), rng.randf_range(70.0, 90.0), TOP, when)
		_formation("block", Vector2(r.get_center().x - r.size.x * 0.27 * sg, low), Vector2(-0.1 * sg, -1.0), rng.randf_range(44.0, 58.0), TOP, when + 0.15)
		_formation("brush", Vector2(r.get_center().x, low), Vector2(0, -1.0), r.size.x * 0.3, TOP, when + 0.1)
		_pushing = 0
		# its copy, over the crystals
		var g := bt.duplicate() as Button
		g.mouse_filter = Control.MOUSE_FILTER_STOP
		g.pressed.connect(func() -> void:
			if is_instance_valid(bt): bt.pressed.emit())
		_holder.add_child(g)
		g.size = bt.size
		g.pivot_offset = bt.size / 2.0
		_ghosts[id] = {bt = bt, ghost = g, dx = sg * rng.randf_range(3.0, 9.0), l = 0.0, vl = 0.0, r = 0.0, vr = 0.0,
			filter = bt.mouse_filter, alpha = bt.modulate.a}
		bt.modulate.a = 0.0
		bt.mouse_filter = Control.MOUSE_FILTER_IGNORE

## the torn buttons back in their places
func _drop_ghosts() -> void:
	for id: int in _ghosts:
		var gh: Dictionary = _ghosts[id]
		if is_instance_valid(gh.ghost): (gh.ghost as Node).queue_free()
		if is_instance_valid(gh.bt):
			(gh.bt as Button).modulate.a = float(gh.alpha)
			(gh.bt as Button).mouse_filter = gh.filter
	_ghosts.clear()

func _buttons() -> Array:
	var out: Array = []
	for n in info.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.x > 40.0 and not (b.get_parent() is Button): out.append(b)
	return out

## a point of the screen in the card's own points
func _rel(p: Vector2) -> Vector2:
	return p - card.get_global_rect().position

# ---------------------------------------------------------------- the show

func _begin(wake: float, hold: float, hot: Vector3) -> void:
	_clear()
	_drop_ghosts()
	_on = true
	_t = 0.0
	_wake = wake
	_hold = hold
	_hot = hot
	_level = 1
	_mul = 1.0
	_break = false
	_pushed = []
	_lvl_at = -9.0
	_sites(1)

## a tap while they stand: more of them, and bigger
func _tap() -> void:
	if not _on or _t < _wake + 0.4 or _t > _hold - 0.6 or _level >= 3: return
	_level += 1
	_lvl_at = _t
	_break = _level >= 3
	_sites(_level, true)
	Sfx.play("reveal_3" if _level == 2 else "reveal_4")
	Sfx.buzz(40 if _level == 2 else 70)

func _clear() -> void:
	for c: Dictionary in _cs:
		if is_instance_valid(c.node): (c.node as Node).queue_free()
	_cs.clear()

## how far a crystal has grown `d` seconds after its turn: in layers, each a quick push and a rest
static func _grown(d: float) -> float:
	if d <= 0.0: return 0.0
	var j := floorf(d / BEAT)
	if j >= STEPS: return 1.0
	var f := minf(1.0, (d - j * BEAT) / (BEAT * 0.55))
	f = 1.0 - pow(1.0 - f, 4.0)
	return pow((j + f) / STEPS, 0.85)

static func _jump(d: float) -> float:
	if d <= 0.0: return 0.0
	return (d / 0.2) * exp(1.0 - d / 0.2)

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card):
		queue_free()
		return
	if test_tap > 0.0 and _test_n < test_taps:
		_test_t += dt
		if _test_n == 0 and _test_t >= test_tap:
			_test_n = 1
			_test_t = 0.0
			view.tapped.emit()
			view._sprout()
		elif _test_n >= 1 and _on and _t > _wake + 1.2 + (_test_n - 1) * 1.3:
			_test_n += 1
			_tap()
	if not _on:
		return
	_t += dt
	_mul = lerpf(_mul, float(GROW_K[_level]), minf(1.0, dt * 5.0))
	if absf(_mul - float(GROW_K[_level])) < 0.004: _mul = float(GROW_K[_level])
	# the layers: each its own part of the card (in the card's points) - BACK the card and a margin, IN the stone's
	# window, TOP a strip over the panel's lower rim
	var pad := Reveal.CARD_PAD
	var vpos := _rel(view.get_global_rect().position)
	var low := card.size.y - pad - 1.0
	for bit: int in _layers:
		var L: Dictionary = _layers[bit]
		var rg := Rect2(-Vector2.ONE * MARGIN, card.size + Vector2.ONE * MARGIN * 2.0)
		if bit == TOP: rg = Rect2(-TOP_SIDE, low - TOP_H, card.size.x + TOP_SIDE * 2.0, TOP_H)
		if bit == IN:
			# (a child of the stone's window: laid over the whole of it, the frame's rounded mask and the panel cut it)
			rg = Rect2(vpos, view.size)
			(L.clip as Control).position = Vector2.ZERO
		else:
			(L.clip as Control).position = card.position + rg.position
		(L.clip as Control).size = rg.size
		(L.tex as Control).position = Vector2.ZERO
		(L.tex as Control).size = rg.size
		L.rg = rg
	var mid := card.size / 2.0
	var busy := false
	var used := {}
	var rest := {}                # a torn button's id -> [its bottom where it rests, its middle x]
	var tips := {}                # -> [how high over that bottom the highest tip under its left side is, its right]
	for id: int in _ghosts:
		var rb := _ghosts[id].bt as Button
		if not is_instance_valid(rb): continue
		var rr := Rect2(_rel(rb.get_global_rect().position), rb.size)
		rest[id] = [rr.end.y, rr.get_center().x]
		tips[id] = [0.0, 0.0]
	var heats := {}
	for c: Dictionary in _cs:
		var mi: MeshInstance3D = c.node
		if c.gone or not is_instance_valid(mi): continue
		var d := _t - float(c.at)
		var g := _grown(d)
		# the heat of each layer as it comes
		var heat := 0.0
		if d > 0.0 and d < STEPS * BEAT + 1.4:
			heat = 0.7 * exp(-fmod(d, BEAT) / BEAT * 1.2) if d < STEPS * BEAT else 0.3 * exp(-(d - STEPS * BEAT) * 2.5)
		var p: Vector2 = c.p
		var b: Basis = c.b
		var back := _t - _hold - float(c.out)
		if back > 0.0:
			if _break:
				# broken off: it falls, turning, and is gone below the card
				if (c.vel as Vector2) == Vector2.ZERO:
					c.vel = Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-90.0, -20.0))
					c.spin = rng.randf_range(-5.0, 5.0)
				c.vel = (c.vel as Vector2) + Vector2(0, 900.0) * dt
				c.p = p + (c.vel as Vector2) * dt
				c.ang = float(c.ang) + float(c.spin) * dt
				p = c.p
				b = Basis(Vector3(0, 0, 1), float(c.ang)) * b
				g *= clampf(1.0 - (back - 0.7) / 0.5, 0.0, 1.0)
				if back > 1.2: c.gone = true
			else:
				# back into the brass: it shrinks away into its foot, warm again
				var u := clampf(back / 0.6, 0.0, 1.0)
				g *= 1.0 - u * u * u
				heat = maxf(heat, 0.5 * sin(u * PI))
				if u >= 1.0: c.gone = true
		if c.gone or g <= 0.001:
			mi.visible = false
			if not c.gone: busy = true
			continue
		busy = true
		mi.visible = true
		var s := float(c.s) * g * _mul
		var w := s * float(c.slim)
		mi.transform = Transform3D(b * Basis.from_scale(Vector3(w, s, w)), Vector3(p.x - mid.x, mid.y - p.y, 0.0))
		used[int(c.layer)] = true
		# (a tip under a torn button: what it holds up; one broken off and falling holds nothing)
		if int(c.push) != 0 and rest.has(int(c.push)) and not (_break and back > 0.0):
			var tip: Vector2 = p + (c.d2 as Vector2) * float(c.len) * g * _mul
			var e: Array = rest[int(c.push)]
			var side := 0 if tip.x < float(e[1]) else 1
			(tips[int(c.push)] as Array)[side] = maxf(float((tips[int(c.push)] as Array)[side]), float(e[0]) - tip.y - EMBED)
		heats[c.mat] = maxf(float(heats.get(c.mat, 0.0)), heat)
	for m: ShaderMaterial in heats: m.set_shader_parameter("grow_heat", float(heats[m]))
	var settled := card.scale.is_equal_approx(Vector2.ONE)
	for bit: int in _layers:
		var on: bool = used.has(bit) and settled
		var L: Dictionary = _layers[bit]
		(L.clip as Control).visible = on
		var vp := L.vp as SubViewport
		if on:
			var rg: Rect2 = L.rg
			var want := Vector2i((rg.size * DENS).round()).max(Vector2i(8, 8))
			if vp.size != want: vp.size = want
			var cam := L.cam as Camera3D
			cam.size = rg.size.y
			var ctr := rg.get_center()
			cam.position = Vector3(ctr.x - mid.x, mid.y - ctr.y, 400.0)
		elif vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS and vp.size != Vector2i(64, 64):
			vp.size = Vector2i(64, 64)     # (its big picture let go)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_seal.visible = used.has(IN) and settled
	_seal.position = Vector2(-1.0, _rel(info.get_global_rect().position).y - _rel(view.get_global_rect().position).y - 3.0)
	_seal.size = Vector2(view.size.x + 2.0, Reveal.INFO_R * 2.0 + 8.0)
	# the torn buttons: each side on its stiff spring towards the highest tip under it
	for id: int in _ghosts:
		var gh: Dictionary = _ghosts[id]
		var bt := gh.bt as Button
		var g := gh.ghost as Button
		if not is_instance_valid(bt) or not is_instance_valid(g): continue
		var held: Array = tips.get(id, [0.0, 0.0])
		var t_l := clampf(float(held[0]), 0.0, LIFT_MAX)
		var t_r := clampf(float(held[1]), 0.0, LIFT_MAX)
		# (a stiff board: the side with nothing under it is carried up by the other, a third as far)
		t_l = maxf(t_l, t_r * 0.33)
		t_r = maxf(t_r, t_l * 0.33)
		gh.vl = float(gh.vl) + ((t_l - float(gh.l)) * 260.0 - float(gh.vl) * 27.0) * dt
		gh.l = float(gh.l) + float(gh.vl) * dt
		gh.vr = float(gh.vr) + ((t_r - float(gh.r)) * 260.0 - float(gh.vr) * 27.0) * dt
		gh.r = float(gh.r) + float(gh.vr) * dt
		# (at rest it stands still: a spring's last hair-wide swings shimmered in its words)
		if absf(t_l - float(gh.l)) < 0.05 and absf(float(gh.vl)) < 0.5:
			gh.l = t_l
			gh.vl = 0.0
		if absf(t_r - float(gh.r)) < 0.05 and absf(float(gh.vr)) < 0.5:
			gh.r = t_r
			gh.vr = 0.0
		var lift := (float(gh.l) + float(gh.r)) / 2.0
		g.size = bt.size
		g.position = (card.position + _rel(bt.get_global_rect().position) + Vector2(float(gh.dx) * lift / 50.0, -lift)).round()
		g.rotation = clampf(atan2(float(gh.l) - float(gh.r), bt.size.x * 0.62), -0.34, 0.34)
		g.visible = settled
	# the badges, the figures, the buttons: pushed up as the wave passes them, and again at each new level
	var stone := _rel(view.get_global_rect().get_center())
	for n in info.find_children("*", "", true, false):
		if not (n is Label or n is Button) or not (n as Control).is_visible_in_tree(): continue
		var cn := n as Control
		if cn.get_parent() is Button: continue
		var id := cn.get_instance_id()
		var dist := _rel(cn.get_global_rect().get_center()).distance_to(stone)
		var j := _jump(_t - _wake - 0.15 - dist / WAVE) * 5.0 + _jump(_t - _lvl_at - dist / (WAVE * 3.0)) * 4.0
		var o := Vector2(0, -j) if busy else Vector2.ZERO
		if id in _pushed: o = Vector2.ZERO    # (its copy moves, not it)
		var last: Vector2 = _drift.get(id, Vector2.ZERO)
		cn.position += o - last
		_drift[id] = o
	if not busy and _t > _hold + 0.5:
		# (the buttons have a moment to settle on their springs)
		var still := true
		for gh: Dictionary in _ghosts.values():
			if absf(float(gh.l)) > 0.01 or absf(float(gh.r)) > 0.01: still = false
		if still or _t > _hold + 3.0:
			_on = false
			_drop_ghosts()
			_clear()
