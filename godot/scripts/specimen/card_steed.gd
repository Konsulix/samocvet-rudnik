class_name CardSteed
extends Control
## (2.12) The horse's breath (a beast skull's legend «breath», SpecBeastFx.Steed) and its card: the steed of the
## barrow — coals for eyes, black smoke from its nostrils and sockets, fire when it blows; and it comes when called.
## (A first one was a polite pony: pale steam, a warm frame — «weak, nothing; I thought there would be more smoke,
## something demonic».)
## - it breathes: with every breath out black smoke rolls over the foot of the stone's window onto the panel, over
##   its slate under the words, and thins as it draws breath (it poured without a pause at first — the breath was lost); embers drift up over the whole card; the brass of the frame glows like
##   iron in a forge, brighter as it draws breath;
## - the steed comes — at a tap on the stone, and by itself every so often: hooves from far off, nearer, the card
##   shaken in their time, and each hoof burns a shoe's print into the panel — a flash and sparks thrown back as it
##   lands, the words by it jolted; white-hot, cooling through orange to a dull red, its nail holes the last to go
##   out; then a sooty scorch, a crumb or two of ember smouldering at its edge;
##   its head gathers out of fire and smoke, is thrown up, it screams; it blows fire, and a sheet of flame and sparks
##   sweeps the panel — the figures and badges lean away from it, glow hot and cool; then it is smoke again and its
##   hooves go away (the callouts open from the badges, as the other beasts': Reveal).
## Keys: `steed_tap=S` a call every S seconds, `steed_every=S`.

const FIRST := 4.0
const EVERY := Vector2(15.0, 21.0)

var card: Control
var view: SpecView
var info: Control
var steed: SpecBeastFx.Steed
var _in: Control              # the smoke and the scorches, in the panel: over its slate, under its words
var _brand: Control           # the hot prints, in the panel too: added light
var _glow: Control            # the heat on the brass, the flame, the embers: added, over the card
var _puffs := []              # {p, v, r, grow, age, life}
var _flames := []             # {p, v, r, age, life}
var _sparks := []             # {p, v, age, life, rise}
var _prints := []             # {p, ang, age, seed}
var _jolts := []              # [Control, age, k]: words a hoof landed by
var _t := 0.0
var _next := FIRST
var _spawn := 0.0
var _ember := 0.0
var _beat := 0.0
var _hoof_i := 0
var _trem := 0.0
var _trem_v := 0.0
var _gust := -1.0             # the sheet of flame over the panel: seconds since it blew
var _gust_dir := 1.0
var _lean := []               # [Control, x across the panel, k, its own colour]
var _warm := 0.0
var _breath_k := 0.0
var _walk := 0.0              # where along the panel the next print falls
var _walk_dir := 1.0
var _tap_every := 0.0
var _tap_in := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "breath" or card_.has_meta("steed_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Steed)
	if found.is_empty(): return
	card_.set_meta("steed_card", true)
	p.set_meta("steed_tap", true)
	var cs := CardSteed.new()
	cs.card = card_
	cs.view = view_
	cs.info = info_
	cs.steed = found[0]
	card_.add_child(cs)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("steed_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("steed_every="): _next = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	_in = Control.new()
	_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_in.clip_contents = true
	info.add_child(_in)
	info.move_child(_in, mini(1, info.get_child_count() - 1))
	_in.draw.connect(_draw_smoke)
	_brand = Control.new()
	_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.material = FxLayer.add_material()
	info.add_child(_brand)
	info.move_child(_brand, mini(2, info.get_child_count() - 1))
	# (12.12: the panel is a container — when it lays its children out it puts these inside its margins, a strip of
	# its slate left at each side until the next frame; they go back over the whole panel right after it)
	if info is Container: (info as Container).sort_children.connect(func() -> void:
		for n: Control in [_in, _brand]:
			if is_instance_valid(n) and is_instance_valid(info):
				n.position = Vector2.ZERO
				n.size = info.size)
	_brand.draw.connect(_draw_brand)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	steed.neighed.connect(func() -> void:
		if view.is_visible_in_tree():
			Sfx.play("steed_neigh")
			Sfx.buzz(60))
	steed.blew.connect(_blow)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)

func _rest() -> void:
	if is_instance_valid(_in): _in.queue_free()
	if is_instance_valid(_brand): _brand.queue_free()
	if is_instance_valid(card): card.rotation = 0.0
	for l: Array in _lean:
		if is_instance_valid(l[0]):
			(l[0] as Control).rotation = 0.0
			(l[0] as Control).self_modulate = l[3]

## a hoof lands: sparks thrown back and aside from under it, and the words near it jolted
func _strike(pr: Dictionary) -> void:
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	var back := Vector2.from_angle(float(pr.ang) + PI)
	for i in 12:
		var d := back.rotated(rng.randf_range(-1.1, 1.1))
		_sparks.append({p = off + (pr.p as Vector2) + d * 6.0, v = d * rng.randf_range(70.0, 230.0) + Vector2(0, -rng.randf_range(10.0, 70.0)), age = 0.0, life = rng.randf_range(0.35, 0.9), rise = 160.0})
	if _gust >= 0.0: return
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		var c := info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
		if c.distance_to(pr.p) < 60.0: _jolts.append([l, 0.0, (1.0 if c.x > (pr.p as Vector2).x else -1.0) * rng.randf_range(0.6, 1.0)])

## a tap on the stone: the steed is called
func _call() -> void:
	if is_instance_valid(steed) and steed.come():
		_next = rng.randf_range(EVERY.x, EVERY.y)
		_walk_dir = 1.0 if rng.randf() < 0.5 else -1.0
		_walk = 0.0

## where the skull's nose is over the panel (a point of the info panel's top edge)
func _nose_x() -> float:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(steed.global_transform * steed.nose) * k)
	return clampf((info.get_global_transform().affine_inverse() * g).x, info.size.x * 0.15, info.size.x * 0.85)

func _puff(at: Vector2, vel: Vector2, r: float, life: float) -> void:
	_puffs.append({p = at, v = vel, r = r, grow = rng.randf_range(16.0, 30.0), age = 0.0, life = life, seed = rng.randf()})

## it blows: fire in the stone's window, and a sheet of flame and sparks over the panel
func _blow() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("steed_blow")
	Sfx.buzz(90)
	_gust = 0.0
	var nx := _nose_x()
	_gust_dir = 1.0 if nx < info.size.x * 0.5 else -1.0
	_warm = 1.0
	for i in 46:
		var y := rng.randf_range(-6.0, info.size.y * 0.85)
		_flames.append({p = Vector2(nx + rng.randf_range(-34.0, 34.0), y), v = Vector2(_gust_dir * rng.randf_range(150.0, 430.0), rng.randf_range(-30.0, 50.0)), r = rng.randf_range(12.0, 26.0), age = 0.0, life = rng.randf_range(0.5, 1.1)})
	for i in 30:
		_puff(Vector2(nx + rng.randf_range(-30.0, 30.0), rng.randf_range(-10.0, info.size.y * 0.7)), Vector2(_gust_dir * rng.randf_range(90.0, 260.0), rng.randf_range(-10.0, 40.0)), rng.randf_range(14.0, 26.0), rng.randf_range(1.6, 3.0))
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	for i in 40:
		_sparks.append({p = off + Vector2(nx, rng.randf_range(0.0, info.size.y * 0.6)), v = Vector2(_gust_dir * rng.randf_range(160.0, 460.0), rng.randf_range(-70.0, 110.0)), age = 0.0, life = rng.randf_range(0.6, 1.4), rise = 60.0})
	# what leans away from it and glows: the figures and the badges, each as the flame reaches it
	_lean.clear()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		var x := (info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()).x
		_lean.append([l, x, rng.randf_range(0.7, 1.3), l.self_modulate])

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(steed) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	_in.position = Vector2.ZERO
	_in.size = info.size
	_brand.position = Vector2.ZERO
	_brand.size = info.size
	_glow.size = size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	if shown and steed.at < 0.0:
		_next -= dt
		if _next <= 0.0: _call()
	# the breath (the skull's own clock: out in the first third). Smoke always, a roll of it with every breath out,
	# more while the steed is here
	var ph := fmod(Time.get_ticks_msec() / 1000.0 / 4.0, 1.0)
	var out := smoothstep(0.05, 0.15, ph) * (1.0 - smoothstep(0.38, 0.5, ph))
	_breath_k = smoothstep(0.35, 0.85, ph) * (1.0 - smoothstep(0.92, 1.0, ph))
	var near := 1.0 if steed.here() else steed.gallop
	if shown:
		_spawn += dt * (2.0 + out * 26.0 + near * 18.0)
		while _spawn >= 1.0:
			_spawn -= 1.0
			var nx := _nose_x()
			# (most of it from under the nose, some anywhere along the window's foot)
			var x := nx + rng.randf_range(-34.0, 34.0) if rng.randf() < 0.7 else rng.randf_range(10.0, info.size.x - 10.0)
			_puff(Vector2(x, -10.0), Vector2(rng.randf_range(-22.0, 22.0), rng.randf_range(14.0, 40.0)), rng.randf_range(12.0, 22.0), rng.randf_range(3.0, 5.0))
		# embers drifting up over the card
		_ember += dt * (3.0 + near * 9.0)
		while _ember >= 1.0:
			_ember -= 1.0
			_sparks.append({p = Vector2(rng.randf_range(8.0, size.x - 8.0), size.y * rng.randf_range(0.55, 1.0)), v = Vector2(rng.randf_range(-10.0, 10.0), -rng.randf_range(18.0, 46.0)), age = 0.0, life = rng.randf_range(2.0, 4.0), rise = -8.0})
	_warm = move_toward(_warm, 0.0, dt * 0.6)
	for q: Dictionary in _puffs:
		q.age = float(q.age) + dt
		q.v = (q.v as Vector2) * (1.0 - 1.3 * dt) + Vector2(sin(_t * 1.3 + float(q.seed) * 9.0) * 9.0, 2.0) * dt
		q.p = (q.p as Vector2) + (q.v as Vector2) * dt
		q.r = float(q.r) + float(q.grow) * dt
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	for f: Dictionary in _flames:
		f.age = float(f.age) + dt
		f.v = (f.v as Vector2) * (1.0 - 1.5 * dt) + Vector2(0, -60.0) * dt
		f.p = (f.p as Vector2) + (f.v as Vector2) * dt
		f.r = float(f.r) + 22.0 * dt
	_flames = _flames.filter(func(f: Dictionary) -> bool: return float(f.age) < float(f.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) * (1.0 - 1.0 * dt) + Vector2(sin(_t * 3.0 + (s.p as Vector2).x) * 14.0, float(s.rise)) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	for pr: Dictionary in _prints: pr.age = float(pr.age) + dt
	_prints = _prints.filter(func(pr: Dictionary) -> bool: return float(pr.age) < 14.0)
	# its hooves: a gallop's three beats and a pause, far off and near; the card is shaken in their time, and near
	# enough each one burns its print into the panel
	if shown and steed.gallop > 0.03:
		_beat -= dt
		if _beat <= 0.0:
			_beat = [0.12, 0.12, 0.28][_hoof_i % 3]
			_hoof_i += 1
			Sfx.play("steed_hoof" if steed.gallop > 0.5 else "steed_hoof_far")
			_trem_v += (1.0 if _hoof_i % 2 == 0 else -1.0) * 0.3 * steed.gallop
			if steed.gallop > 0.22:
				Sfx.buzz(int(12 + 22 * steed.gallop))
				# a gallop's stride, as its prints lie: a hind hoof, then the other hind and a fore together (a pair, one
				# a little ahead of the other, either side of its line), then the leading fore — and a long reach to the
				# next stride (they lay in one even row, a side at a time: a walk's)
				var beat := (_hoof_i - 1) % 3
				var marks := [[[0.0, -1.0]], [[0.045, 1.0], [0.075, -0.45]], [[0.13, 0.7]]][beat] as Array
				for mk: Array in marks:
					var w := _walk + float(mk[0])
					if w > 1.04: continue
					var f := w if _walk_dir > 0.0 else 1.0 - w
					_prints.append({p = Vector2(info.size.x * f, info.size.y * (0.5 + 0.12 * float(mk[1])) + rng.randf_range(-3.0, 3.0)), ang = (0.0 if _walk_dir > 0.0 else PI) + rng.randf_range(-0.2, 0.2), age = 0.0, seed = rng.randi() % 10000})
					_strike(_prints[_prints.size() - 1])
				if beat == 2: _walk += rng.randf_range(0.27, 0.32)
	for j: Array in _jolts:
		j[1] = float(j[1]) + dt
		if is_instance_valid(j[0]) and _gust < 0.0:
			var c: Control = j[0]
			c.pivot_offset = c.size * 0.5
			c.rotation = sin(float(j[1]) * 34.0) * exp(-float(j[1]) * 9.0) * 0.09 * float(j[2])
	_jolts = _jolts.filter(func(j: Array) -> bool:
		if float(j[1]) < 0.6: return true
		if is_instance_valid(j[0]) and _gust < 0.0: (j[0] as Control).rotation = 0.0
		return false)
	var steps := maxi(1, int(ceil(dt / 0.008)))
	for i in steps:
		var h := dt / steps
		_trem_v += (-_trem * 520.0 - _trem_v * 15.0) * h
		_trem += _trem_v * h
	if absf(_trem) < 0.0001 and absf(_trem_v) < 0.001:
		_trem = 0.0
		_trem_v = 0.0
	if card.scale.is_equal_approx(Vector2.ONE):
		card.pivot_offset = Vector2(card.size.x * 0.5, card.size.y)
		card.rotation = _trem
	# the sheet of flame: a front running over the panel; what it reaches leans away, glows hot, and swings back
	if _gust >= 0.0:
		_gust += dt
		var front := _gust * 520.0
		var nx2 := _nose_x()
		for l: Array in _lean:
			if not is_instance_valid(l[0]): continue
			var c: Control = l[0]
			var far := (float(l[1]) - nx2) * _gust_dir
			var since := (front - maxf(0.0, far)) / 520.0
			var lean := 0.0
			var hot := 0.0
			if since > 0.0:
				lean = sin(since * 9.0) * exp(-since * 3.2) * 0.26 * float(l[2])
				hot = exp(-since * 1.6)
			c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
			c.rotation = lean * _gust_dir
			c.self_modulate = (l[3] as Color).lerp(Color(1.0, 0.5, 0.15, (l[3] as Color).a), hot * 0.85)
		if _gust > 3.2:
			for l: Array in _lean:
				if is_instance_valid(l[0]):
					(l[0] as Control).rotation = 0.0
					(l[0] as Control).self_modulate = l[3]
			_lean.clear()
			_gust = -1.0
	_in.queue_redraw()
	_brand.queue_redraw()
	_glow.queue_redraw()

## a horse's shoe: an arc open behind, its two heels
## a point of the shoe: `u` -1..1 round it from one heel over the toe to the other; its toe the way it runs (+x), longer
## than it is wide, the branches drawing in toward the heels
func _shoe_pt(u: float) -> Vector2:
	var th := u * PI * 0.8
	var pinch := 1.0 - 0.2 * pow(absf(u), 3.0)
	return Vector2(cos(th) * 12.0 + 1.5, sin(th) * 8.6 * pinch)

## a horse's shoe (its toe the way it runs, `ang`; open behind): an iron bar bent round, widest at the toe and thinning
## to the heels; `nails`: its eight nail holes instead, four a side (a first one was an arc of a circle of one width
## — «a letter C»)
func _shoe(ci: Control, at: Vector2, ang: float, col: Color, w: float, nails := false) -> void:
	# (13.12) one ready mesh a call: it was 26 lines and 26 dots a shoe, three to five shoes a print, a frame — with
	# dozens of prints on the panel, thousands of draw calls from GDScript (3–5 ms a frame on a desktop)
	ci.draw_mesh(_shoe_mesh(w, nails), null, Transform2D(ang, at), col)

## the shoe as a mesh, made once per width: the bar a strip widest at the toe, its edges feathered half a point (the
## lines were antialiased), round at the heels; or the eight nail holes, dots of radius w
static var _shoe_meshes := {}
static func _shoe_mesh(w: float, nails: bool) -> ArrayMesh:
	var key := "%s%.2f" % ["n" if nails else "b", w]
	if _shoe_meshes.has(key): return _shoe_meshes[key]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	const FE := 0.5   # the feather, pt
	var disc := func(c: Vector2, r: float) -> void:
		var base := pts.size()
		pts.append(c)
		cols.append(Color.WHITE)
		const S := 14
		for k in S + 1:
			var d := Vector2.from_angle(TAU * k / S)
			pts.append(c + d * maxf(r - FE, 0.0))
			cols.append(Color.WHITE)
			pts.append(c + d * (r + FE))
			cols.append(Color(1, 1, 1, 0))
		for k in S:
			var a := base + 1 + k * 2
			idx.append_array([base, a, a + 2, a, a + 1, a + 3, a, a + 3, a + 2])
	if nails:
		for sd: float in [-1.0, 1.0]:
			for k in 4:
				disc.call(_shoe_pt_s(sd * (0.2 + k * 0.19)), w)
	else:
		const N := 40
		for k in N + 1:
			var u := -1.0 + 2.0 * k / N
			var c := _shoe_pt_s(u)
			var t := (_shoe_pt_s(minf(u + 0.01, 1.0)) - _shoe_pt_s(maxf(u - 0.01, -1.0))).normalized()
			var n := t.orthogonal()
			var h := w * (1.0 - 0.6 * u * u) * 0.5
			pts.append_array([c - n * (h + FE), c - n * maxf(h - FE, 0.0), c + n * maxf(h - FE, 0.0), c + n * (h + FE)])
			cols.append_array([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
			if k < N:
				var a := k * 4
				var b := a + 4
				for j in 3:
					idx.append_array([a + j, a + j + 1, b + j + 1, a + j, b + j + 1, b + j])
		# round heels
		disc.call(_shoe_pt_s(-1.0), w * 0.4 * 0.5)
		disc.call(_shoe_pt_s(1.0), w * 0.4 * 0.5)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_shoe_meshes[key] = m
	return m

static func _shoe_pt_s(u: float) -> Vector2:
	var th := u * PI * 0.8
	var pinch := 1.0 - 0.2 * pow(absf(u), 3.0)
	return Vector2(cos(th) * 12.0 + 1.5, sin(th) * 8.6 * pinch)

## the smoke in the panel, black and thick, and under it the scorches the hooves left
func _draw_smoke() -> void:
	for pr: Dictionary in _prints:
		var age := float(pr.age)
		var a := smoothstep(0.3, 1.5, age) * (1.0 - smoothstep(9.0, 14.0, age)) * 0.6
		if a <= 0.0: continue
		# the scorch: soot round it, uneven (a few soft blots of its own), the burnt bar, the nail holes burnt deepest
		var sr := RandomNumberGenerator.new()
		sr.seed = int(pr.seed)
		var soot := FxLayer.puff()
		for k in 6:
			var q := (pr.p as Vector2) + (_shoe_pt(sr.randf_range(-1.0, 1.0)) + Vector2(sr.randf_range(-4.0, 4.0), sr.randf_range(-4.0, 4.0))).rotated(float(pr.ang))
			var r := sr.randf_range(7.0, 13.0)
			_in.draw_texture_rect(soot, Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.02, 0.015, 0.01, a * 0.55))
		_shoe(_in, pr.p, float(pr.ang), Color(0.02, 0.01, 0.01, a), 4.6)
		_shoe(_in, pr.p, float(pr.ang), Color(0.0, 0.0, 0.0, a * 1.3), 1.3, true)
	var tex := FxLayer.puff()
	for q: Dictionary in _puffs:
		var f := float(q.age) / float(q.life)
		var a := smoothstep(0.0, 0.1, f) * (1.0 - f) * 0.42
		var r := float(q.r)
		# (grey with the fire in it while it is young, darkening: black on the dark slate it was not seen)
		var col := Color(0.42, 0.24, 0.16).lerp(Color(0.2, 0.19, 0.19), smoothstep(0.0, 0.35, f))
		_in.draw_texture_rect(tex, Rect2((q.p as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r, col.g, col.b, a))

## the prints while they are hot: white-yellow as the hoof lands, orange, a dull red, out
func _draw_brand() -> void:
	for pr: Dictionary in _prints:
		var age := float(pr.age)
		if age > 8.0: continue
		# the hoof lands: a flash
		if age < 0.16:
			var fr := 26.0 * (0.5 + age / 0.16)
			_brand.draw_texture_rect(FxLayer.puff(), Rect2((pr.p as Vector2) - Vector2(fr, fr), Vector2(fr, fr) * 2.0), false, Color(1.0, 0.8, 0.45, 0.8 * (1.0 - age / 0.16)))
		# white-yellow, orange, a dull red; the nail holes are the last to go out
		var heat := exp(-age * 0.9)
		var col := Color(0.7, 0.06, 0.01).lerp(Color(1.0, 0.3, 0.05), smoothstep(0.12, 0.45, heat)).lerp(Color(1.0, 0.88, 0.55), smoothstep(0.55, 1.0, heat))
		if age < 4.5:
			_shoe(_brand, pr.p, float(pr.ang), Color(col.r, col.g, col.b, 0.3 * heat), 8.5)
			_shoe(_brand, pr.p, float(pr.ang), Color(col.r, col.g, col.b, heat), 3.2)
		var nh := exp(-age * 0.45)
		_shoe(_brand, pr.p, float(pr.ang), Color(1.0, 0.45, 0.1, nh * 0.9), 1.2, true)
		# a crumb or two of ember at its edge, smouldering on a while
		var sr := RandomNumberGenerator.new()
		sr.seed = int(pr.seed) + 7
		for k in 3:
			var q := (pr.p as Vector2) + (_shoe_pt(sr.randf_range(-1.0, 1.0)) * sr.randf_range(1.1, 1.5)).rotated(float(pr.ang))
			var ph := sr.randf() * TAU
			var live := (1.0 - smoothstep(4.0, 8.0, age)) * (0.55 + 0.45 * sin(_t * 5.0 + ph))
			if age > 0.2: _brand.draw_circle(q, 1.3, Color(1.0, 0.4, 0.08, 0.8 * live))

## the heat: the brass of the frame and the band glowing like iron, blazing as it blows; the flame; the embers
func _draw_glow() -> void:
	var near := 1.0 if steed.here() else steed.gallop
	var k := 0.1 + 0.12 * _breath_k + 0.18 * near + 0.55 * _warm + 0.03 * sin(_t * 7.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_border_width_all(int(Reveal.CARD_PAD))
	sb.set_corner_radius_all(int(Reveal.CARD_R))
	sb.border_color = Color(1.0, 0.22, 0.04, k)
	sb.border_blend = false
	_glow.draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	# the band over the panel: along the brass ribbon itself, round the panel's rounded corners (a straight bar at the
	# panel's top ran past them and sat off the ribbon)
	var to_g := _glow.get_global_transform().affine_inverse()
	var cg: Rect2 = to_g * get_global_transform() * Rect2(Vector2.ZERO, size)
	var ig: Rect2 = to_g * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	Reveal.draw_on_rim(_glow, cg, ig, Color(1.0, 0.22, 0.04, k))
	var tex := FxLayer.puff()
	for f: Dictionary in _flames:
		var u := float(f.age) / float(f.life)
		var r := float(f.r)
		var col := Color(1.0, 0.85, 0.45).lerp(Color(1.0, 0.25, 0.03), smoothstep(0.0, 0.6, u))
		_glow.draw_texture_rect(tex, Rect2(off + (f.p as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col.r, col.g, col.b, (1.0 - u) * 0.6))
	for s: Dictionary in _sparks:
		var u := float(s.age) / float(s.life)
		var a := smoothstep(0.0, 0.1, u) * (1.0 - u)
		_glow.draw_circle(s.p, 2.6 * a + 0.5, Color(1.0, 0.4, 0.08, 0.45 * a))
		_glow.draw_circle(s.p, 1.0, Color(1.0, 0.85, 0.5, 0.9 * a))
