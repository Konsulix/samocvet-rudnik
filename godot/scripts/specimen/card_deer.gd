class_name CardDeer
extends Control
## (2.12) The deer's blossoming horns (a beast skull's legend «blossom», SpecBeastFx.Blossom) and their card: the
## year goes round the whole card in step with the horns (the same clock, Blossom.phase).
## - spring: as the horns come into flower a vine creeps out along the brass of the frame and the band over the
##   panel, and little ones up from the corners of a badge and the buttons; buds on them, opening;
## - summer: the deer's head of light stands over the skull, the card is in flower;
## - autumn: the head goes, the flowers drop — their petals fall through the card (and the horns' own, out of the
##   stone's window and on down the panel), and lie in drifts on the band, on the badges, on the buttons, at the
##   card's foot; the vine's leaves turn;
## - winter: the horns bare, the vine drawn back, the petals lying — and they stay, year upon year, till a finger
##   brushes them off or a gust takes them.
## A tap on the stone is a gust: it takes everything that has fallen, and the blossom off the horns and the frame
## before its time (the callouts open from the badges, as the wolf's and the fox's: Reveal).
## The flowers are the horns' own (SpecBloom), in a 3D layer of their own over the card, lit — drawn flat in code they
## were «poor beside everything else»; the vine and the falling petals are drawn in code, in the blossom's two colours. Keys: `deer_at=S` the year starts S seconds in, `deer_tap=S`.

const MID := 3.5              # the middle of the brass, from the card's edge
const CORNER := 16.0
const LIE_MAX := 170
const BRUSH := 26.0
const EDGE := 16.0             # the flowers' layer reaches this far past the card

var card: Control
var view: SpecView
var info: Control
var bl: SpecBeastFx.Blossom
var _t := 0.0
var _ph0 := 0.0
var _vines := []              # {pts: PackedVector2Array, len: float, thin: bool}
var _flowers := []            # {at, r, rot, u (when in the spring), fall (when in the autumn), shed: bool, seed}
var _vp: SubViewport
var _cam: Camera3D
var _hold: Node3D
var _rect: TextureRect
var _top: Control             # the petals, over the flowers
var _petals := []             # {p, v, rot, spin, sz, c, st (0 falling, 1 lying, 2 blown), age, ph}
var _built_for := Vector2.ZERO
var _ledges := []             # [y, x0, x1, chance]
var _ledge_in := 0.0
var _spawn := 0.0
var _was_head := false
var _tap_every := 0.0
var _tap_in := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "blossom" or card_.has_meta("deer_card"): return
	var b := _find(p)
	if b == null or b.ghost == null: return
	card_.set_meta("deer_card", true)
	p.set_meta("deer_tap", true)
	var cd := CardDeer.new()
	cd.card = card_
	cd.view = view_
	cd.info = info_
	cd.bl = b
	card_.add_child(cd)

static func _find(n: Node) -> SpecBeastFx.Blossom:
	if n is SpecBeastFx.Blossom: return n
	for c in n.get_children():
		var f := _find(c)
		if f: return f
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("deer_at="): bl.t = float(ar.get_slice("=", 1))
		if ar.begins_with("deer_tap="): _tap_every = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	_ph0 = bl.phase()
	view.tapped.connect(_gust)
	# the flowers' layer: a world of its own, a point of the card a unit of it, seen square on
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_hold = Node3D.new()
	_vp.add_child(_hold)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.position = Vector3(0, 0, 300.0)
	_cam.near = 1.0
	_cam.far = 600.0
	_vp.add_child(_cam)
	_cam.current = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_color = Color(0.62, 0.6, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.9, 0.5, 0.0)
	key.light_color = Color(1.0, 0.95, 0.88)
	key.light_energy = 1.25
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(0.5, -2.4, 0.0)
	rim.light_color = Color(0.7, 0.8, 1.0)
	rim.light_energy = 0.5
	_vp.add_child(rim)
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_petals)
	add_child(_top)

func _here(n: Control) -> Rect2:
	var inv := get_global_transform().affine_inverse()
	var r := n.get_global_rect()
	return Rect2(inv * r.position, r.size)

# ---------------------------------------------------------------- the vine and its flowers

## a wavering line through `way`, a point every few pt
func _vine(way: Array, thin := false) -> Dictionary:
	var pts := PackedVector2Array()
	var sd := rng.randf() * 50.0
	var run := 0.0
	for i in way.size() - 1:
		var a: Vector2 = way[i]
		var b: Vector2 = way[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 5.0))
		var side := (b - a).normalized().orthogonal()
		for j in n:
			var f := float(j) / n
			var w := sin(run * 0.11 + sd) * 1.6 + sin(run * 0.29 + sd * 2.0) * 0.8
			pts.append(a.lerp(b, f) + side * w * (0.6 if thin else 1.0))
			run += a.distance_to(b) / n
	pts.append(way[way.size() - 1])
	var v := {pts = pts, len = run, thin = thin, flowers = []}
	_vines.append(v)
	# its flowers: one every so often, the first a little way along; each opens when the vine has reached it
	var step := 13.0 if thin else rng.randf_range(24.0, 34.0)
	var at := step * (0.9 if thin else 0.6)
	while at < run - (2.0 if thin else 26.0):
		var i := clampi(int(at / 5.0), 0, pts.size() - 2)
		var dir := (pts[i + 1] - pts[i]).normalized()
		var big := rng.randf() < 0.3 and not thin
		_flowers.append({at = pts[i] + dir.orthogonal() * rng.randf_range(-2.0, 2.0), r = (rng.randf_range(5.0, 6.0) if thin else (rng.randf_range(9.5, 11.5) if big else rng.randf_range(6.5, 8.0))),
			rot = rng.randf() * TAU, u = at / run * (0.5 if thin else 1.0) + (0.45 if thin else 0.0), fall = rng.randf(), shed = false, seed = rng.randf(), bud = rng.randf() < 0.18})
		(v.flowers as Array).append(_flowers[_flowers.size() - 1])
		at += step * rng.randf_range(0.8, 1.25)
	if thin: (_flowers[_flowers.size() - 1] as Dictionary).u = 0.95
	return v

## where a little vine starts on its badge or button
func _foot(host: Control, left: bool, button: bool) -> Vector2:
	var r := _here(host)
	if button: return Vector2(r.position.x + 8.0 if left else r.end.x - 8.0, r.position.y + 3.0)
	return Vector2(r.position.x + 1.0 if left else r.end.x - 1.0, r.position.y + r.size.y * 0.5)

## the corner of the card's frame, cut by an arc: from a up the side, round, and along the top to b
func _round(from: Vector2, corner: Vector2, to: Vector2) -> Array:
	var out := [from]
	var a := corner + (from - corner).normalized() * CORNER
	var b := corner + (to - corner).normalized() * CORNER
	for i in 5:
		var f := i / 4.0
		out.append(a.lerp(corner, f).lerp(corner.lerp(b, f), f))
	out.append(to)
	return out

## the flowers themselves, in their layer: the horns' own heads, facing out of the card, each a little its own way
func _plant() -> void:
	for c in _hold.get_children(): c.queue_free()
	var r := Rng32.new(rng.randi() % 100000)
	for f: Dictionary in _flowers:
		var node := Node3D.new()
		node.position = Vector3((f.at as Vector2).x - size.x * 0.5, size.y * 0.5 - (f.at as Vector2).y, 0.0)
		_hold.add_child(node)
		var bt := SpecBloom.batch()
		var face := Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.1, 0.45), 1.0).normalized()
		SpecBloom.head(bt, r, "bud" if bool(f.bud) else "cosmos", Vector3.ZERO, face, 1.0, bl.pal[0], bl.pal[1])
		SpecBloom.flush(bt, node)
		node.scale = Vector3.ONE * 0.01
		f.node = node

func _build() -> void:
	_vines.clear()
	_flowers.clear()
	var w := size.x
	var top := _here(info).position.y
	# (the ends that meet run past one another, each on its own side of the brass: no gap between them)
	# up each side of the stone's window and along its top, the left one further
	_vine(_round(Vector2(MID, top - 4.0), Vector2(MID, MID), Vector2(w * 0.66, MID)))
	_vine(_round(Vector2(w - MID, top - 4.0), Vector2(w - MID, MID), Vector2(w * 0.58, MID)))
	# along the band over the panel, from either side
	_vine([Vector2(MID, top + 0.2), Vector2(w * 0.54, top + 0.2)])
	_vine([Vector2(w - MID, top + 1.8), Vector2(w * 0.44, top + 1.8)])
	# and little ones: up from a corner of a badge or two, and of each button
	var chips: Array = info.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return n.has_meta("chip") and (n as Control).is_visible_in_tree())
	chips.shuffle()
	for i in mini(2, chips.size()):
		var left := rng.randf() < 0.5
		var c := _foot(chips[i], left, false)
		var lv := _vine([c, c + Vector2(-5.0 if left else 5.0, -9.0), c + Vector2(-3.0 if left else 3.0, -17.0)], true)
		lv.merge({host = chips[i], left = left, button = false, foot = c})
	for bt: Control in _buttons():
		var left := rng.randf() < 0.5
		var c := _foot(bt, left, true)
		var lv := _vine([c, c + Vector2(3.0 if left else -3.0, -8.0), c + Vector2(-2.0 if left else 2.0, -15.0)], true)
		lv.merge({host = bt, left = left, button = true, foot = c})
	_plant()

func _buttons() -> Array:
	return info.find_children("*", "BaseButton", true, false).filter(func(n: Node) -> bool: return (n as Control).is_visible_in_tree() and (n as Control).size.x > 60.0)

## where a falling petal may come to rest: the band over the panel, the badges, the buttons, the card's foot
func _find_ledges() -> void:
	_ledges.clear()
	var ir := _here(info)
	_ledges.append([ir.position.y + 1.0, 8.0, size.x - 8.0, 0.3])
	for n in info.find_children("*", "Label", true, false):
		if n.has_meta("chip") and (n as Control).is_visible_in_tree():
			var r := _here(n)
			_ledges.append([r.position.y + 3.0, r.position.x, r.end.x, 0.45])
	for bt: Control in _buttons():
		var r := _here(bt)
		_ledges.append([r.position.y + 2.0, r.position.x + 5.0, r.end.x - 5.0, 0.7])
	_ledges.append([size.y - 9.0, 9.0, size.x - 9.0, 1.0])

# ---------------------------------------------------------------- the petals

func _petal(at: Vector2, vel: Vector2) -> void:
	_petals.append({p = at, v = vel, rot = rng.randf() * TAU, spin = rng.randf_range(-3.0, 3.0), sz = rng.randf_range(2.6, 4.2),
		c = (bl.pal[0] as Color).lerp(bl.pal[1], rng.randf() * 0.6), st = 0, age = 0.0, ph = rng.randf() * TAU, land = rng.randf()})

## a flower lets its petals go
func _shed(f: Dictionary, push := Vector2.ZERO) -> void:
	if bool(f.shed): return
	f.shed = true
	if bool(f.bud): return
	for i in 5:
		_petal((f.at as Vector2) + Vector2.from_angle(float(f.rot) + TAU * i / 5.0) * float(f.r) * 0.6, push + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(4.0, 22.0)))

## a tap on the stone: a gust — off go the petals that lie and fall, and the blossom before its time
func _gust() -> void:
	if not is_instance_valid(bl): return
	var dir := -1.0 if rng.randf() < 0.5 else 1.0
	var ph := bl.phase()
	if ph > 1.0 and ph < SpecBeastFx.Blossom.FALL:
		for f: Dictionary in _flowers:
			if _open(f, ph) > 0.5: _shed(f, Vector2(dir * rng.randf_range(60.0, 140.0), -rng.randf_range(10.0, 50.0)))
	bl.gust()
	for q: Dictionary in _petals:
		q.st = 2
		q.age = 0.0
		q.v = Vector2(dir * rng.randf_range(170.0, 380.0), -rng.randf_range(20.0, 130.0))
		q.spin = rng.randf_range(-12.0, 12.0)
	Sfx.play("deer_gust")
	Sfx.buzz(25)

## a finger over the lying petals brushes them off
func _input(e: InputEvent) -> void:
	var rel := Vector2.ZERO
	var pos := Vector2.ZERO
	if e is InputEventScreenDrag:
		rel = (e as InputEventScreenDrag).relative
		pos = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		rel = (e as InputEventMouseMotion).relative
		pos = (e as InputEventMouseMotion).position
	else: return
	if not is_visible_in_tree(): return
	var at := get_global_transform().affine_inverse() * pos
	for q: Dictionary in _petals:
		if int(q.st) == 1 and (q.p as Vector2).distance_to(at) < BRUSH:
			q.st = 2
			q.age = 0.0
			q.v = rel.limit_length(30.0) * rng.randf_range(5.0, 9.0) + Vector2(rng.randf_range(-30.0, 30.0), -rng.randf_range(30.0, 90.0))
			q.spin = rng.randf_range(-10.0, 10.0)

## how open a flower is at this moment of the year (0 a bud not yet there, 1 full)
func _open(f: Dictionary, ph: float) -> float:
	var B := SpecBeastFx.Blossom
	var s := float(f.u) * (B.SPRING - 0.4)
	return smoothstep(s + 0.2, s + 1.5, ph)

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(bl) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	if not view.is_visible_in_tree(): return
	if _built_for != size and size.x > 10.0 and info.size.y > 10.0:
		_built_for = size
		_build()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_gust()
	# a little vine stays on its badge or button: the panel lays its badges out again after the card is up (they
	# come once the stone is built), and a flower was left hanging over bare slate where a badge had been
	for v: Dictionary in _vines:
		if not v.has("host"): continue
		if not is_instance_valid(v.host):
			# (the badges are made anew when the stone is built: another badge for this vine, one no vine is on)
			v.host = null
			if not bool(v.button):
				var taken := _vines.map(func(o: Dictionary) -> Variant: return o.get("host"))
				for n in info.find_children("*", "Label", true, false):
					if n.has_meta("chip") and (n as Control).is_visible_in_tree() and not taken.has(n):
						v.host = n
						break
		v.gone = v.host == null or not (v.host as Control).is_visible_in_tree()
		if bool(v.gone): continue
		var host: Control = v.host
		var d := _foot(host, bool(v.left), bool(v.button)) - (v.foot as Vector2)
		if d.length_squared() < 0.01: continue
		v.foot = (v.foot as Vector2) + d
		var pts: PackedVector2Array = v.pts
		for i in pts.size(): pts[i] += d
		v.pts = pts
		for f: Dictionary in v.flowers:
			f.at = (f.at as Vector2) + d
			if f.has("node"): (f.node as Node3D).position += Vector3(d.x, -d.y, 0.0)
			f.gone = false
	for v: Dictionary in _vines:
		if v.has("host"):
			for f: Dictionary in v.flowers: f.gone = bool(v.gone)
	_ledge_in -= dt
	if _ledge_in <= 0.0:
		_ledge_in = 0.5
		_find_ledges()
	var B := SpecBeastFx.Blossom
	var ph := bl.phase()
	# a new year: the flowers are buds again
	if ph < _ph0:
		for f: Dictionary in _flowers: f.shed = false
	_ph0 = ph
	# the deer comes: a soft chime
	var head := bl.ghost.level > 0.0
	if head and not _was_head: Sfx.play("deer_bloom")
	_was_head = head
	# autumn: each flower in its own moment
	if ph >= B.FALL:
		for f: Dictionary in _flowers:
			if not bool(f.shed) and ph > B.FALL + float(f.fall) * 2.6: _shed(f)
		# and the horns' own petals come on down out of the stone's window, over the panel
		var shower := smoothstep(B.FALL, B.FALL + 1.0, ph) * (1.0 - smoothstep(B.BARE - 1.5, B.BARE, ph))
		_spawn += dt * shower * 9.0
		var top := _here(info).position.y
		while _spawn >= 1.0:
			_spawn -= 1.0
			_petal(Vector2(size.x * rng.randf_range(0.18, 0.82), top - rng.randf_range(4.0, 40.0)), Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(14.0, 26.0)))
	# the petals: falling with a swing, lying, blown away
	var lying := 0
	for q: Dictionary in _petals:
		q.age = float(q.age) + dt
		var st := int(q.st)
		if st == 0:
			var v: Vector2 = q.v
			v.y = move_toward(v.y, 58.0 + float(q.sz) * 7.0, dt * 70.0)
			v.x = move_toward(v.x, sin(_t * 2.1 + float(q.ph)) * 16.0, dt * 60.0)
			q.v = v
			var y0: float = (q.p as Vector2).y
			q.p = (q.p as Vector2) + v * dt
			q.rot = float(q.rot) + float(q.spin) * dt
			for lg: Array in _ledges:
				var p: Vector2 = q.p
				if y0 <= float(lg[0]) and p.y > float(lg[0]) and p.x > float(lg[1]) and p.x < float(lg[2]) and float(q.land) < float(lg[3]):
					q.st = 1
					q.age = 0.0
					q.p = Vector2(p.x, float(lg[0]) - rng.randf_range(0.0, 2.5))
					# (it lies flat: along the ledge, a little askew)
					q.rot = rng.randf_range(-0.4, 0.4) + (PI if rng.randf() < 0.5 else 0.0)
					break
				elif y0 <= float(lg[0]) and p.y > float(lg[0]):
					# (past this one: another throw for the next)
					q.land = rng.randf()
		elif st == 1:
			lying += 1
		else:
			var v2: Vector2 = q.v
			v2.y += 160.0 * dt
			q.v = v2 * (1.0 - 0.6 * dt)
			q.p = (q.p as Vector2) + (q.v as Vector2) * dt
			q.rot = float(q.rot) + float(q.spin) * dt
	# (they lie till they are blown or brushed off, year upon year; the oldest go when there are too many)
	_petals = _petals.filter(func(q: Dictionary) -> bool:
		var st := int(q.st)
		if st == 2: return float(q.age) < 1.3
		return (q.p as Vector2).y < size.y + 30.0)
	if lying > LIE_MAX:
		var drop := lying - LIE_MAX
		for i in _petals.size():
			if drop <= 0: break
			if int((_petals[i] as Dictionary).st) == 1:
				(_petals[i] as Dictionary).st = 2
				(_petals[i] as Dictionary).age = 1.0
				drop -= 1
	# the flowers: a bud swelling, opening; shed, it draws in; all in for the winter
	_rect.position = -Vector2(EDGE, EDGE)
	_rect.size = size + Vector2(EDGE, EDGE) * 2.0
	_top.size = size
	var px := clampf(float(get_window().size.x) / maxf(1.0, get_viewport_rect().size.x), 1.0, 3.0)
	var want := Vector2i((_rect.size * px).round())
	if _vp.size != want: _vp.size = want
	_cam.size = _rect.size.y
	var any := false
	for f: Dictionary in _flowers:
		if not f.has("node"): continue
		var k := _open(f, ph) * (1.0 - smoothstep(B.BARE, B.BARE + 1.2, ph))
		var have := float(f.get("k", 0.0))
		# (shed, only its heart is left)
		var aim := k * (0.3 if bool(f.shed) and not bool(f.bud) else 1.0) * (0.0 if bool(f.get("gone", false)) else 1.0)
		have = move_toward(have, aim, dt * 3.0)
		f.k = have
		var n: Node3D = f.node
		n.visible = have > 0.02
		if n.visible:
			any = true
			n.scale = Vector3.ONE * float(f.r) * 2.0 * have
			n.rotation.z = sin(_t * 1.1 + float(f.seed) * 20.0) * 0.07
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if any else SubViewport.UPDATE_DISABLED
	_rect.visible = any
	queue_redraw()
	_top.queue_redraw()

# ---------------------------------------------------------------- drawing

func _oval(at: Vector2, rx: float, ry: float, rot: float, col: Color, n := 8) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)

func _draw() -> void:
	if not is_instance_valid(bl) or _vines.is_empty(): return
	var B := SpecBeastFx.Blossom
	var ph := bl.phase()
	# the vine: out in the spring, back in the winter; its leaves green, then turning
	var grown := smoothstep(0.0, B.SPRING - 0.4, ph) * (1.0 - smoothstep(B.BARE + 0.6, B.ROUND - 0.6, ph))
	var turn := smoothstep(B.FALL - 0.5, B.BARE, ph)
	var stem := Color(0.2, 0.33, 0.14).lerp(Color(0.3, 0.22, 0.12), turn)
	var leaf := Color(0.33, 0.52, 0.2).lerp(Color(0.62, 0.4, 0.14), turn)
	var leaf_d := leaf.darkened(0.3)
	for v: Dictionary in _vines:
		var pts: PackedVector2Array = v.pts
		if bool(v.get("gone", false)): continue
		var k := grown if not bool(v.thin) else clampf(grown * 2.0 - 0.9, 0.0, 1.0)
		var n := int((pts.size() - 1) * k)
		if n < 1: continue
		# (its tip goes in under the brass: it thins and fades over its last stretch — it broke off short before)
		var tail := mini(8, n - 1) if not bool(v.thin) else 0
		var part := pts.slice(0, n + 1 - tail)
		var wd := 1.7 if not bool(v.thin) else 1.2
		if part.size() >= 2:
			draw_polyline(part, Color(0.05, 0.08, 0.03, 0.5), wd + 1.3, true)
			draw_polyline(part, stem, wd, true)
		for i in tail:
			var f := 1.0 - float(i + 1) / (tail + 1)
			var a := pts[n - tail + i]
			var b := pts[n - tail + i + 1]
			draw_line(a, b, Color(0.05, 0.08, 0.03, 0.5 * f), (wd + 1.3) * (0.4 + 0.6 * f), true)
			draw_line(a, b, Color(stem.r, stem.g, stem.b, f), wd * (0.35 + 0.65 * f), true)
		# leaves, a pair every so often, the younger ones smaller
		var every := 4 if not bool(v.thin) else 2
		for i in range(1, n, every):
			var dir := (pts[i + 1] - pts[i]).normalized() if i + 1 < pts.size() else Vector2.RIGHT
			var young := clampf(float(n - i - tail * 0.6) / 5.0, 0.0, 1.0) * (1.0 - 0.5 * turn * fposmod(float(i) * 0.37, 1.0))
			var sd := 1.0 if (i / every) % 2 == 0 else -1.0
			var at := pts[i] + dir.orthogonal() * sd * 2.6
			var ang := dir.angle() + sd * 0.9 + sin(_t * 1.3 + i) * 0.08
			_oval(at, 3.4 * young, 1.6 * young, ang, leaf_d, 6)
			_oval(at - Vector2(0.3, 0.4), 2.7 * young, 1.1 * young, ang, leaf, 6)

func _oval_on(ci: Control, at: Vector2, rx: float, ry: float, rot: float, col: Color, n := 7) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	ci.draw_colored_polygon(pts, col)

func _draw_petals() -> void:
	# the petals
	for q: Dictionary in _petals:
		var st := int(q.st)
		var a := 1.0
		if st == 2: a = clampf(1.0 - (float(q.age) - 0.7) / 0.6, 0.0, 1.0)
		var col: Color = q.c
		var sz := float(q.sz)
		# (falling, it tumbles: its width comes and goes; lying, it is flat and a little duller)
		var wide := 0.35 + 0.65 * absf(cos(_t * 3.0 + float(q.ph))) if st != 1 else 1.0
		if st == 1:
			col = col.darkened(0.08)
			_oval_on(_top, (q.p as Vector2) + Vector2(0.4, 0.8), sz * 1.02, sz * 0.5, float(q.rot), Color(0, 0, 0, 0.25), 6)
		_oval_on(_top, q.p, sz, sz * 0.55 * wide, float(q.rot), Color(col.r, col.g, col.b, a), 7)
		# (a petal's fold: its far half a little lighter)
		_oval_on(_top, (q.p as Vector2) + Vector2.from_angle(float(q.rot) - PI * 0.5) * sz * 0.14 * wide, sz * 0.7, sz * 0.26 * wide, float(q.rot), Color(1, 1, 1, 0.22 * a), 6)
