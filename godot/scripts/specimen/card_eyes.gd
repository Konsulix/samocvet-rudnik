class_name CardEyes
extends Control
## (11.12) The watching eyes (SpecSkullFx._watching) and their card: the card grows eyes. Decided with the user: many
## restless eyes, as the Kraken's on the board — uneasy, a little creepy; a shader; sounds; the whisper and the great
## eye. Tried first: lone eyes in the card's free places («stuck on, a scattered mess»), then clusters packed over it
## («still stickers»: they lay on the card, its own light and material not theirs). Now — by the reference the user
## chose (art/card_eyes_ref: the frame grown through with eyes, the slate cracked):
##  - the card's frame breaks out in flesh, in two to four places (its corners, a stretch of a side), growing before
##    your eyes: dark red, wet, veined; round it the card's own brass is torn and curled up into a lip; from it cracks
##    run over the panel's slate (shaders/card_eyes_flesh.gdshader, over a copy of the card; where the flesh is —
##    a small mask drawn here);
##  - in the flesh, eyes packed close: great ones on the frame where it began, smaller and smaller out along it; each a
##    round wet ball in its pit, lids of the flesh (shaders/card_eyes.gdshader, an eye a quad of a MultiMesh); the
##    skull's own kind of eye;
##  - each restless its own way; a cluster blinks in a wave now and then; now and then all of them freeze and stare at
##    you. A finger: they follow it; touch a cluster — it blinks away from the finger. Reach for Sell: all of them
##    turn on the button and narrow. A whisper: a word of the panel is something else for a blink;
##  - leave the card be (15 s): the eyes shut, the card darkens, and out of the greatest cluster one great eye swells
##    open, looks about, stares at you, and sinks back.

const CAP := 240                 # instances in the MultiMesh
const QUAD := 2.7                # the eye's quad, in its radii (shaders/card_eyes.gdshader)
const MPT := 3.0                 # the flesh mask: points a texel
const FLESH := 1.8               # the flesh round an eye: its radii
const PAD := 20.0                # the flesh's rect past the card's edge
const WHISPERS := ["It sees you", "Don't", "Look closer", "Stay", "Not yet", "Behind you", "Closer"]
const WHISPERS_OF := {human = ["Mine", "Who are you"], bird = ["Nevermore"], beast = ["Hungry", "Run"]}
const IDLE_GREAT := 15.0
const GREAT_P := 0.12             # the chance, each time
var _great_done := false

static var admin_great := false   # (admin) the great eye on every card opened, 5 s in — it is rare in play
static var test_great := 0.0     # test key (-- eyes_great=S): the great eye after S s, whatever
static var test_sell := 0.0      # test key (-- eyes_sell=S): Sell held from S s, for 3 s
static var test_fast := false    # test key (-- eyes_fast): every cluster grown at once

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var look_d: Dictionary
var _mmi: MultiMeshInstance2D
var _mm: MultiMesh
var _dark: ColorRect
var _flesh: ColorRect           # (its material is the flesh layers')
var _hosts: Array = []           # [holder, flesh rect, its back-buffer copy]
var _great_rect: ColorRect
var _mm_top: MultiMesh          # the great eye: over everything, the darkness too
var _mask_img: Image
var _mask_tex: ImageTexture
var _mask_dirty := true
var _mask_at := 0.0
var _clusters: Array = []        # {c, len, start, eyes (indices, from where it began out), shown, next, wave_at}
var _eyes: Array = []            # of Dictionary
var _age := 0.0
var _stare_at := 0.0
var _stare_until := -1.0
var _finger := Vector2(-1, -1)
var _finger_t := -10.0
var _sell: Button
var _sell_on := false
var _idle := 0.0
var _great := {}
var _great_cool := 0.0
var _whisper_at := 0.0
var _whispers: Array = []      # [{label, was, said, t, len}] — the words now whispering
var _whisper_snd := 0.0
var _agit := 0.0                 # 0..1: reaching for Sell — whispers crowding, the eyes frantic
var _whisper_next := 0.0
var _sell_tgt := Vector2(-2, -2)
var _pulse_t := 0.0
var _card_sz := Vector2.ZERO
var _open_snd := 0.0
var _crack := 0.0
var _segs: Array = []           # [a, b, at (s), width]
var _rng := RandomNumberGenerator.new()

## p: the built find; only one with the watching eyes
static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	# (the skull may stand under the find's root: its own node carries the mark, as Yaga's)
	var h: Node3D = p if p.has_meta("watching") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("watching"):
				h = n as Node3D
				break
	if h == null: return
	var ce := CardEyes.new()
	ce.card = card_
	ce.view = view_
	ce.info = info_
	ce.find = p
	ce.look_d = h.get_meta("watching")
	card_.add_child(ce)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	_rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("eyes_great="): test_great = float(ar.get_slice("=", 1))
		if ar == "eyes_fast": test_fast = true
		if ar.begins_with("eyes_sell="): test_sell = float(ar.get_slice("=", 1))
	if admin_great: test_great = 5.0
	_stare_at = _rng.randf_range(10.0, 14.0)
	_whisper_at = _rng.randf_range(12.0, 18.0)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	# the great eye: the card read under it and torn open (over everything)
	var gb := BackBufferCopy.new()
	gb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(gb)
	_great_rect = ColorRect.new()
	_great_rect.color = Color.WHITE
	_great_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_great_rect.material = ShaderMaterial.new()
	(_great_rect.material as ShaderMaterial).shader = preload("res://shaders/card_eyes_great.gdshader")
	_great_rect.visible = false
	add_child(_great_rect)
	_flesh = ColorRect.new()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/card_eyes_flesh.gdshader")
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _quad()
	_mm.instance_count = CAP
	_mm.visible_instance_count = 0
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_eyes.gdshader")
	var c: Color = look_d.get("col", Color(1, 0.3, 0.1))
	m.set_shader_parameter("iris", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("glow", float(look_d.get("glow", 1.0)))
	m.set_shader_parameter("pupil", {"slit": 0, "round": 1, "bar": 2}.get(String(look_d.get("pupil", "slit")), 0))
	m.set_shader_parameter("bird", 1 if look_d.get("bird", false) else 0)
	fm.set_shader_parameter("glow_col", Vector3(c.r, c.g, c.b) * (0.3 if look_d.get("bird", false) else 1.0))
	_flesh.material = fm
	# (11.12, the user: «work on the layers» — in the reference the eyes are under the card's interface: its name, the
	# ✕, the panel's words and buttons lie over them. The same flesh and eyes, drawn three times, each under what is
	# over it: over the card's frame, under its window and panel; over the stone's picture, under its name and ✕; over
	# the panel's slate, under its words and buttons — each clipped by its own host)
	var at := (view as SpecView)._img.get_index() + 1 if view is SpecView else 1
	# (over the shade under the name, too: under it the eyes there were dimmed in a dark band — the user)
	for k in range(at, view.get_child_count()):
		var ch := view.get_child(k)
		if ch is TextureRect and (ch as TextureRect).texture is GradientTexture2D:
			at = k + 1
			break
	_host(card, 0, fm, m)
	_host(view, at, fm, m)
	_host(info, 1, fm, m)
	_mm_top = MultiMesh.new()
	_mm_top.transform_format = MultiMesh.TRANSFORM_2D
	_mm_top.use_colors = true
	_mm_top.use_custom_data = true
	_mm_top.mesh = _mm.mesh
	_mm_top.instance_count = 1
	_mm_top.visible_instance_count = 0
	var top := MultiMeshInstance2D.new()
	top.multimesh = _mm_top
	top.material = m
	add_child(top)
	tree_exiting.connect(func() -> void:
		_unwhisper()
		if is_instance_valid(_sell): _sell.rotation = 0.0)
	# (the clusters are planned once the card is laid out)
	get_tree().create_timer(0.3).timeout.connect(_plan)

## one copy of the flesh and the eyes under a host's own children from `at` on (a holder it may lay out; its place set
## to the card's own each frame)
func _host(host: Control, at: int, fm: ShaderMaterial, m: ShaderMaterial) -> void:
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hold)
	host.move_child(hold, mini(at, host.get_child_count() - 1))
	# the flesh reads the card under it
	var bb := BackBufferCopy.new()
	bb.copy_mode = BackBufferCopy.COPY_MODE_RECT
	hold.add_child(bb)
	var fr := ColorRect.new()
	fr.color = Color.WHITE
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.material = fm
	hold.add_child(fr)
	var mi := MultiMeshInstance2D.new()
	mi.multimesh = _mm
	mi.material = m
	hold.add_child(mi)
	_hosts.append([hold, fr, bb])
	if host is Container:
		(host as Container).sort_children.connect(_place_hosts)
	tree_exiting.connect(func() -> void: if is_instance_valid(hold): hold.queue_free())

## each copy's holder laid over the card itself. (12.12, the user: hovering Sell, the layers jumped — a cluster of the
## frame's showed on the panel, another slid under the frame.) The panel is a container: each time its words changed
## (Sell anyway, the whispers) it laid its children out anew, the holder too, at its own slot, and that frame was drawn
## so; so the holder is put back as soon as the container has laid out, not only each frame
func _place_hosts() -> void:
	if not is_instance_valid(card): return
	for h: Array in _hosts:
		var hold: Control = h[0]
		if not is_instance_valid(hold): continue
		hold.position = ((hold.get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
		hold.size = card.size
		var fr := h[1] as ColorRect
		fr.position = -Vector2(PAD, PAD)
		fr.size = card.size + Vector2(PAD, PAD) * 2.0
		# the flesh reads only the card under it, not the whole screen (three copies a frame)
		(h[2] as BackBufferCopy).rect = Rect2(fr.position, fr.size)

## a unit quad, its UVs the 2D way up (a QuadMesh is y-up: the eye came out upside down)
func _quad() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var h := QUAD * 0.5
	a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return am

func _kind() -> String:
	if look_d.get("bird", false): return "bird"
	return "human" if float(look_d.get("glow", 0.0)) > 2.0 else "beast"

func _to_card(global: Vector2) -> Vector2:
	return card.get_global_transform().affine_inverse() * global

func _rect_of(c: Control) -> Rect2:
	return card.get_global_transform().affine_inverse() * c.get_global_transform() * Rect2(Vector2.ZERO, c.size)

# ---------------------------------------------------------------- the clusters

## two to four places of the frame — corners, a stretch of a side — each to break out in flesh and eyes
func _plan() -> void:
	if not is_instance_valid(card) or not is_instance_valid(view) or not is_instance_valid(info): return
	var W := card.size.x
	var H := card.size.y
	var ig := _rect_of(info)
	var win := _rect_of(view)
	# (the close cross stays clear: the card must still shut)
	var keep_out := []
	for b in card.find_children("*", "Button", true, false):
		if not info.is_ancestor_of(b): keep_out.append(_rect_of(b as Control).grow(4.0))
	# (and the bookmarks hanging from the panel's corners: over a cluster they looked stuck on — the user)
	for rb in card.find_children("*", "RecordRibbon", true, false):
		var rr := rb as RecordRibbon
		keep_out.append((card.get_global_transform().affine_inverse() * rr.get_global_transform() * rr._hang()).grow(6.0))
	# (as the reference: in the frame's corners, and where the window meets the panel — the frame's own joints)
	var corners := [Vector2(10, 10), Vector2(W - 10, 10), Vector2(10, H - 10), Vector2(W - 10, H - 10)]
	var joints := [Vector2(6, ig.position.y), Vector2(W - 6, ig.position.y)]
	corners.shuffle()
	joints.shuffle()
	var spots := [corners[0], corners[1], joints[0]]
	if _rng.randf() < 0.6: spots.append(corners[2])
	if _rng.randf() < 0.3: spots.append(joints[1])
	var t0 := 0.6
	for sp: Vector2 in spots:
		var cl := {c = sp, len = _rng.randf_range(85.0, 135.0), big = _rng.randf_range(26.0, 36.0), start = 0.0 if test_fast else t0,
			eyes = [], shown = 0, next = 0.0, wave_at = _rng.randf_range(5.0, 10.0)}
		t0 += _rng.randf_range(1.2, 2.6)
		_pack(cl, W, H, keep_out)
		_clusters.append(cl)
	_crack_plan(ig)
	var mw := int(ceil((W + 2.0 * PAD) / MPT))
	var mh := int(ceil((H + 2.0 * PAD) / MPT))
	_mask_img = Image.create(mw, mh, true, Image.FORMAT_L8)
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	(_flesh.material as ShaderMaterial).set_shader_parameter("mask", _mask_tex)

## the cracks over the panel's slate: from each cluster that reaches the panel, two or three breaks running in over
## it — jagged, wide where they start, a branch now and then; each piece opens when the flesh near it has grown
func _crack_plan(ig: Rect2) -> void:
	# (over the slate above the buttons: cracks over a button read as black scratches on it)
	var low := ig.end.y
	for b in info.find_children("*", "Button", true, false):
		low = minf(low, _rect_of(b as Control).position.y - 4.0)
	ig = Rect2(ig.position, Vector2(ig.size.x, maxf(20.0, low - ig.position.y)))
	for cl: Dictionary in _clusters:
		var c: Vector2 = cl.c
		var near := Vector2(clampf(c.x, ig.position.x + 4.0, ig.end.x - 4.0), clampf(c.y, ig.position.y + 4.0, ig.end.y - 4.0))
		if near.distance_to(c) > 70.0: continue
		var n := _rng.randi_range(2, 3)
		for k in n:
			var to_mid := (ig.get_center() - near).normalized().rotated(_rng.randf_range(-0.9, 0.9))
			var a := near + to_mid * _rng.randf_range(10.0, 30.0)
			var w := _rng.randf_range(3.2, 4.6)
			var at := float(cl.start) + 1.2 + k * 0.5
			var dir := to_mid
			for j in _rng.randi_range(4, 7):
				dir = dir.rotated(_rng.randf_range(-0.6, 0.6))
				var b := a + dir * _rng.randf_range(16.0, 32.0)
				b = Vector2(clampf(b.x, ig.position.x + 3.0, ig.end.x - 3.0), clampf(b.y, ig.position.y + 3.0, ig.end.y - 3.0))
				_segs.append([a, b, at, w])
				# a branch, thinner
				if _rng.randf() < 0.3 and _segs.size() < 60:
					var bd := dir.rotated(_rng.randf_range(0.6, 1.1) * (1.0 if _rng.randf() < 0.5 else -1.0))
					var bb := b + bd * _rng.randf_range(12.0, 24.0)
					bb = Vector2(clampf(bb.x, ig.position.x + 3.0, ig.end.x - 3.0), clampf(bb.y, ig.position.y + 3.0, ig.end.y - 3.0))
					_segs.append([b, bb, at + 0.2, w * 0.55])
				at += 0.16
				w *= 0.82
				a = b
				if _segs.size() >= 64: return
	var sg := PackedVector4Array()
	var st := PackedVector2Array()
	for s: Array in _segs:
		sg.append(Vector4((s[0] as Vector2).x, (s[0] as Vector2).y, (s[1] as Vector2).x, (s[1] as Vector2).y))
		st.append(Vector2(float(s[2]), float(s[3])))
	while sg.size() < 64:
		sg.append(Vector4.ZERO)
		st.append(Vector2(1e6, 0.0))
	var fm := _flesh.material as ShaderMaterial
	fm.set_shader_parameter("seg", sg)
	fm.set_shader_parameter("segt", st)
	fm.set_shader_parameter("nseg", _segs.size())

## the card changed its size (its panel laid out anew: a button's word, a chip): what grew on its right and lower
## halves moves with those edges, so the clusters stay on the frame
func _resized(was: Vector2, now: Vector2) -> void:
	var d := now - was
	var mv := func(p: Vector2) -> Vector2:
		return p + Vector2(d.x if p.x > was.x * 0.5 else 0.0, d.y if p.y > was.y * 0.5 else 0.0)
	for e: Dictionary in _eyes: e.p = mv.call(e.p)
	for cl: Dictionary in _clusters: cl.c = mv.call(cl.c)
	if not _great.is_empty() and _great.has("eye"):
		_great.eye.to = mv.call(_great.eye.to)
	_mask_dirty = true
	if _mask_img != null:
		var mw := int(ceil((now.x + 2.0 * PAD) / MPT))
		var mh := int(ceil((now.y + 2.0 * PAD) / MPT))
		if mw != _mask_img.get_width() or mh != _mask_img.get_height():
			_mask_img = Image.create(mw, mh, true, Image.FORMAT_L8)
			_mask_tex = ImageTexture.create_from_image(_mask_img)
			for h: Array in _hosts:
				((h[1] as ColorRect).material as ShaderMaterial).set_shader_parameter("mask", _mask_tex)

## how far in from the card's edge
func _in(p: Vector2, W: float, H: float) -> float:
	return minf(minf(p.x, p.y), minf(W - p.x, H - p.y))

## the cluster packed: along the frame from where it begins, thick there and thinning out along it; each new eye as big
## as its place allows, up to the size it wants there — great ones on the frame where it began, smaller further on
func _pack(cl: Dictionary, W: float, H: float, keep_out: Array) -> void:
	var c: Vector2 = cl.c
	var L: float = cl.len
	var big: float = cl.big
	var mine := []
	for k in 3000:
		if _eyes.size() >= CAP - 2: break
		var p := c + Vector2(_rng.randf_range(-L, L), _rng.randf_range(-L, L))
		var d := p.distance_to(c) / L
		if d > 1.0: continue
		var din := _in(p, W, H)
		var band := lerpf(60.0, 10.0, d)
		if din < 3.0 or din > band: continue
		# (bigger on the frame line itself and where it began)
		var t := clampf(d * 1.05, 0.0, 1.0)
		var want := lerpf(big, 4.0, pow(t, 0.55)) * _rng.randf_range(0.85, 1.12)
		# (11.12, the user: in the reference the eyes come out past the frame only a little, and that holds the picture
		# together — an eye with its setting (1.31 of it) out past the card's edge by a few points at most)
		var r := minf(want, (din + 4.5) / 1.31)
		for ko: Rect2 in keep_out:
			if ko.grow(r).has_point(p): r = 0.0
		if r < 3.0: continue
		for e: Dictionary in _eyes:
			var gap := (e.p as Vector2).distance_to(p) / 1.05 - float(e.r) - 0.8
			if gap < r:
				r = gap
				if r < 3.0: break
		if r < 3.6 or r < want * 0.6: continue
		var e := {p = p, r = r, ang = _rng.randf_range(-0.4, 0.4), round = 1.0, d = d + _rng.randf_range(0.0, 0.06),
			open = 0.0, open_to = 0.0, wake = -1.0, look = Vector2.ZERO, look_to = Vector2.ZERO, next = 0.5, burst = 0,
			roll_until = -1.0, roll_a = 0.0, blink_at = 1000.0, blink_len = 0.2, squint = 0.0, squint_until = -1.0,
			flinch = 0.0, dil = 1.0, seed = _rng.randf(), shut_until = -1.0, grow = 0.0, sched = false}
		_eyes.append(e)
		mine.append(_eyes.size() - 1)
	mine.sort_custom(func(a: int, b: int) -> bool: return float(_eyes[a].d) < float(_eyes[b].d))
	cl.eyes = mine

## the flesh creeps out along the frame, an eye's place at a time, faster and faster; each eye opens a moment after its
## flesh is there
func _grow(dt: float) -> void:
	if not _great.is_empty(): return
	for cl: Dictionary in _clusters:
		if _age < float(cl.start) or int(cl.shown) >= (cl.eyes as Array).size(): continue
		cl.next = float(cl.next) - dt
		while float(cl.next) <= 0.0 and int(cl.shown) < (cl.eyes as Array).size():
			var e: Dictionary = _eyes[cl.eyes[cl.shown]]
			e.sched = true
			e.wake = _age + 0.45
			cl.shown = int(cl.shown) + 1
			cl.next = float(cl.next) + (0.0 if test_fast else maxf(0.035, 0.5 * pow(0.9, float(cl.shown))))

## a cluster blinks in a wave out from a point
func _wave(cl: Dictionary, from: Vector2, shut := 0.16) -> void:
	for i: int in cl.eyes:
		var e: Dictionary = _eyes[i]
		if float(e.open_to) <= 0.0: continue
		e.blink_at = _age + (e.p as Vector2).distance_to(from) / 160.0
		e.blink_len = shut

## where the flesh is: a disc round every eye there (and the great eye), drawn into the small mask
func _draw_mask() -> void:
	if _mask_img == null: return
	var w := _mask_img.get_width()
	var h := _mask_img.get_height()
	var data := PackedByteArray()
	data.resize(w * h)
	var discs := []
	for e: Dictionary in _eyes:
		if float(e.grow) > 0.0: discs.append([e.p, float(e.r) * FLESH * float(e.grow)])
	for dsc: Array in discs:
		var c: Vector2 = ((dsc[0] as Vector2) + Vector2(PAD, PAD)) / MPT
		var rr: float = float(dsc[1]) / MPT
		var x0 := maxi(0, int(c.x - rr - 1.0))
		var x1 := mini(w - 1, int(c.x + rr + 1.0))
		var y0 := maxi(0, int(c.y - rr - 1.0))
		var y1 := mini(h - 1, int(c.y + rr + 1.0))
		for y in range(y0, y1 + 1):
			var dy := (float(y) + 0.5 - c.y)
			for x in range(x0, x1 + 1):
				var dx := (float(x) + 0.5 - c.x)
				var v := clampf((rr - sqrt(dx * dx + dy * dy)) / 2.5 + 0.5, 0.0, 1.0)
				if v <= 0.0: continue
				var i := y * w + x
				var nv := int(v * 255.0)
				if nv > data[i]: data[i] = nv
	_mask_img = Image.create_from_data(w, h, false, Image.FORMAT_L8, data)
	_mask_img.generate_mipmaps()
	_mask_tex.update(_mask_img)

# ---------------------------------------------------------------- touch

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(card): return
	var pos := Vector2(-1, -1)
	var press := false
	if ev is InputEventScreenTouch:
		pos = (ev as InputEventScreenTouch).position
		press = (ev as InputEventScreenTouch).pressed
		if not press: _finger_t = _age - 0.6
	elif ev is InputEventScreenDrag:
		pos = (ev as InputEventScreenDrag).position
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT: return
		pos = mb.position
		press = mb.pressed
	elif ev is InputEventMouseMotion:
		pos = (ev as InputEventMouseMotion).position
	if pos.x < 0.0: return
	_idle = 0.0
	var cp := _to_card(get_viewport().get_canvas_transform().affine_inverse() * pos)
	if not Rect2(Vector2.ZERO, card.size).has_point(cp): return
	_finger = cp
	_finger_t = _age
	# touched a cluster: it blinks away from the finger in a wave, and the eyes under it flinch shut a while
	if press and not _great.is_empty():
		_great_touch(cp)
		return
	if press and _great.is_empty():
		for cl: Dictionary in _clusters:
			var hit := false
			for i: int in cl.eyes:
				var e: Dictionary = _eyes[i]
				if float(e.open_to) > 0.0 and (e.p as Vector2).distance_to(cp) < float(e.r) + 14.0:
					e.shut_until = _age + 1.4
					e.flinch = 1.0
					hit = true
			if hit:
				_wave(cl, cp, 0.3)
				Sfx.play("eye_shut")
				Sfx.buzz(14)
				break

func _sell_button() -> Button:
	if is_instance_valid(_sell): return _sell
	for b in info.find_children("*", "Button", true, false):
		var bt := b as Button
		if bt.text.begins_with("Sell"):
			_sell = bt
			bt.button_down.connect(func() -> void:
				_sell_on = true
				# (pressed: all at once — a gasp)
				_agit = maxf(_agit, 0.7)
				Sfx.buzz(20))
			bt.button_up.connect(func() -> void: _sell_on = false)
			bt.mouse_entered.connect(func() -> void: _sell_on = true)
			bt.mouse_exited.connect(func() -> void: _sell_on = false)
			return bt
	return null

# ---------------------------------------------------------------- the whisper

func _whisper_now(force := "") -> void:
	var labels := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.length() < 3 or l.get_parent() is Button: continue
		# (not one already whispering)
		var busy := false
		for w0: Dictionary in _whispers:
			if is_same(w0.label, l): busy = true
		if not busy: labels.append(l)
	if labels.is_empty(): return
	var l: Label = labels[_rng.randi() % labels.size()]
	var pool: Array = WHISPERS + (WHISPERS_OF.get(_kind(), []) as Array)
	var w: String = pool[_rng.randi() % pool.size()]
	if l.text.replace(",", "").replace(".", "").is_valid_int() and _rng.randf() < 0.5: w = "Do not sell me"
	if _agit > 0.4 and _rng.randf() < 0.35: w = ["DON'T", "NO", "Mine", "Stay", "Do not sell me"][_rng.randi() % 5]
	if force != "": w = force
	# (a word that fits the label: a longer one widened it, the panel was laid out anew and the card's size jumped —
	# its eyes with it; the shortest ones as the last resort)
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if font and font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > l.size.x * 1.05:
		var fits := pool.filter(func(x: String) -> bool: return font.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= l.size.x * 1.05)
		fits.append_array(["NO", "Stay"].filter(func(x: String) -> bool: return font.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= l.size.x * 1.05))
		if fits.is_empty(): return
		w = fits[_rng.randi() % fits.size()]
	# (its own colour kept: a gene's amber label came back white)
	var had := l.has_theme_color_override("font_color")
	_whispers.append({label = l, was = l.text, said = w, t = 0.0, len = 1.1 + _agit * 0.8, had = had,
		col = l.get_theme_color("font_color") if had else Color.WHITE, min = l.custom_minimum_size, clip = l.clip_text})
	# (and it keeps its size whatever it says)
	l.custom_minimum_size = l.size
	l.clip_text = true
	# (11.12, the user: the storm's sounds were unpleasant — a clip on every word; now a soft one, seldom)
	if _age - _whisper_snd > (0.9 if _agit > 0.2 else 0.18):
		_whisper_snd = _age
		Sfx.play("eye_whisper" if _agit < 0.2 else "eye_murmur")
	# all of them glance at it (not while they watch the Sell)
	if _agit < 0.3:
		var at := _rect_of(l).get_center()
		for e: Dictionary in _eyes: _aim(e, at, true)

func _unwhisper() -> void:
	for wd: Dictionary in _whispers:
		var l: Label = wd.label
		if is_instance_valid(l): _restore(l, wd)
	_whispers = []

## the label's own colour back
func _recolour(l: Label, wd: Dictionary) -> void:
	if wd.had: l.add_theme_color_override("font_color", wd.col)
	else: l.remove_theme_color_override("font_color")

## the label as it was, all of it
func _restore(l: Label, wd: Dictionary) -> void:
	if l.text == wd.said: l.text = wd.was
	_recolour(l, wd)
	l.clip_text = wd.clip
	l.custom_minimum_size = wd.min

func _whisper_tick(dt: float) -> void:
	for wd: Dictionary in _whispers.duplicate():
		var l: Label = wd.label
		if not is_instance_valid(l):
			_whispers.erase(wd)
			continue
		wd.t = float(wd.t) + dt
		var tt: float = wd.t
		var len_t: float = wd.len
		# it flickers in and out, three times, then holds a moment and is gone
		var on := tt < len_t and (tt > len_t - 0.5 or fmod(tt, 0.16) < 0.09)
		if on:
			if l.text == wd.was: l.text = wd.said
			l.add_theme_color_override("font_color", Color(0.85, 0.2, 0.15))
		else:
			if l.text == wd.said: l.text = wd.was
			_recolour(l, wd)
		if tt > len_t:
			_restore(l, wd)
			_whispers.erase(wd)

# ---------------------------------------------------------------- living

## look at a point of the card from this eye
func _aim(e: Dictionary, at: Vector2, now := false) -> void:
	var d := (at - (e.p as Vector2)).rotated(-float(e.ang))
	e.look_to = (d / (d.length() + 60.0) * 1.6).limit_length(1.0)
	if now: e.next = _age + _rng.randf_range(0.6, 1.0)

func _restless(e: Dictionary, dt: float) -> void:
	if _age >= float(e.roll_until) and _age >= float(e.next):
		var pick := _rng.randf()
		if int(e.burst) > 0:
			e.burst = int(e.burst) - 1
			e.next = _age + _rng.randf_range(0.07, 0.16)
		elif pick < 0.1:
			e.roll_until = _age + _rng.randf_range(0.7, 1.3)
			e.roll_a = _rng.randf() * TAU
			e.next = e.roll_until
		elif pick < 0.4:
			e.burst = _rng.randi_range(2, 4)
			e.next = _age + 0.1
		else:
			e.next = _age + _rng.randf_range(0.25, 1.6)
		e.look_to = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).limit_length(1.0)
	if _age < float(e.roll_until):
		e.roll_a = float(e.roll_a) + dt * 9.0
		e.look_to = Vector2.from_angle(float(e.roll_a))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(find) or not is_instance_valid(card):
		queue_free()
		return
	if not view.is_visible_in_tree(): return
	# over the whole card (as the heart's vessels: a child of the card, laid out inside its padding)
	position = ((get_parent() as Control).get_global_transform().affine_inverse() * card.get_global_transform()).origin
	if _card_sz != Vector2.ZERO and card.size != _card_sz: _resized(_card_sz, card.size)
	_card_sz = card.size
	size = card.size
	_dark.size = card.size
	_place_hosts()
	_age += dt
	_idle += dt
	_great_cool = maxf(0.0, _great_cool - dt)
	_sell_button()
	_grow(dt)
	# all at once: freeze, stare at you
	if _great.is_empty() and _age >= _stare_at:
		_stare_until = _age + _rng.randf_range(1.6, 2.4)
		_stare_at = _stare_until + _rng.randf_range(9.0, 15.0)
		Sfx.play("eye_stare")
		Sfx.buzz(10)
	var staring := _age < _stare_until
	# a cluster blinks in a wave out from where it began, now and then
	for cl: Dictionary in _clusters:
		if _great.is_empty() and _age >= float(cl.wave_at) and int(cl.shown) > 3:
			cl.wave_at = _age + _rng.randf_range(5.0, 11.0)
			if not staring: _wave(cl, cl.c)
	# reaching for Sell (11.12, the user: it must work them up — more words whispering, the eyes wilder): it climbs
	# while the button is held or hovered, and dies down slowly after
	if test_sell > 0.0 and _age >= test_sell: _sell_on = _age < test_sell + 3.0
	_agit = move_toward(_agit, 1.0 if _sell_on else 0.0, dt * (1.6 if _sell_on else 0.35))
	# the whisper; worked up, they crowd in — another word every fraction of a second
	if _great.is_empty() and _age >= _whisper_at:
		_whisper_now()
		_whisper_at = _age + _rng.randf_range(16.0, 28.0)
	if _agit > 0.2 and _age >= _whisper_next:
		_whisper_now()
		_whisper_next = _age + lerpf(0.55, 0.12, _agit)
	_whisper_tick(dt)
	# left alone long enough: the great eye — seldom (11.12, the user: every time, and the achievement was too easy): each
	# time the card is left be IDLE_GREAT s, a GREAT_P chance, and once at most a card's opening
	if test_great > 0.0 and _age >= test_great and _great.is_empty():
		test_great = 0.0
		_great = {t = 0.0}
	elif _great.is_empty() and not _great_done and not _clusters.is_empty() and _idle >= IDLE_GREAT:
		_idle = 0.0
		if _rng.randf() < GREAT_P:
			_great_done = true
			_great = {t = 0.0}
	var finger := _age - _finger_t < 0.8
	var sell := _sell_on and is_instance_valid(_sell)
	var sell_at := _rect_of(_sell).get_center() if sell else Vector2.ZERO
	if sell: _sell_tgt = sell_at
	if sell:
		_sell.pivot_offset = _sell.size / 2.0
		_sell.rotation = sin(_age * 47.0) * (0.012 + 0.02 * _agit)
	elif is_instance_valid(_sell) and _sell.rotation != 0.0:
		_sell.rotation = 0.0
	var dark := 0.0
	if not _great.is_empty(): dark = _great_tick(dt)
	_dark.color = Color(0, 0, 0, 0)
	_great_send(dark)
	var grown := 0
	for e: Dictionary in _eyes:
		if not e.sched: continue
		grown += 1
		# the flesh swells out first, then the eye opens in it
		var g0: float = e.grow
		e.grow = move_toward(float(e.grow), 1.0, dt * 2.6)
		if float(e.grow) != g0: _mask_dirty = true
		if float(e.open_to) <= 0.0 and _age >= float(e.wake):
			e.open_to = 1.0
			e.blink_at = _age + _rng.randf_range(1.5, 5.0)
			if _age - _open_snd > 0.22:
				_open_snd = _age
				Sfx.play("eye_open")
		var dist := 0.0
		if staring:
			e.look_to = Vector2.ZERO
			e.dil = lerpf(float(e.dil), 1.6, 1.0 - exp(-dt * 10.0))
		elif sell or _agit > 0.15:
			# frantic: darting about the button, the pupils pulsing, the lids twitching
			if _age >= float(e.next):
				e.next = _age + lerpf(0.4, 0.06, _agit) * _rng.randf_range(0.6, 1.4)
				var tgt := sell_at if sell else (_sell_tgt if _sell_tgt.x > -1.0 else e.p as Vector2)
				_aim(e, tgt + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 60.0 * _agit)
				e.dil = _rng.randf_range(0.5, 1.7) if _agit > 0.5 else 0.7
				if _rng.randf() < 0.12 * _agit: e.blink_at = _age
			e.squint = lerpf(float(e.squint), 0.45 + 0.35 * sin(_age * 23.0 + float(e.seed) * 40.0) * _agit, 1.0 - exp(-dt * 12.0))
			e.shake = _agit
		elif finger:
			dist = (e.p as Vector2).distance_to(_finger)
			_aim(e, _finger)
			e.dil = lerpf(float(e.dil), 0.8, 1.0 - exp(-dt * 6.0))
		else:
			_restless(e, dt)
			e.dil = lerpf(float(e.dil), 1.0, 1.0 - exp(-dt * 3.0))
			if _age >= float(e.squint_until) + 3.0 and _rng.randf() < dt * 0.08:
				e.squint_until = _age + _rng.randf_range(0.6, 1.4)
		if not sell:
			e.squint = lerpf(float(e.squint), 0.55 if _age < float(e.squint_until) else 0.0, 1.0 - exp(-dt * 8.0))
		var spd := 28.0 if not finger else 30.0 / (1.0 + dist / 90.0)
		if _agit > 0.15: spd = 45.0
		e.look = (e.look as Vector2).lerp(e.look_to, 1.0 - exp(-dt * spd))
		# the lids: opening wet, a blink now and then, a wave, shut a while when touched
		var to: float = e.open_to
		var bl: float = e.blink_len
		if float(e.open_to) > 0.0 and _age >= float(e.blink_at) + bl:
			e.blink_at = _age + (0.25 if _rng.randf() < 0.15 else _rng.randf_range(2.5, 8.0))
			e.blink_len = 0.2
			bl = 0.2
		var b := _age - float(e.blink_at)
		if not staring and b >= 0.0 and b < bl: to = minf(to, absf(b - bl * 0.5) / (bl * 0.5))
		if _age < float(e.shut_until): to = 0.0
		var rate := 2.5 if float(e.open) < to else 22.0
		e.open = move_toward(float(e.open), to, dt * rate)
		e.flinch = maxf(0.0, float(e.flinch) - dt * 1.5)
	# the cracks run out over the slate as the flesh spreads
	_crack = move_toward(_crack, clampf(float(grown) / 60.0, 0.0, 1.0) * (1.4 if not _great.is_empty() else 1.0), dt * 0.25)
	if _mask_dirty and _age - _mask_at > 0.06:
		_mask_dirty = false
		_mask_at = _age
		_draw_mask()
	var fm := _flesh.material as ShaderMaterial
	var ig := _rect_of(info)
	fm.set_shader_parameter("card", card.size)
	fm.set_shader_parameter("pad", PAD)
	fm.set_shader_parameter("panel", Vector4(ig.position.x, ig.position.y, ig.end.x, ig.end.y))
	fm.set_shader_parameter("t", _age)
	_pulse_t += dt * (1.3 + 6.0 * _agit)
	fm.set_shader_parameter("pulse", sin(_pulse_t) * (1.0 + 1.5 * _agit))
	fm.set_shader_parameter("pt_px", card.get_global_transform_with_canvas().get_scale().x)
	_send()

## the great eye (11.12, the user: the swelling eye was dull — the card itself is its lids; and a staring contest, an
## achievement): the clusters shut, the card darkens; a red crack runs across it where the window meets the panel; the
## card splits along it — the window goes up as an upper lid, the panel down as a lower one — and in the gap one great
## eye, milky, then sharp, finds you. Then it stares: touch the screen and you lose (it narrows: «Weak»); poke its
## pupil and it recoils bleeding, every eye on the card screwing shut; hold out (STARE s) and it blinks first — you won
## (Awards «stared_down»). Then the lids close, the crack seals, the clusters open again. Returns how dark the card is.
const STARE := 8.0
func _great_tick(dt: float) -> float:
	var g := _great
	g.t = float(g.t) + dt
	var tt: float = g.t
	if not g.has("phase"):
		g.phase = "come"
		g.crack = 0.0
		g.open = 0.0
		g.focus = 0.0
		g.look = Vector2(0.6, -0.3)
		g.dil = 1.0
		g.strain = 0.0
		g.flinch = 0.0
		for e: Dictionary in _eyes:
			e.shut_until = _age + 1000.0
	var dark := 0.0
	match String(g.phase):
		"come":
			dark = clampf(tt / 1.0, 0.0, 1.0) * 0.55
			# the crack runs across from the left
			if tt > 1.0:
				if not g.has("cracked"):
					g.cracked = true
					Sfx.play("eye_crack")
					Sfx.buzz(30)
				g.crack = clampf((tt - 1.0) / 0.5, 0.0, 1.0)
			# and it parts: heavy, slow, then all at once
			if tt > 1.7:
				if not g.has("parted"):
					g.parted = true
					Sfx.play("eye_great")
					Sfx.buzz(45)
				var k := clampf((tt - 1.7) / 1.3, 0.0, 1.0)
				g.open = k * k * (3.0 - 2.0 * k)
			# milky, unseeing; it rolls about, then finds you
			if tt > 3.0:
				g.focus = clampf((tt - 3.0) / 0.9, 0.0, 1.0)
			g.look = (g.look as Vector2).lerp(Vector2(sin(tt * 1.7) * 0.7, cos(tt * 1.1) * 0.4) if tt < 3.4 else Vector2.ZERO, 1.0 - exp(-dt * 5.0))
			if tt > 4.0:
				g.phase = "stare"
				g.t0 = tt
				g.dil = 0.45
				Sfx.play("eye_stare")
		"stare":
			dark = 0.55
			var u := tt - float(g.t0)
			g.strain = clampf(u / STARE, 0.0, 1.0)
			# (it snaps tight as it finds you, then slowly opens wide as the stare goes on; and breathes)
			g.dil = lerpf(float(g.dil), lerpf(1.0, 1.6, g.strain) * (1.0 + 0.05 * sin(_age * 2.3)), 1.0 - exp(-dt * 1.2))
			g.look = (g.look as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-dt * 8.0))
			# the clusters stir as the stare goes on
			_agit = maxf(_agit, g.strain * 0.6)
			if u >= STARE:
				# it blinks first
				g.phase = "won"
				g.t0 = tt
				Awards.once("stared_down")
				Sfx.play("eye_shut")
				Sfx.buzz(30)
		"won":
			dark = 0.55
			var u := tt - float(g.t0)
			# a hard blink, twice; it looks away
			g.open = 1.0 - (sin(clampf(u / 0.25, 0.0, 1.0) * PI) + sin(clampf((u - 0.4) / 0.25, 0.0, 1.0) * PI) * 0.8)
			g.look = (g.look as Vector2).lerp(Vector2(-0.9, 0.5), 1.0 - exp(-dt * 6.0))
			g.strain = maxf(0.0, float(g.strain) - dt)
			if u > 1.3: _great_close(g, tt)
		"lost":
			dark = 0.55
			var u := tt - float(g.t0)
			g.dil = lerpf(float(g.dil), 0.4, 1.0 - exp(-dt * 6.0))
			g.strain = maxf(0.0, float(g.strain) - dt * 0.5)
			if u > 1.6: _great_close(g, tt)
		"close":
			var u := tt - float(g.t0)
			g.open = float(g.open_at) * (1.0 - clampf(u / 1.0, 0.0, 1.0))
			g.crack = 1.0 - clampf((u - 1.0) / 0.5, 0.0, 1.0)
			dark = 0.55 * (1.0 - clampf((u - 0.8) / 0.9, 0.0, 1.0))
			if u > 1.8:
				_great = {}
				_great_cool = 40.0
				_idle = 0.0
				for cl: Dictionary in _clusters:
					for i: int in cl.eyes:
						var e: Dictionary = _eyes[i]
						e.shut_until = _age + 0.3 + (e.p as Vector2).distance_to(cl.c) / 120.0
						e.blink_at = _age + _rng.randf_range(3.0, 7.0)
				return 0.0
	g.flinch = maxf(0.0, float(g.flinch) - dt * 0.8)
	return dark

## the great eye's state into its shader
func _great_send(dark: float) -> void:
	_great_rect.visible = not _great.is_empty()
	if _great.is_empty() or not _great.has("phase"): return
	var g := _great
	var gm := _great_rect.material as ShaderMaterial
	var ig := _rect_of(info)
	_great_rect.position = -Vector2(PAD, PAD)
	_great_rect.size = card.size + Vector2(PAD, PAD) * 2.0
	gm.set_shader_parameter("card", card.size)
	gm.set_shader_parameter("pad", PAD)
	gm.set_shader_parameter("pt_px", card.get_global_transform_with_canvas().get_scale().x)
	gm.set_shader_parameter("split", ig.position.y)
	gm.set_shader_parameter("hmax", minf(card.size.x * 0.34, minf(ig.position.y - 40.0, card.size.y - ig.position.y - 10.0)))
	gm.set_shader_parameter("crack", float(g.crack))
	gm.set_shader_parameter("open", float(g.open))
	gm.set_shader_parameter("look", g.look as Vector2)
	gm.set_shader_parameter("dil", float(g.dil))
	gm.set_shader_parameter("focus", float(g.focus))
	gm.set_shader_parameter("strain", float(g.strain))
	gm.set_shader_parameter("flinch", float(g.flinch))
	gm.set_shader_parameter("dark", dark)
	gm.set_shader_parameter("t", _age)
	var c: Color = look_d.get("col", Color(1, 0.3, 0.1))
	gm.set_shader_parameter("iris", Vector3(c.r, c.g, c.b))
	gm.set_shader_parameter("glow", float(look_d.get("glow", 1.0)))
	gm.set_shader_parameter("pupil", {"slit": 0, "round": 1, "bar": 2}.get(String(look_d.get("pupil", "slit")), 0))
	gm.set_shader_parameter("bird", 1 if look_d.get("bird", false) else 0)

func _great_close(g: Dictionary, tt: float) -> void:
	g.phase = "close"
	g.t0 = tt
	g.open_at = g.open

## a touch while the great eye is out: during the stare you lose; on its pupil, it recoils
func _great_touch(cp: Vector2) -> void:
	var g := _great
	if not g.has("phase") or float(g.open) < 0.5: return
	var ig := _rect_of(info)
	var cen := Vector2(card.size.x * 0.5, ig.position.y)
	var R := card.size.x * 0.5
	var iris_at := cen + (g.look as Vector2) * Vector2(0.42, 0.25) * R
	var poked := cp.distance_to(iris_at) < R * 0.44
	if poked and String(g.phase) in ["come", "stare"]:
		g.flinch = 1.0
		g.phase = "lost"
		g.t0 = g.t
		g.dil = 0.35
		Sfx.play("eye_shut")
		Sfx.buzz(60)
		_whisper_now("NO")
	elif String(g.phase) == "stare":
		# you looked away first
		g.phase = "lost"
		g.t0 = g.t
		_whisper_now(["Weak", "Mine", "Blink"][_rng.randi() % 3])

func _put(i: int, e: Dictionary) -> void:
	_put_in(_mm, i, e)

func _put_in(mm: MultiMesh, i: int, e: Dictionary) -> void:
	var r: float = float(e.r) * lerpf(0.4, 1.0, float(e.grow))
	# (worked up, they tremble in their settings)
	var sh := float(e.get("shake", 0.0)) * _agit
	var jit := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * sh * 0.9 if sh > 0.0 else Vector2.ZERO
	mm.set_instance_transform_2d(i, Transform2D(float(e.ang), Vector2(r, r), 0.0, (e.p as Vector2) + jit))
	var lk: Vector2 = e.look
	mm.set_instance_color(i, Color(float(e.open), lk.x, lk.y, float(e.dil)))
	mm.set_instance_custom_data(i, Color(float(e.seed), float(e.squint), float(e.flinch), float(e.round)))

func _send() -> void:
	var n := 0
	var hide := {}
	for e: Dictionary in _eyes:
		if float(e.grow) <= 0.0: continue
		if is_same(e, hide): continue
		if n >= CAP - 1: break
		_put(n, e)
		n += 1
	_mm.visible_instance_count = n
	if not _great.is_empty() and _great.has("eye"):
		_put_in(_mm_top, 0, _great.eye)
		_mm_top.visible_instance_count = 1
	else:
		_mm_top.visible_instance_count = 0
