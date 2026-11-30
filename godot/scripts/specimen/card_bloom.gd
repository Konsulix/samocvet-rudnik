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
const GROW_K := [1.0, 1.0, 1.22, 1.45]   # how big they stand, by the level of the bloom (1..3)

static var test_tap := 0.0    # a test key (-- bloom_tap=S): a tap on the stone S s after the card opens...
static var test_taps := 1     # ...(-- bloom_taps=N) and N-1 more while it grows, 1.3 s apart

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var _holder: Control
## three layers of one 3D world (render layers, a camera each): IN over the card, cut to the stone's window - what
## grows there comes out from under the brass and from behind the panel's top; BACK behind the card - out past its
## rim; TOP over the card, cut above the buttons - at their corners, from behind them
const IN := 1
const BACK := 2
const TOP := 4
var _layers := {}             # bit -> {vp, cam, clip, tex}
var _world: Node3D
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
		vp.msaa_3d = Viewport.MSAA_4X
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
		clip.clip_contents = bit != BACK
		clip.visible = false
		var tex := TextureRect.new()
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.texture = vp.get_texture()
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		clip.add_child(tex)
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
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.environment = e
	_world.add_child(env)
	view.sprouted.connect(_begin)
	view.tapped.connect(_tap)
	tree_exiting.connect(func() -> void:
		for L: Dictionary in _layers.values():
			if is_instance_valid(L.clip): (L.clip as Node).queue_free())

# ---------------------------------------------------------------- where they grow

## a place in the card (points, from its corner) and a direction: a little druse - a bigger crystal and a fan of
## smaller ones from the same foot, one glass for them all. Its foot is sunk back out of sight (under the brass,
## behind the card)
func _site(at: Vector2, dir: Vector2, len_pt: float, layer: int, delay := -1.0) -> void:
	dir = dir.normalized()
	var stone := _rel(view.get_global_rect().get_center())
	var when := delay if delay >= 0.0 else _wake + 0.15 + at.distance_to(stone) / WAVE + rng.randf() * 0.12
	var side := dir.orthogonal()
	var foot := at - dir * 7.0
	var m := SpecUtil.mat_copy((_src[rng.randi() % _src.size()] as Array)[1] as ShaderMaterial)
	m.set_shader_parameter("grow_on", 1.0)
	m.set_shader_parameter("grow_h", 10000.0)
	m.set_shader_parameter("grow_w", 0.0001)
	m.set_shader_parameter("grow_sweep", -1000.0)
	m.set_shader_parameter("grow_col", _hot)
	m.set_shader_parameter("grow_heat", 0.0)
	_crystal(foot, dir.rotated(rng.randf_range(-0.12, 0.12)), len_pt + 7.0, when, true, layer, m)
	var n := 2 + rng.randi() % 3
	for k in n:
		var u := (float(k) + rng.randf_range(0.2, 0.8)) / n * 2.0 - 1.0     # across the fan
		_crystal(foot + side * u * rng.randf_range(5.0, 9.0), dir.rotated(u * rng.randf_range(0.45, 0.8)),
			(len_pt * rng.randf_range(0.4, 0.72)) + 7.0, when + 0.1 + rng.randf() * 0.3, false, layer, m)

func _crystal(at: Vector2, dir: Vector2, len_pt: float, when: float, big: bool, layer: int, m: ShaderMaterial) -> void:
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
	# little towards the eye; turned about itself by chance. Slimmer than the stone's own stubby ones: it must read
	# as a spike at the size of a fingertip
	var up := Vector3(dir.x, -dir.y, rng.randf_range(0.1, 0.35)).normalized()
	var x := up.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	var b := Basis(x, up, x.cross(up)).rotated(up, rng.randf() * TAU)
	var sc := len_pt / float(s[2])
	var wide := (s[0] as Mesh).get_aabb().size.x * sc
	var slim := clampf(len_pt * rng.randf_range(0.36, 0.5) / maxf(wide, 0.01), 0.3, 1.0)
	_cs.append({node = mi, mat = m, b = b, s = sc, slim = slim, at = when, p = at, heat = 0.0, layer = layer,
		vel = Vector2.ZERO, spin = 0.0, ang = 0.0, gone = false, out = rng.randf() * 0.25})

## the bloom's sites of a level
func _sites(level: int, now := false) -> void:
	var cs := card.size
	var vr := Rect2(_rel(view.get_global_rect().position), view.size)
	var it := _rel(info.get_global_rect().position).y
	var pad := Reveal.CARD_PAD
	var d := (_t + 0.05) if now else -1.0
	var stagger := func() -> float:
		return (d + rng.randf() * 0.5) if now else -1.0
	match level:
		1:
			# out of the brass round the stone: the sides and the top (clear of the name in its corner), then the ribbon
			for i in 3:
				var y := lerpf(vr.position.y + Reveal.TITLE_H + 14.0, it - 34.0, (i + rng.randf_range(0.2, 0.8)) / 3.0)
				_site(Vector2(pad - 2.0, y), Vector2(1.0, rng.randf_range(-0.45, 0.1)), rng.randf_range(34.0, 54.0), IN, stagger.call())
				y = lerpf(vr.position.y + 26.0, it - 34.0, (i + rng.randf_range(0.2, 0.8)) / 3.0)
				_site(Vector2(cs.x - pad + 2.0, y), Vector2(-1.0, rng.randf_range(-0.45, 0.1)), rng.randf_range(34.0, 54.0), IN, stagger.call())
			for i in 2:
				var x := lerpf(cs.x * 0.5, cs.x - 52.0, (i + rng.randf_range(0.2, 0.8)) / 2.0)
				_site(Vector2(x, pad - 2.0), Vector2(rng.randf_range(-0.35, 0.35), 1.0), rng.randf_range(26.0, 40.0), IN, stagger.call())
			for i in 4:
				var x := lerpf(42.0, cs.x - 42.0, (i + rng.randf_range(0.15, 0.85)) / 4.0)
				_site(Vector2(x, it + 3.0), Vector2(rng.randf_range(-0.4, 0.4), -1.0), rng.randf_range(24.0, 42.0), IN, stagger.call())
		2:
			# out of the card's own rim, outwards; at the buttons' corners
			for i in 2:
				var y := lerpf(it + 30.0, cs.y - 30.0, (i + rng.randf_range(0.2, 0.8)) / 2.0)
				_site(Vector2(3.0, y), Vector2(-1.0, rng.randf_range(-0.6, 0.0)), rng.randf_range(22.0, 36.0), BACK, stagger.call())
				_site(Vector2(cs.x - 3.0, y), Vector2(1.0, rng.randf_range(-0.6, 0.0)), rng.randf_range(22.0, 36.0), BACK, stagger.call())
			for i in 2:
				_site(Vector2(lerpf(40.0, cs.x - 40.0, (i + rng.randf()) / 2.0), 3.0), Vector2(rng.randf_range(-0.4, 0.4), -1.0), rng.randf_range(22.0, 34.0), BACK, stagger.call())
			for bt in _buttons():
				var r := Rect2(_rel(bt.get_global_rect().position), bt.size)
				_site(r.position + Vector2(8.0, 3.0), Vector2(-0.45, -1.0).normalized(), rng.randf_range(16.0, 24.0), TOP, stagger.call())
				_site(r.position + Vector2(r.size.x - 8.0, 3.0), Vector2(0.45, -1.0).normalized(), rng.randf_range(16.0, 24.0), TOP, stagger.call())
		3:
			# overgrown: between the others all round the stone, along the ribbon, off the card's bottom
			for i in 4:
				var y := lerpf(vr.position.y + Reveal.TITLE_H + 6.0, it - 22.0, (i + rng.randf_range(0.1, 0.9)) / 4.0)
				_site(Vector2(pad - 2.0, y), Vector2(1.0, rng.randf_range(-0.6, 0.3)), rng.randf_range(40.0, 70.0), IN, stagger.call())
				y = lerpf(vr.position.y + 20.0, it - 22.0, (i + rng.randf_range(0.1, 0.9)) / 4.0)
				_site(Vector2(cs.x - pad + 2.0, y), Vector2(-1.0, rng.randf_range(-0.6, 0.3)), rng.randf_range(40.0, 70.0), IN, stagger.call())
			for i in 5:
				var x := lerpf(40.0, cs.x - 40.0, (i + rng.randf_range(0.1, 0.9)) / 5.0)
				_site(Vector2(x, it + 3.0), Vector2(rng.randf_range(-0.5, 0.5), -1.0), rng.randf_range(34.0, 58.0), IN, stagger.call())
			for i in 3:
				var x := lerpf(30.0, cs.x - 30.0, (i + rng.randf_range(0.1, 0.9)) / 3.0)
				_site(Vector2(x, cs.y - 3.0), Vector2(rng.randf_range(-0.5, 0.5), 1.0), rng.randf_range(22.0, 36.0), BACK, stagger.call())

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
	_on = true
	_t = 0.0
	_wake = wake
	_hold = hold
	_hot = hot
	_level = 1
	_mul = 1.0
	_break = false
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
	# the layers: each the card's rect and a margin, cut to its part of the card
	var rect := Rect2(-Vector2.ONE * MARGIN, card.size + Vector2.ONE * MARGIN * 2.0)
	var dens := clampf(_holder.get_viewport().get_final_transform().get_scale().x, 2.0, 3.0)
	var want := Vector2i((rect.size * dens).round())
	var it := _rel(info.get_global_rect().position).y
	var pad := Reveal.CARD_PAD
	var btn_top := card.size.y
	for bt: Button in _buttons(): btn_top = minf(btn_top, _rel(bt.get_global_rect().position).y)
	var cuts := {IN: Rect2(pad, pad, card.size.x - pad * 2.0, it + 2.0 - pad), BACK: rect,
		TOP: Rect2(0, it, card.size.x, btn_top + 3.0 - it)}
	for bit: int in _layers:
		var L: Dictionary = _layers[bit]
		var ct: Rect2 = cuts[bit]
		(L.clip as Control).position = card.position + ct.position
		(L.clip as Control).size = ct.size
		(L.tex as Control).position = rect.position - ct.position
		(L.tex as Control).size = rect.size
		if (L.vp as SubViewport).size != want: (L.vp as SubViewport).size = want
		(L.cam as Camera3D).size = rect.size.y
	var mid := card.size / 2.0
	var busy := false
	var used := {}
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
		heats[c.mat] = maxf(float(heats.get(c.mat, 0.0)), heat)
	for m: ShaderMaterial in heats: m.set_shader_parameter("grow_heat", float(heats[m]))
	var settled := card.scale.is_equal_approx(Vector2.ONE)
	for bit: int in _layers:
		var on: bool = used.has(bit) and settled
		((_layers[bit] as Dictionary).clip as Control).visible = on
		((_layers[bit] as Dictionary).vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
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
		var last: Vector2 = _drift.get(id, Vector2.ZERO)
		cn.position += o - last
		_drift[id] = o
	if not busy and _t > _hold + 0.5:
		_on = false
		_clear()
