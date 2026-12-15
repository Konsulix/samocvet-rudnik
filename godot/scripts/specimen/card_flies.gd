class_name CardFlies
extends Control
## The cloud of butterflies (SpecSkullFx's flutter: Flock) does not keep to its stone: when the cloud takes off, now and
## then one or two of its butterflies leave the stone's frame and fly out over the card — to settle on the top of a
## button, of the info panel's frame (the ribbon) or of the card itself — sit a while opening their wings to the sun,
## and fly back into the cloud. The very same butterfly: hidden in the stone while it is out, a butterfly of its kind
## in a 3D layer of its own over the card (a transparent SubViewport). It flies and lands as the trailer's did
## (tests/butterfly_flight): SpecButterfly's own Fly, its own approach, landing, sitting and take-off, onto a spot
## facing up, the camera looking a little down on it — a butterfly on a ledge seen dead level was a thin line.

const PX := 2.5               # the layer's pixels a point
const PITCH := 0.35           # the camera's look down (as the trailer's)
const SPAN := 40.0            # its wingspan on the card, in points
const EVERY := [0.7, 1.8]     # how often one leaves, while the cloud is up
const OUT_MIN := 3            # (24.11: a cloud - 3..6 out, two or three on one button)
const OUT_MAX := 6
## how likely each kind of spot: a button, the ribbon, the card's top (24.11: the top was one of five spots, never seen)
const SPOT_W := [1.0, 1.0, 1.6]

static var test_every := 0.0  # a test key (-- flies_every=S): one leaves every S s, cloud up or not
static var test_spot := -1    # a test key (-- flies_spot=0|1|2): only there - a button, the ribbon, the card's top
## the layer reaches this far past the card on every side: one sitting on the card's very top stands out over it (23.11:
## the layer the card's size cut it off at its edge) — and further above it: taking off from the card's top it climbs
## (23.11: cut off at 60 points up)
const MARGIN := 50.0
const MARGIN_TOP := 190.0

var card: Control
var view: SpecView
var info: Control
var flock: Node
var find: Node3D
var _vp: SubViewport
var _hold: Node3D
var _rect: TextureRect
## (24.11: "from under the skull, and back there") one still behind the skull is drawn in a layer of its own (_vpb,
## the same world seen by a camera of the hidden ones' visual layer), cut by the skull's silhouette: the find drawn
## again unshaded on a clear background by the stone's own camera (_mvp) - only while one is behind it
var _vpb: SubViewport
var _rectb: TextureRect
var _mvp: SubViewport
var _mcam: Camera3D
var _out := []                # {fb, src, spot (card point), from, stage, t}
var _next := 2.0
var _t := 0.0
var _mask_img: Image          # the skull's silhouette read back from the GPU (_mask_refresh)
var _mask_at := -1.0
var _mask_drawn := -1.0
var rng := RandomNumberGenerator.new()
## (9.12) the swarm of fireflies (SpecSkullFx's Swarm) leaves its skull the same way: a few of its fireflies — the very
## same models, blinking with the swarm, in step with it when it falls into step — fly out and wander over the panel,
## and go back under the skull. The card is night: where a firefly glows the night opens round it, its light on the brass
## and the words, the words throwing short shadows away from it. A tap on the stone startles them all
var fire := false
var swarm: SpecSkullFx.Swarm
var _bbc: BackBufferCopy
var _shadow: ColorRect
var _night: ColorRect
var _glow: ColorRect
var _scare := -100.0
var _finger := Vector2.INF     # (9.12) a finger held on the panel: the fireflies gather round it, and light it
var _words0 := {}              # a word's own colour, to give back after the concert
var _beat := -1
var _crickets: AudioStreamPlayer
const NIGHT := 0.5
const SNACK_NIGHT := 0.2       # (14.12) a light snack's night: this much of the fireflies' own
const FF_COL := Color(0.72, 1.0, 0.3)
const FF_REACH := 56.0         # a lit firefly's light on the card, in points
const FF_GROW := 2.6           # how much bigger one is out on the card than it was round the skull

## p: the built find; only one with the cloud of butterflies (SpecSkullFx's Flock)
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecSkullFx.Flock)
	var sw := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecSkullFx.Swarm)
	if found.is_empty() and sw.is_empty(): return
	# (11.12) a summer night (a pair of legends): the butterflies' and the fireflies' both, taking turns — day, dusk,
	# night, dawn (night_k); the fireflies' card keeps the clock
	if not found.is_empty() and not sw.is_empty() and String(p.get_meta("pair", "")) == "summer":
		for want_fire: bool in [false, true]:
			var c2 := CardFlies.new()
			c2.card = card_
			c2.view = view_
			c2.info = info_
			c2.fire = want_fire
			c2.summer = true
			c2.flock = sw[0] if want_fire else found[0]
			if want_fire:
				c2.swarm = sw[0]
				c2.stone_flock = found[0]
				p.set_meta("ff_tap", true)
			c2.find = p
			card_.add_child(c2)
		return
	var cf := CardFlies.new()
	cf.card = card_
	cf.view = view_
	cf.info = info_
	cf.fire = found.is_empty()
	cf.flock = sw[0] if cf.fire else found[0]
	if cf.fire:
		cf.swarm = sw[0]
		p.set_meta("ff_tap", true)
	cf.find = p
	card_.add_child(cf)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("card_zoom="): view._zoom_to = float(ar.get_slice("=", 1))   # a test key: the stone zoomed in
	if fire: _night_layers()
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	# the butterflies' own "find": nothing in it (Fly looks round its find for a box and things to keep out of)
	_hold = Node3D.new()
	_hold.set_meta("grown", {})
	_vp.add_child(_hold)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, sin(PITCH), cos(PITCH)) * 400.0
	cam.near = 1.0
	cam.far = 1000.0
	_vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	# the trailer's light: a warm key from above, a cool rim behind, a soft ambient
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_color = Color(0.45, 0.45, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.9, 0.5, 0)
	key.light_color = Color(1.0, 0.93, 0.82)
	key.light_energy = 0.45 if fire else 1.3
	_vp.add_child(key)
	if fire: e.ambient_light_color = Color(0.18, 0.22, 0.2)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.3, PI + 0.4, 0)
	rim.light_color = Color(0.6, 0.75, 1.0)
	rim.light_energy = 0.8
	_vp.add_child(rim)
	# (10.12: on their way home they turned very dark — the layer behind the skull (camera on layer 2) saw no lamps:
	# a light is culled by the camera's mask like anything else; both lamps are in both layers)
	key.layers = 3
	rim.layers = 3
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)
	cam.cull_mask = 1
	_vpb = SubViewport.new()
	_vpb.transparent_bg = true
	_vpb.msaa_3d = Viewport.MSAA_4X
	_vpb.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vpb)
	_vpb.world_3d = _vp.find_world_3d()
	var camb := Camera3D.new()
	camb.projection = Camera3D.PROJECTION_ORTHOGONAL
	camb.near = 1.0
	camb.far = 1000.0
	camb.cull_mask = 2
	_vpb.add_child(camb)
	camb.current = true
	_rectb = TextureRect.new()
	_rectb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rectb.texture = _vpb.get_texture()
	_rectb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rectb.stretch_mode = TextureRect.STRETCH_SCALE
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/fly_behind.gdshader")
	_rectb.material = bm
	_rectb.visible = false
	add_child(_rectb)
	_mvp = SubViewport.new()
	_mvp.transparent_bg = true
	_mvp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_mvp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mvp)
	_mvp.world_3d = view.studio.vp.find_world_3d()
	_mcam = Camera3D.new()
	# (its own clear background: with the studio's sky the mask was solid)
	var me := Environment.new()
	me.background_mode = Environment.BG_CLEAR_COLOR
	_mcam.environment = me
	_mcam.cull_mask = 0xFFFFF & ~SpecStudio.BACKDROP   # (not the studio's haze behind the find)
	_mvp.add_child(_mcam)
	_mcam.current = true
	bm.set_shader_parameter("mask", _mvp.get_texture())
	# the butterflies out on the card go home with it closed
	tree_exiting.connect(func() -> void:
		for o: Dictionary in _out:
			if is_instance_valid(o.src):
				(o.src as Node3D).visible = true
				_fade(o.src, 0.0))

## a card point (x right, y down) into the layer's world: a vertical plane through 0, its height stretched by the
## camera's tilt (an orthographic look down shortens it so much) — the card's middle at 0
func _w(p: Vector2) -> Vector3:
	return Vector3(p.x - card.size.x * 0.5, (card.size.y * 0.5 - p.y) / cos(PITCH), 0.0)

## a point of the stone's scene on the card (as CardBolt finds its own)
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return card.get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## where one may sit, in the card's space: [the point it is set down at, how far either side]: the buttons' tops, the
## top of the info panel's frame (the ribbon), the card's very top — a few points below each edge: seen from a little
## above, its body sits over its feet, and set on the edge itself it hung clear of it
func _spots() -> Array:
	var to_card := card.get_global_transform().affine_inverse()
	var out := []
	for n in info.find_children("*", "Button", true, false):
		var b := n as Button
		if not b.is_visible_in_tree(): continue
		var r: Rect2 = to_card * b.get_global_transform() * Rect2(Vector2.ZERO, b.size)
		out.append([Vector2(r.get_center().x, r.position.y + 3.5), r.size.x * 0.4, 0])
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	out.append([Vector2(card.size.x * 0.5, ig.position.y - 1.5), (ig.size.x - Reveal.INFO_R * 2.0) * 0.42, 1])
	out.append([Vector2(card.size.x * 0.6, 2.0), card.size.x * 0.3, 2])
	# (10.12) the deer's spring (a pair of legends): the flowers open on the card's frame (CardDeer)
	for q: Array in card.get_meta("deer_flowers", []):
		out.append([(q[0] as Vector2) + Vector2(0.0, -float(q[1]) * 0.25), float(q[1]) * 0.35, 3])
	if test_spot >= 0: out = out.filter(func(q: Array) -> bool: return int(q[2]) == test_spot)
	return out

## one of the cloud's butterflies leaves the stone for a spot on the card — one the skull hides whole just now (false:
## none is, or no spot is free: soon again)
func _leave() -> bool:
	var spots := _spots()
	spots.shuffle()
	# a kind of spot first, by its weight, then its spots first
	var wsum := 0.0
	for w: float in SPOT_W: wsum += w
	var pick := rng.randf() * wsum
	var kind := 0
	while kind < 2 and pick > float(SPOT_W[kind]):
		pick -= float(SPOT_W[kind])
		kind += 1
	# (to the deer's flowers first, while they are open: what they came for)
	if spots.any(func(q: Array) -> bool: return int(q[2]) == 3) and rng.randf() < 0.8: kind = 3
	spots.sort_custom(func(a: Array, b: Array) -> bool: return int(int(a[2]) == kind) > int(int(b[2]) == kind))
	# (most often to where one or two already sit: two or three together on a button - 24.11, "a cloud")
	if rng.randf() < 0.7:
		var company := spots.filter(func(q: Array) -> bool:
			var n := 0
			for o: Dictionary in _out:
				if (o.spot as Vector2).distance_to(q[0]) <= float(q[1]) + SPAN: n += 1
			return n >= 1 and n <= 2)
		if company.size(): spots = company + spots
	var at := Vector2.INF
	for s: Array in spots:
		var q: Vector2 = s[0] + Vector2(rng.randf_range(-1.0, 1.0) * float(s[1]), 0.0)
		var ok := true
		for o: Dictionary in _out:
			if (o.spot as Vector2).distance_to(q) < SPAN * 0.7: ok = false
		if ok:
			at = q
			break
	if at == Vector2.INF: return false
	var flies := find.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return n is SpecButterfly.Fly and (n as Node3D).visible and (n as SpecButterfly.Fly).looked and (n as SpecButterfly.Fly).state == SpecButterfly.Fly.FLY)
	# (the cloud down on the skull: one of those resting takes off from it - 24.11, they left only while the cloud was up)
	if flies.is_empty():
		flies = find.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecButterfly.Fly and (n as Node3D).visible)
	# only one round the back of the skull with the skull's silhouette over all of it: it changes over unseen and comes
	# out from behind it (23.11: the swap in mid-air was abrupt; 26.11, measured: «behind» was only «farther than the
	# find's middle» — 3 of 19 changed over beside the skull, in plain sight — and with none behind, one in front went)
	var cam := view.studio.cam
	var deep := func(w: Vector3) -> float: return -(cam.global_transform.affine_inverse() * w).z
	var mid: float = deep.call(find.global_position)
	flies = flies.filter(func(n: Node) -> bool:
		return float(deep.call((n as Node3D).global_position)) > mid \
			and _cover(_proj((n as Node3D).global_position), _twin_span(n as Node3D) * 0.85).x >= 0.6)
	# (10.12, the deer's spring) none hidden: to its flowers they come in from beyond the card's edge instead, and go
	# off there again — a thin stag's skull hides almost none of its cloud, and these are visitors to the blossom
	if flies.is_empty():
		return kind == 3 and _visitor(at)
	var src: SpecButterfly.Fly = flies[rng.randi() % flies.size()]
	if not SpecButterfly.KINDS.has(src.kind): return false
	var land := _w(at)
	var fb := SpecButterfly.put(_hold, Rng32.new(rng.randi() % 99999), src.kind, land, Vector3.UP,
			SPAN / float(SpecButterfly.KINDS[src.kind].span) / maxf(SpecButterfly.fly_big, 0.01), false, [[land, Vector3.UP]]) as SpecButterfly.Fly
	fb.visible = false
	_out.append({fb = fb, src = src, spot = at, from = _proj(src.global_position), stage = 0, t = 0.0, fade = 0.0})
	return true

## a butterfly of the cloud's kind flying in from past the card's edge to a flower on its frame (the deer's spring)
func _visitor(at: Vector2) -> bool:
	var kin := find.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecButterfly.Fly and SpecButterfly.KINDS.has((n as SpecButterfly.Fly).kind))
	if kin.is_empty(): return false
	var src: SpecButterfly.Fly = kin[rng.randi() % kin.size()]
	var land := _w(at)
	var fb := SpecButterfly.put(_hold, Rng32.new(rng.randi() % 99999), src.kind, land, Vector3.UP,
			SPAN / float(SpecButterfly.KINDS[src.kind].span) / maxf(SpecButterfly.fly_big, 0.01), false, [[land, Vector3.UP]]) as SpecButterfly.Fly
	fb.visible = false
	var sd := -1.0 if at.x < card.size.x * 0.5 else 1.0
	var from := Vector2(card.size.x * 0.5 + sd * (card.size.x * 0.5 + MARGIN * 0.8), at.y + rng.randf_range(-140.0, 40.0))
	_out.append({fb = fb, src = src, spot = at, from = from, stage = 0, t = 0.0, fade = 0.0, visitor = true})
	return true

## how wide the stone's butterfly is on the card now, in points: its model's own wingspan (MODELS' span, times the
## model holder's scale in the stone's world) seen through the stone's camera at where it is (23.11: measured by the
## Fly's size, the card's came out half the size of the stone's)
func _twin_span(src: Node3D) -> float:
	var f := src as SpecButterfly.Fly
	var turn := f.get_child(0) as Node3D
	var wide := turn.global_transform.basis.get_scale().x * float(SpecButterfly.MODELS[f.kind].span)
	var side := view.studio.cam.global_transform.basis.x
	return maxf(4.0, _proj(src.global_position + side * wide).distance_to(_proj(src.global_position)))

## how many times the stone's camera blows things up now (pinch, double tap): 1 not zoomed
func _zk() -> float:
	var f := view.studio.cam.fov
	return tan(deg_to_rad(view._fov0 * 0.5)) / tan(deg_to_rad(maxf(f, 1.0) * 0.5)) if f > 0.0 else 1.0

## the card butterfly's own wingspan in points at k 1 (the layer's world is in points, its camera orthographic)
func _own_span(fb: SpecButterfly.Fly) -> float:
	var turn := fb.get_child(0) as Node3D
	var s0: Vector3 = turn.get_meta("s0") if turn.has_meta("s0") else turn.scale
	return s0.x * float(SpecButterfly.MODELS[fb.kind].span)

## where one going home hands over to its twin: past the skull's edge on the side it comes from, a little behind the
## skull's middle and a little up — in the stone's world
func _door(_fb: SpecButterfly.Fly) -> Vector3:
	var b := view.studio.cam.global_transform.basis
	var c := find.global_position
	var rad := 0.3
	for n in find.find_children("*", "", true, false):
		if n is SpecButterfly.Fly and (n as SpecButterfly.Fly).box.size.length() > 0.0:
			var bx: AABB = (n as SpecButterfly.Fly).box
			c = find.global_transform * bx.get_center()
			rad = (bx.size * find.global_transform.basis.get_scale()).length() * 0.32
			break
	# (straight behind its middle: the card one flies in under the skull's silhouette, and there, hidden, hands over)
	return c - b.z * rad * 0.9 + b.y * rad * 0.1

## its twin at the door, still and hidden (go: and now on, in behind the skull's middle, which hides it)
func _pin(n: Node3D, at: Vector3, go: bool) -> void:
	var f := n as SpecButterfly.Fly
	var par := f.get_parent() as Node3D
	f.pos = par.to_local(at)
	f.global_position = at
	f.state = SpecButterfly.Fly.FLY
	if not go:
		f.vel = Vector3.ZERO
		return
	var b := view.studio.cam.global_transform.basis
	var off := (at - find.global_position).dot(b.x)
	var behind := par.to_local(at - b.x * off * 1.3 - b.z * 0.2)
	f.vel = (behind - f.pos).normalized() * f.size * 3.0
	f.way = behind
	f.far = false
	f.retarget = 2.5
	f.dwell = 2.5
	f.beats_left = 6

## The skull's silhouette (the mask: the find unshaded by the stone's camera), read back from the GPU ten times a second
## while a butterfly is changing over — what truly hides one (26.11, as with the jellyfish: «behind the skull» was only
## «farther than its middle», and «under it» was «inside the find's box»: butterflies changed over in plain sight)
var _mask_wait := false
func _mask_refresh() -> void:
	# (13.12) without stopping for the GPU — a mask a frame or two old (GpuRead)
	# (15.12, measured: that first read at once stopped the card for 100–310 ms while the GPU caught up — read without
	# stopping from the first: till it is there none leaves the stone, as none is ever seen hidden — _leave, _leave_fire)
	if (not _mask_img or _t - _mask_at > 0.1) and not _mask_wait:
		_mask_at = _t
		_mask_wait = true
		var me: WeakRef = weakref(self)
		GpuRead.image_async(_mvp.get_texture(), func(img: Image) -> void:
			var it: Node = me.get_ref() as Node
			if it == null: return
			it.set("_mask_wait", false)
			if img: it.set("_mask_img", img))

## the mask at a card point: 0 clear .. 1 skull (the layer behind the skull is gone from 0.6 up: fly_behind.gdshader)
func _mask_a(cp: Vector2) -> float:
	if not _mask_img or _mask_img.get_width() < 2: return 0.0
	var ms := Vector2(_mask_img.get_size())
	var v: Vector2 = (view.get_global_transform().affine_inverse() * (card.get_global_transform() * cp)) / view.size * ms
	if v.x < 0.0 or v.y < 0.0 or v.x >= ms.x or v.y >= ms.y: return 0.0
	return _mask_img.get_pixelv(Vector2i(v)).a

## how much of the skull lies over a butterfly at a card point, r its half wingspan: [the least, the most]
func _cover(cp: Vector2, r: float) -> Vector2:
	var lo := 1.0
	var hi := 0.0
	for d: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r), Vector2(r, r) * 0.7,
			Vector2(-r, r) * 0.7, Vector2(r, -r) * 0.7, Vector2(-r, -r) * 0.7]:
		var a := _mask_a(cp + d)
		lo = minf(lo, a)
		hi = maxf(hi, a)
	return Vector2(lo, hi)

## the place in the stone's world seen at a card point, as deep as behind the skull (where its twin takes over)
func _behind_at(cp: Vector2) -> Vector3:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var px: Vector2 = (view.get_global_transform().affine_inverse() * (card.get_global_transform() * cp)) / k
	var door := _door(null)
	var depth := -(cam.global_transform.affine_inverse() * door).z
	return cam.project_position(px, depth)

## where on the card the skull is thickest round its middle: the nearest place to it with skull all round (r)
func _core_pt(r: float) -> Vector2:
	var t := _proj(_door(null))
	if _cover(t, r).x >= 0.6: return t
	var best := t
	var best_d := INF
	var vr: Rect2 = card.get_global_transform().affine_inverse() * (view.get_global_transform() * Rect2(Vector2.ZERO, view.size))
	for gy in 14:
		for gx in 12:
			var c := vr.position + Vector2((gx + 0.5) / 12.0, (gy + 0.5) / 14.0) * vr.size
			var dd := c.distance_to(t)
			if dd < best_d and _cover(c, r).x >= 0.6:
				best_d = dd
				best = c
	return best

## a card butterfly behind the skull (drawn in the cut layer) or out over the card
static func _behind(fb: Node, on: bool) -> void:
	for g in fb.find_children("*", "VisualInstance3D", true, false):
		(g as VisualInstance3D).layers = 2 if on else 1

## a card butterfly's place on the card (the layer's world back to the card's points)
func _cp(w: Vector3) -> Vector2:
	return Vector2(w.x + card.size.x * 0.5, card.size.y * 0.5 - w.y * cos(PITCH))

## the skull on the card: its find's box seen through the stone's camera
func _skull_rect() -> Rect2:
	var bx := AABB()
	for n in find.find_children("*", "", true, false):
		if n is SpecButterfly.Fly and (n as SpecButterfly.Fly).box.size.length() > 0.0:
			bx = (n as SpecButterfly.Fly).box
			break
	if bx.size.length() == 0.0: return Rect2()
	var r := Rect2(_proj(find.global_transform * bx.position), Vector2.ZERO)
	for i in 8:
		r = r.expand(_proj(find.global_transform * bx.get_endpoint(i)))
	return r

## a butterfly's see-through-ness: 0 solid .. 1 gone (every mesh of it)
static func _fade(n: Node, a: float) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).transparency = a

## the card butterfly's size: k of its own (its model's holder, under the Fly, which sets the Fly's own transform)
func _size(fb: Node3D, k: float) -> void:
	var turn := fb.get_child(0) as Node3D
	if not turn.has_meta("s0"): turn.set_meta("s0", turn.scale)
	turn.scale = (turn.get_meta("s0") as Vector3) * k

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(flock) or not is_instance_valid(info):
		queue_free()
		return
	if summer: _summer(dt)
	# over the card and MARGIN past it all round, MARGIN_TOP above; the camera looks at the rect's middle (_w is the
	# card's: its middle at 0)
	_rect.position = -position - Vector2(MARGIN, MARGIN_TOP)
	_rect.size = card.size + Vector2(MARGIN * 2.0, MARGIN + MARGIN_TOP)
	var want := Vector2i((_rect.size * PX).round())
	if _vp.size != want: _vp.size = want
	var cam := _vp.get_camera_3d()
	cam.size = _rect.size.y
	var cam_up := cam.global_transform.basis.y
	cam.position = Vector3(0, sin(PITCH), cos(PITCH)) * 400.0 + cam_up * (MARGIN_TOP - MARGIN) * 0.5
	var any_b := false
	var changing := _next < 0.5 and _out.size() < OUT_MAX   # (one about to leave: who is hidden behind the skull?)
	for o: Dictionary in _out:
		if bool(o.get("behind", false)): any_b = true
		if int(o.stage) == 3: changing = true
	_t += dt
	_rectb.visible = any_b
	_vpb.render_target_update_mode = SubViewport.UPDATE_ALWAYS if any_b else SubViewport.UPDATE_DISABLED
	# the mask: every frame while one is drawn behind the skull (it cuts it); ten times a second while it is only read
	var need_m := any_b or changing
	if any_b:
		_mvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif need_m and _t - _mask_drawn > 0.1:
		_mask_drawn = _t
		_mvp.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif not need_m:
		_mvp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if need_m: _mask_refresh()
	if any_b:
		_rectb.position = _rect.position
		_rectb.size = _rect.size
		if _vpb.size != _vp.size: _vpb.size = _vp.size
		var camb := _vpb.get_camera_3d()
		camb.size = cam.size
		camb.global_transform = cam.global_transform
	if need_m:
		var sc := view.studio.cam
		_mcam.global_transform = sc.global_transform
		_mcam.projection = sc.projection
		_mcam.fov = sc.fov
		_mcam.size = sc.size
		_mcam.keep_aspect = sc.keep_aspect
		_mcam.near = sc.near
		_mcam.far = sc.far
		_mcam.h_offset = sc.h_offset
		_mcam.v_offset = sc.v_offset
		var ms := Vector2i(maxi(2, view.studio.vp.size.x / 2), maxi(2, view.studio.vp.size.y / 2))
		if _mvp.size != ms: _mvp.size = ms
	if any_b:
		var bm := _rectb.material as ShaderMaterial
		var vr := Rect2(view.global_position - _rectb.global_position, view.size)
		bm.set_shader_parameter("view_rect", Vector4(vr.position.x, vr.position.y, vr.size.x, vr.size.y))
		bm.set_shader_parameter("lsize", _rectb.size)
	var skull := _skull_rect()
	# one leaves now and then while the cloud is up (Flock's phase 1), never too many out at once
	if view.is_visible_in_tree() and card.scale.is_equal_approx(Vector2.ONE):
		_next -= dt
		var up := true
		# (a summer night: the butterflies out by day, the fireflies by night)
		if summer: up = night_k > 0.8 if fire else night_k < 0.15
		# (the fireflies: out more readily for their concert, or to a finger)
		if fire and (_finger != Vector2.INF or (swarm.cycle() > 9.5 and swarm.cycle() < 19.0)): _next = minf(_next, 0.35)
		if _next <= 0.0 and up and _out.size() < OUT_MAX:
			if (_leave_fire() if fire else _leave()):
				_next = test_every if test_every > 0.0 else (rng.randf_range(0.4, 0.9) if _out.size() < OUT_MIN else rng.randf_range(EVERY[0], EVERY[1]))
			else:
				_next = 0.2
	for k in range(_out.size() - 1, -1, -1):
		var o: Dictionary = _out[k]
		var fb: SpecButterfly.Fly = o.fb
		o.t = float(o.t) + dt
		match int(o.stage):
			0:
				# once it has looked round (its first frame): in the air where its stone twin was, landing on the spot
				# (the trailer's way: its own approach and landing)
				if not fb.looked: continue
				var land := _w(o.spot)
				fb.pos = _w(o.from)
				fb.vel = (land - fb.pos).normalized() * fb.size * 3.0
				fb.yaw = atan2(fb.vel.x, fb.vel.z)
				if fire:
					# (a firefly does not land: it drifts from one place over the panel to the next, _drive_fire)
					fb.state = SpecButterfly.Fly.FLY
					_steer(fb, land)
					o.hop = rng.randf_range(1.6, 3.2)
				else:
					fb.state = SpecButterfly.Fly.LAND
					fb.spot = [land, Vector3.UP]
					fb.land_key = Vector3.INF
				fb._m_play("fly", 0.0, 0.0, 0.0)
				fb.visible = true
				# the stone's own size: it stays so all the way (23.11: grown to a size of its own it looked small)
				o.k0 = clampf(_twin_span(o.src) / _own_span(fb), 0.2, 3.0)
				# its size out on the card: as with the stone not zoomed (10.12: pinched in, the stone's camera blows all
				# up 2-3 times — a firefly copied at that size crossed the card huge), a firefly bigger again (FF_GROW)
				o.kc = float(o.k0) / _zk() * (FF_GROW if fire else 1.0)
				_size(fb, o.k0)
				# it takes its twin's place at once, behind the skull as its twin was, and comes out from under it
				_fade(fb, 0.0)
				# (behind the skull only if its twin was: one in front of it comes out in front)
				var ct := view.studio.cam.global_transform.affine_inverse()
				var back: bool = not bool(o.get("visitor", false)) and is_instance_valid(o.src) and -(ct * (o.src as Node3D).global_position).z > -(ct * find.global_position).z
				_behind(fb, back)
				o.behind = back
				if is_instance_valid(o.src) and not o.get("visitor", false): (o.src as Node3D).visible = false
				o.stage = 1
				o.t = 0.0
			1:
				# out from under the skull: over the card once clear of its silhouette — the silhouette itself (26.11,
				# measured: clear of the skull's box it was still half over the find, most times — and that half of it
				# jumped out over the skull in a frame)
				if bool(o.behind) and _cover(_cp(fb.pos), _own_span(fb) * float(o.k0) * 0.55).y < 0.05:
					o.behind = false
					_behind(fb, false)
				# (out from under the stone it takes its card size: a firefly comes nearer, bigger — round the stone a speck)
				_size(fb, lerpf(float(o.k0), float(o.kc), smoothstep(0.0, 1.4, float(o.t))))
				if fire:
					# (held by a finger or by the concert: there it stays — _drive_fire pins it — and does not go home)
					if o.get("pin", Vector2.INF) != Vector2.INF:
						_steer(fb, _w(o.pin))
						o.hop = float(o.t) + 1.0
						o.life = maxf(float(o.life), float(o.t) + 2.0)
					elif float(o.t) > float(o.hop):
						o.hop = float(o.t) + rng.randf_range(1.6, 3.4)
						o.spot = _hover_pt()
						_steer(fb, _w(o.spot))
					if float(o.t) > float(o.life):
						o.stage = 3
						o.t = 0.0
				elif fb.state == SpecButterfly.Fly.SIT:
					fb.timer = rng.randf_range(6.0, 12.0)
					o.stage = 2
				elif float(o.t) > 9.0:
					o.stage = 3   # (never got down: home)
			2:
				# sitting: warming its wings, as it landed (23.11: no turning round on the spot - it looked odd)
				_size(fb, float(o.kc))
				if fb.state == SpecButterfly.Fly.OFF or fb.state == SpecButterfly.Fly.FLY:
					o.stage = 3
					o.t = 0.0
			5:
				# (15.12) snapped by the lurker (a swamp night, eat): gone under; its twin round the skull lights again a
				# while later, fading in behind the stone
				if float(o.t) > 3.0 and is_instance_valid(o.src):
					var src := o.src as Node3D
					if not src.visible:
						src.visible = true
						_fade(src, 1.0)
					_fade(src, 1.0 - clampf((float(o.t) - 3.0) / 1.5, 0.0, 1.0))
				if float(o.t) > 4.5 or not is_instance_valid(o.src):
					if is_instance_valid(fb): fb.queue_free()
					_out.remove_at(k)
			3 when o.get("visitor", false):
				# (a visitor to the deer's flowers: off again past the card's edge it came in by)
				var off := _w(o.from)
				if fb.state == SpecButterfly.Fly.FLY:
					fb.beats_left = 9
					fb.want_glide = false
					fb.way = off
					fb.far = true
					fb.retarget = 99.0
					fb.dwell = 99.0
					fb.timer = 99.0
				_size(fb, float(o.kc))
				if fb.pos.distance_to(off) < SPAN or float(o.t) > 7.0:
					fb.queue_free()
					_out.remove_at(k)
			3:
				# home: in behind the skull (24.11: melting into its twin in mid-air it simply vanished) — its twin waits,
				# hidden, at a door just past the skull's edge and a little behind it; the card one flies there, hands over
				# to it, and the twin flies on behind the skull, which hides it
				var kt := clampf(_twin_span(o.src) / _own_span(fb), 0.2, 3.0) if is_instance_valid(o.src) else float(o.k0)
				var cp := _cp(fb.pos)
				var rr := _own_span(fb) * kt * 0.55
				# (where the skull is thickest round its middle, by its silhouette: there its twin waits, behind it)
				if not o.has("core") or _t - float(o.core_t) > 1.0:
					o.core = _core_pt(rr)
					o.core_t = _t
				if is_instance_valid(o.src): _pin(o.src, _behind_at(o.core), false)
				# first to a point just past the skull's side (there it goes behind: nothing of the skull covers it yet),
				# then in behind its middle - the skull's silhouette closing over it (24.11: gone behind while over the
				# skull's front, it vanished at once)
				var sk_c := skull.get_center()
				if not o.has("edge"):
					var sd := 1.0 if cp.x >= sk_c.x else -1.0
					var e := Vector2(sk_c.x + sd * (skull.size.x * 0.5 + SPAN * 0.35), sk_c.y - skull.size.y * 0.15)
					for n in 8:
						if _cover(e, rr).y < 0.05: break
						e.x += sd * SPAN * 0.5
					o.edge = e
				var home := _w(o.core) if bool(o.get("behind", false)) else _w(o.edge)
				if fb.state == SpecButterfly.Fly.FLY:
					fb.beats_left = 9
					fb.want_glide = false
					fb.way = home
					fb.far = true
					fb.retarget = 99.0
					fb.dwell = 99.0
					fb.timer = 99.0
				# shrinking back to its twin's size as it nears it
				var dist := fb.pos.distance_to(home)
				_size(fb, lerpf(kt, float(o.kc), clampf(dist / (SPAN * 3.0), 0.0, 1.0)))
				if not bool(o.get("behind", false)):
					# behind the skull from now on — as soon as it is clear of the skull's silhouette (taking off from a
					# button it is, at once), never while over it (26.11, measured: at the skull's box's edge it was still
					# half over the find, and that half vanished in a frame)
					if _cover(cp, rr).y < 0.05:
						o.behind = true
						_behind(fb, true)
				elif (_cover(cp, rr).x >= 0.6 and dist < SPAN * 1.2) or float(o.t) > 12.0:
					# hidden behind the skull, its silhouette over all of it: its twin takes over there, at once, behind
					# the very place, and flies on behind the skull
					o.stage = 4
					o.t = 0.0
					if is_instance_valid(o.src):
						_pin(o.src, _behind_at(cp) if _cover(cp, rr).x >= 0.6 else _behind_at(o.core), true)
						(o.src as Node3D).visible = true
						_fade(o.src, 0.0)
					_fade(fb, 1.0)
			4:
				var f := 1.0
				_fade(fb, f)
				if is_instance_valid(o.src): _fade(o.src, 1.0 - f)
				if f >= 1.0:
					fb.queue_free()
					_out.remove_at(k)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _out.size() else SubViewport.UPDATE_DISABLED
	_rect.visible = _out.size() > 0
	if fire: _drive_fire()

# ------------------------------------------------------------------ the fireflies (9.12)

## fly towards a point and keep going there (its own wandering off, landing and timing held off)
func _steer(fb: SpecButterfly.Fly, at: Vector3) -> void:
	fb.way = at
	fb.far = false
	fb.retarget = 99.0
	fb.dwell = 99.0
	fb.timer = 99.0

## a place for a firefly over the card: most often a little over one of the panel's words, badges or buttons — the
## brass of its frame now and then
func _hover_pt() -> Vector2:
	var to_card := card.get_global_transform().affine_inverse()
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	if rng.randf() < 0.75:
		var things := []
		for n in info.find_children("*", "Control", true, false):
			if (n is Label or n is Button) and (n as Control).is_visible_in_tree() and (n as Control).size.x > 4.0:
				things.append(n)
		if things.size():
			var c := things[rng.randi() % things.size()] as Control
			var r: Rect2 = to_card * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
			return r.get_center() + Vector2(rng.randf_range(-0.45, 0.45) * r.size.x, rng.randf_range(-16.0, 2.0))
	# (the brass: the ribbon over the panel, or a side of the card's frame by it)
	if rng.randf() < 0.5: return Vector2(rng.randf_range(0.15, 0.85) * card.size.x, ig.position.y - 4.0)
	var sd := 6.0 if rng.randf() < 0.5 else card.size.x - 6.0
	return Vector2(sd, rng.randf_range(ig.position.y - 120.0, ig.end.y - 20.0))

## one of the swarm's fireflies round the back of the skull, hidden by it whole, comes out over the card
func _leave_fire() -> bool:
	var cam := view.studio.cam
	var deep := func(w: Vector3) -> float: return -(cam.global_transform.affine_inverse() * w).z
	var mid: float = deep.call(find.global_position)
	var cands := swarm.flies.filter(func(e: Dictionary) -> bool:
		var n := e.fly as SpecButterfly.Fly
		if not is_instance_valid(n) or not n.visible or not n.looked: return false
		for o: Dictionary in _out:
			if o.src == n: return false
		return float(deep.call(n.global_position)) > mid and _cover(_proj(n.global_position), _twin_span(n) * 0.85).x >= 0.6)
	if cands.is_empty(): return false
	var e: Dictionary = cands[rng.randi() % cands.size()]
	var src := e.fly as SpecButterfly.Fly
	var at := _hover_pt()
	var land := _w(at)
	var fb := SpecButterfly.put_model(_hold, Rng32.new(rng.randi() % 99999), "firefly", "glow", 14.0, true, land, Vector3.UP,
			[[land, Vector3.UP]], false)
	for mm in fb.model.find_children("*", "MeshInstance3D", true, false):
		(mm as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gl := SpecSkullFx.firefly_glow(fb, FF_COL, rng.randf() * 20.0)
	# (10.12: its 3D halo quad stood out in the clear layer as a hard little disc round the tail — the card's own
	# light layer draws the glow, ff_lamp)
	for mm in fb.model.find_children("*", "MeshInstance3D", true, false):
		if (mm as MeshInstance3D).material_override == gl.halo: (mm as MeshInstance3D).visible = false
	fb.visible = false
	_out.append({fb = fb, src = src, spot = at, from = _proj(src.global_position), stage = 0, t = 0.0, fade = 0.0,
		ff = e, lamp = gl.lamp, halo = gl.halo, life = rng.randf_range(8.0, 14.0), hop = 99.0, b = 0.0})
	return true

## (15.12) a swamp night (SpecLegend.PAIRS "swamp"): the fireflies out over the card, for the lurker in the water
## under them — [where its lantern is (card points), how bright, its entry]
func prey() -> Array:
	var out := []
	if not fire: return out
	for o: Dictionary in _out:
		var fb: SpecButterfly.Fly = o.fb
		if int(o.stage) != 1 or not is_instance_valid(fb) or not fb.visible or bool(o.get("behind", false)): continue
		out.append([_lamp_cp(fb), float(o.get("b", 0.0)), o])
	return out

## snapped by the lurker: gone at once, its light with it (its twin back on the skull later, stage 5)
func eat(o: Dictionary) -> void:
	if not _out.any(func(q: Dictionary) -> bool: return is_same(q, o)) or int(o.stage) == 5: return
	var fb: SpecButterfly.Fly = o.fb
	if is_instance_valid(fb): fb.visible = false
	o.stage = 5
	o.t = 0.0
	o.pin = Vector2.INF

## where its lantern (its tail) is on the card now
func _lamp_cp(fb: SpecButterfly.Fly) -> Vector2:
	var tail := fb.model.find_child("firefly-fly_1", true, false) as MeshInstance3D
	var w := tail.global_transform * tail.get_aabb().get_center() if tail else fb.global_position
	return _cp(w)

## a tap on the stone: the swarm startled — on the skull and out on the card they all flash at once and scatter
func _startle() -> void:
	_scare = _t
	swarm.jolt(1.0)
	Sfx.buzz(25)
	for o: Dictionary in _out:
		if int(o.stage) != 1: continue
		var fb: SpecButterfly.Fly = o.fb
		var away := (fb.pos - _w(o.spot))
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.0), 0.0).normalized()
		fb.vel += dir * fb.size * 14.0 + away * 0.0
		o.hop = float(o.t) + rng.randf_range(0.6, 1.2)

func _night_layers() -> void:
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_shadow = ColorRect.new()
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/card_ff_shadow.gdshader")
	_shadow.material = sm
	sm.set_shader_parameter("by_min", 1.0)   # (12.12: the brass rim casts nothing, only the writing)
	add_child(_shadow)
	_night = ColorRect.new()
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := ShaderMaterial.new()
	nm.shader = preload("res://shaders/card_ff_night.gdshader")
	nm.set_shader_parameter("card_r", Reveal.CARD_R)
	_night.material = nm
	add_child(_night)
	_glow = ColorRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/card_ff_light.gdshader")
	_glow.material = gm
	add_child(_glow)
	view.tapped.connect(_startle)
	# crickets under it, soft, while the card is up
	_crickets = AudioStreamPlayer.new()
	var cs := Keep.res("res://assets/audio/amb/crickets.ogg") as AudioStreamOggVorbis
	if cs:
		cs = cs.duplicate() as AudioStreamOggVorbis
		cs.loop = true
	_crickets.stream = cs
	_crickets.volume_db = -80.0
	add_child(_crickets)
	if not Save.d.get("mute", false): _crickets.play()
	tree_exiting.connect(_unlight_words)

## each frame: the card fireflies' blink (the swarm's own, or its beat sweeping across the card; all at once when
## startled), and the night with its lights — theirs and the brightest of the skull's own
## the panel's words (not the buttons' own): [Label, its text's rect on the card]
func _words() -> Array:
	var to_card := card.get_global_transform().affine_inverse()
	var out := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.strip_edges() == "": continue
		var p := l.get_parent()
		var in_btn := false
		while p and p != info:
			if p is Button: in_btn = true
			p = p.get_parent()
		if in_btn: continue
		# (its text's own box, not the label's: a centred word in a wide label)
		var f := l.get_theme_font("font")
		var fs := l.get_theme_font_size("font_size")
		var tw := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if f else l.size.x
		var r: Rect2 = to_card * l.get_global_transform() * Rect2(Vector2.ZERO, l.size)
		var x0 := r.position.x
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: x0 = r.get_center().x - tw * 0.5
		elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: x0 = r.end.x - tw
		out.append([l, Rect2(x0, r.position.y, minf(tw, r.size.x), r.size.y)])
	return out

func _unlight_words() -> void:
	for l: Variant in _words0:
		if is_instance_valid(l): (l as Label).self_modulate = _words0[l]
	_words0.clear()

func _input(ev: InputEvent) -> void:
	if not fire or not is_instance_valid(info) or not view.is_visible_in_tree(): return
	var pos := Vector2.ZERO
	var down := false
	if ev is InputEventScreenTouch:
		pos = (ev as InputEventScreenTouch).position
		down = (ev as InputEventScreenTouch).pressed
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
		down = _finger != Vector2.INF
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
		down = (ev as InputEventMouseButton).pressed
	elif ev is InputEventMouseMotion:
		if _finger == Vector2.INF: return
		pos = (ev as InputEventMouseMotion).position
		down = true
	else: return
	if not down:
		_finger = Vector2.INF
		return
	if _finger == Vector2.INF:
		# (only a press on the panel itself, not on a button)
		if not info.get_global_rect().has_point(pos): return
		for b in info.find_children("*", "Button", true, false):
			if (b as Button).is_visible_in_tree() and (b as Button).get_global_rect().has_point(pos): return
	_finger = card.get_global_transform().affine_inverse() * pos

func _drive_fire() -> void:
	var scared := 0.0 if _t - _scare < 0.0 else SpecSkullFx.Swarm._flash(_t - _scare)
	var lights := []
	# (9.12) where each one holds now: round a finger; at their concert, each over a word of the panel; else free
	var cyc := swarm.cycle()
	var concert := smoothstep(9.5, 12.5, cyc) * (1.0 - smoothstep(19.5, 21.0, cyc))
	var flying := _out.filter(func(o: Dictionary) -> bool: return int(o.stage) == 1)
	var words := _words()
	for i in flying.size():
		var o: Dictionary = flying[i]
		if _finger != Vector2.INF:
			var ang := _t * 0.9 + float(i) * TAU / float(flying.size())
			o.pin = _finger + Vector2(cos(ang), sin(ang) * 0.75) * (20.0 + 6.0 * sin(_t * 2.3 + float(i)))
		elif concert > 0.3 and words.size():
			# (spread over the panel's width: each the free word nearest its own slot — 9.12, picked at random they
			# crowded the left half and left the value alone)
			if int(o.get("word", -1)) < 0 or int(o.word) >= words.size():
				var used := {}
				for q: Dictionary in flying: used[int(q.get("word", -1))] = true
				var slot := (float(i) + 0.5) / float(flying.size()) * card.size.x
				var pick := -1
				var best := INF
				for k in words.size():
					if used.has(k): continue
					var d: float = absf((words[k][1] as Rect2).get_center().x - slot) + rng.randf() * 20.0
					if d < best:
						best = d
						pick = k
				o.word = pick if pick >= 0 else rng.randi() % words.size()
			var wr: Rect2 = words[int(o.word)][1]
			o.pin = Vector2(wr.get_center().x + sin(_t * 1.3 + float(i)) * wr.size.x * 0.25, wr.position.y - 9.0)
		else:
			o.pin = Vector2.INF
			o.word = -1
	# the concert: every word lights as the beat sweeps across the card — the swarm's own beat, at the word's place
	var st := swarm.in_step()
	for w: Array in words:
		var l := w[0] as Label
		var wr: Rect2 = w[1]
		if not _words0.has(l): _words0[l] = l.self_modulate
		var acr := clampf(wr.get_center().x / maxf(1.0, card.size.x), 0.0, 1.0)
		var lw := SpecSkullFx.Swarm._flash(fmod(swarm.t - acr * 0.55 + 30.0, 1.5)) * st
		lw = maxf(lw, scared * 0.6)
		l.self_modulate = (_words0[l] as Color).lerp(Color(1.0, 1.0, 0.7), minf(1.0, lw * 1.6))
		if lw > 0.03: lights.append(Vector4(wr.get_center().x, wr.get_center().y, -maxf(20.0, wr.size.x * 0.7), lw * 1.4))
	# (a soft chime on each beat while they are in step)
	var beat := int(floor((swarm.t + 30.0) / 1.5))
	if beat != _beat:
		_beat = beat
		if st > 0.5 and view.is_visible_in_tree(): Sfx.play("ff_chime")
	if is_instance_valid(_crickets):
		var want := -34.0 if view.is_visible_in_tree() and card.scale.is_equal_approx(Vector2.ONE) else -80.0
		_crickets.volume_db = move_toward(_crickets.volume_db, want, get_process_delta_time() * 30.0)
	for o: Dictionary in _out:
		var fb: SpecButterfly.Fly = o.fb
		if not is_instance_valid(fb): continue
		var cp := _lamp_cp(fb)
		var b := maxf(swarm.level(o.ff, clampf(cp.x / maxf(1.0, card.size.x), 0.0, 1.0)), scared)
		o.b = b
		var acr := clampf(cp.x / maxf(1.0, card.size.x), 0.0, 1.0)
		fb.vel.y += swarm.j_push(o.ff, acr) * fb.size * get_process_delta_time()
		# (its tail lit, not blazing: at 7 it was a flat solid ball — the glow round it is the light layer's, ff_lamp)
		(o.lamp as StandardMaterial3D).emission_energy_multiplier = 0.25 + b * 2.6
		(o.halo as ShaderMaterial).set_shader_parameter("power", 0.05 + b * 2.2)
		if fb.visible and not bool(o.get("behind", false)) and int(o.stage) >= 1 and int(o.stage) <= 3:
			lights.append(Vector4(cp.x, cp.y, FF_REACH, 0.35 + b * 1.2))
	# (11.12) lights of another legend on the same card (a light snack: the chameleon's firefly on its tongue, the one
	# glowing inside it; a little light on the chameleon itself, so the night does not swallow it): card meta
	# "ff_extra" — x, y, reach (below 0: no lantern drawn), strength
	for l: Vector4 in card.get_meta("ff_extra", []):
		if lights.size() < 16: lights.append(l)
	# (the skull's own: the brightest few, their light on the card round the stone)
	var own := []
	for e: Dictionary in swarm.flies:
		var n := e.fly as SpecButterfly.Fly
		if not is_instance_valid(n) or not n.visible: continue
		var lv := swarm.level(e, clampf((n.pos.x - swarm.x0) / swarm.xs, 0.0, 1.0))
		own.append([maxf(lv, scared), _proj(n.global_position)])
	own.sort_custom(func(a: Array, z: Array) -> bool: return float(a[0]) > float(z[0]))
	for i in mini(4, own.size()):
		if lights.size() >= 16: break
		var q: Vector2 = own[i][1]
		lights.append(Vector4(q.x, q.y, -FF_REACH * 0.8, 0.08 + float(own[i][0]) * 0.6))
	var la: Array[Vector4] = []
	for l: Vector4 in lights: la.append(Vector4(l.x, l.y, l.z, l.w * (night_k if summer else 1.0)))
	if la.size() > 16: la.resize(16)
	while la.size() < 16: la.append(Vector4.ZERO)
	var shown := view.is_visible_in_tree() and card.scale.is_equal_approx(Vector2.ONE) and (not summer or night_k > 0.01)
	for r: ColorRect in [_night, _glow]:
		r.position = -position
		r.size = card.size
		r.visible = shown
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", card.size)
		m.set_shader_parameter("lights", la)
		m.set_shader_parameter("nl", lights.size())
		m.set_shader_parameter("ff_col", FF_COL)
	var to_card := card.get_global_transform().affine_inverse()
	var vr: Rect2 = to_card * view.get_global_transform() * Rect2(Vector2.ZERO, view.size)
	var ig: Rect2 = to_card * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	# (10.12: the stone's window runs on under the panel's top, and the window's night is lighter — a light strip stood
	# over the panel; the window's zone stops at the panel)
	var wy := minf(vr.end.y, ig.position.y) - vr.position.y
	(_night.material as ShaderMaterial).set_shader_parameter("win", Vector4(vr.position.x, vr.position.y, vr.size.x, wy))
	# (14.12: a light snack was too dark — the chameleon's colours lost in it: its night is a dusk, over twice as light)
	# (15.12) and a swamp night as light: over the lurker's dark water the full night left the panel near black
	var snack := is_instance_valid(find) and String(find.get_meta("pair", "")) in ["snack", "swamp"]
	(_night.material as ShaderMaterial).set_shader_parameter("dark", NIGHT * (night_k if summer else 1.0) * (SNACK_NIGHT if snack else 1.0))
	(_night.material as ShaderMaterial).set_shader_parameter("win_dark", 0.3 * (SNACK_NIGHT if snack else 1.0))
	_shadow.position = ig.position - position
	_shadow.size = ig.size
	_shadow.visible = shown and lights.size() > 0
	_bbc.visible = _shadow.visible
	var sm := _shadow.material as ShaderMaterial
	sm.set_shader_parameter("org", ig.position)
	sm.set_shader_parameter("area", ig.size)
	sm.set_shader_parameter("lights", la)
	sm.set_shader_parameter("nl", lights.size())


# ------------------------------------------------------------------ a summer night (11.12)
## A pair of legends (SpecLegend.PAIRS "summer": a cloud of butterflies and a swarm of fireflies on one find): they take
## turns. By day the butterflies fly and come out onto the card, the fireflies are dark beetles sitting it out; at dusk
## the butterflies settle on the stone and fold their wings, the night comes down over the card and the fireflies wake;
## at dawn the other way round. One clock, the fireflies' card's (card meta "summer_k")
const SUMMER := [13.0, 3.5, 13.0, 3.5]   # day, dusk, night, dawn (s)
static var test_summer := -1.0           # a test key (-- summer_at=S): the round starting S s in
var summer := false
var night_k := 0.0
var stone_flock: Node
var _sum_t := 0.0

func _summer(dt: float) -> void:
	if fire:
		if _sum_t == 0.0 and test_summer >= 0.0: _sum_t = test_summer
		_sum_t += dt
		var round_t := 0.0
		for d: float in SUMMER: round_t += d
		var u := fmod(_sum_t, round_t)
		var a: float = SUMMER[0]
		var b: float = a + float(SUMMER[1])
		var c: float = b + float(SUMMER[2])
		night_k = smoothstep(a, b, u) * (1.0 - smoothstep(c, round_t, u))
		card.set_meta("summer_k", night_k)
		if is_instance_valid(swarm): swarm.day_k = night_k
		if is_instance_valid(stone_flock): (stone_flock as SpecSkullFx.Flock).hold = night_k > 0.3
	else:
		night_k = float(card.get_meta("summer_k", 0.0))
