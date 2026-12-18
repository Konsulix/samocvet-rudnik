## Rock crystal as a museum specimen (17.12, after Astra's amethyst and our fluorite — her lessons, our code): a
## composed find, not a roll of prisms. Six looks, each with a leader, a few middles, a crowd and a sugar of points:
##   fan        a brush: the leader off the middle, middles fanning out from the same root, a receding one behind
##   pencil     one long slender point leaning on a pebble, a few small ones at its foot
##   cathedral  a tall leader standing up, a crown of near-parallel crystals round its foot, their tips stepping down
##   japan      a Japan-law twin: two flattened crystals at 84.5 degrees, a V (only with the twin gene)
##   sceptre    the leader's tip a fatter second growth on a thin stem (only with the sceptre gene)
##   hedgehog   points every way out of a dome of rock (the atypical habit)
## Every crystal is a convex solid of planes: six prism faces of uneven width, a thin chamfer on their edges, the cap's
## big r and small z rhombohedron faces in turn, each a touch off true — flat faces, no smoothed mesh to read as
## lacquer. Inside, the shader (shaders/quartz_body.gdshader) traces the eye's ray through the prism: a milky foot
## clearing to a water-clear tip (as quartz grows), veils, healed cracks with a rainbow, growth phantoms; what is
## behind is bent hard and blurred (ice, not a bottle). Contact shading as hers. Units hers (stone ~1.2 across).
extends RefCounted

const Batch := preload("res://scripts/specimen/astra/batch.gd")
const Agate := preload("res://scripts/specimen/astra/agate.gd")

enum Look { FAN, PENCIL, CATHEDRAL, JAPAN, SCEPTRE, HEDGEHOG }
const LOOK_N := ["fan", "pencil", "cathedral", "japan", "sceptre", "hedgehog"]

## the cap: r and z faces' normals lean 51.8 degrees off the axis (cos 0.618, sin 0.786)
const CN := 0.618
const CS := 0.786
## how big the crystals stand on the stone (the stone about 2.2 across: the crystals are the find, the stone their stand)
const QS := 2.15

var rng := RandomNumberGenerator.new()
var stone: Agate
var solid := Batch.new()
var look := Look.FAN
var mirror := 1.0
## the crystals: [foot, axis (unit), length, radius] — capsules for contact shading and keep-out
var caps := []
## each crystal's vertex range in `solid`
var ends := PackedInt32Array()
var marks := {}
var stone_mi: MeshInstance3D
var solid_mi: MeshInstance3D
var lead := 0
var stone_pos := PackedVector3Array()
var lead_pos := PackedVector3Array()
var pebble := false

func _f(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi)

func _badge(key: String, p: Vector3, n: Vector3) -> void:
	if not marks.has(key): marks[key] = [p, n]

## opts: form (our layout), twin, scepter, atypical, druzy; the shader's genes: phantom, chlorite, clouds, ink, rutile,
## zoned, film, hue, smoky (0..1, smoky quartz), tint (linear: the body's breath of colour), rust (limonite)
func make(root: Node3D, seed_v: int, xf: Transform3D, opts := {}) -> void:
	rng.seed = seed_v ^ 0x51a7c0de
	mirror = 1.0 if rng.randf() > 0.5 else -1.0
	var form := String(opts.get("form", "cluster"))
	var a := rng.randf()
	if opts.get("twin", false): look = Look.JAPAN
	elif opts.get("scepter", false): look = Look.SCEPTRE
	elif opts.get("atypical", false): look = Look.HEDGEHOG
	elif opts.has("look"): look = int(opts.look)
	elif form == "single": look = Look.PENCIL if a < 0.65 else Look.CATHEDRAL
	elif form == "columnar": look = Look.CATHEDRAL
	else: look = Look.FAN if a < 0.62 else Look.CATHEDRAL if a < 0.86 else Look.HEDGEHOG
	pebble = look == Look.PENCIL
	var span := _f(0.6, 0.72) if pebble else _f(0.85, 1.02)
	stone = Agate.new(rng, span)
	stone.drop *= 0.42 if not pebble else 0.6
	if look == Look.HEDGEHOG: stone.drop *= 1.4
	match look:
		Look.FAN: _fan()
		Look.PENCIL: _pencil()
		Look.CATHEDRAL: _cathedral()
		Look.JAPAN: _japan()
		Look.SCEPTRE: _sceptre()
		Look.HEDGEHOG: _hedgehog()
	_rim_crowd()
	_sugar(opts.get("druzy", false))
	_contacts()
	_stone_make(root, opts)
	solid.finish(root, "Quartz", _material(opts))
	solid_mi = root.get_child(-1) as MeshInstance3D
	for mi: MeshInstance3D in [stone_mi, solid_mi]:
		mi.transform = xf

# ---- the prism --------------------------------------------------------------------------------------------------

## one crystal: foot `f` (sunk in the rock), axis `ax`, length to the tip `L`, radius `r`; flat: squashed across
## (a Japan twin's plates); tip: how sharp the cap stands (1 the r/z faces as they are). Returns its index
func _crystal(f: Vector3, ax: Vector3, L: float, r: float, flat := 1.0, kind := 0, roll := -1.0) -> int:
	ax = ax.normalized()
	if roll < 0.0: roll = _f(0, TAU)
	var b := Basis(Quaternion(Vector3.UP, ax)) * Basis(Vector3.UP, roll)
	var h := Vector3(r, r, r * flat)
	var yt := L / r
	var ys := maxf(yt - CS / CN, 0.4)   # the shoulder: where the cap meets the prism
	var sink := 0.6
	var planes := []
	var big := r > 0.05
	var jit := 0.035 if big else 0.06
	for i in 6:
		var an := i * TAU / 6.0
		# uneven prism faces: some wide, some narrow (quartz's own)
		planes.append([Vector3(cos(an), 0, sin(an)), 1.0 + _f(-0.13, 0.1)])
		# the cap: big r faces and small z faces in turn, each a touch off true
		var cn := Vector3(CS * cos(an), CN, CS * sin(an)) + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit
		var dz := (0.0 if i % 2 == 0 else _f(0.18, 0.4)) + _f(-0.06, 0.06)
		planes.append([cn.normalized(), (CS + CN * ys) * cn.length() / cn.length() + dz * CN])
		if big:
			# a thin chamfer down the prism's edges, catching the light its own way
			var ae := an + TAU / 12.0
			planes.append([Vector3(cos(ae), 0, sin(ae)), 1.1547 * (1.0 - _f(0.015, 0.05))])
	planes.append([Vector3.DOWN, sink])
	solid.frame = b * Basis.from_scale(h)
	solid.rotation = b.get_rotation_quaternion()
	solid.origin = f
	solid.scale = 1.0
	solid.height = ys
	var tint := Color(rng.randf(), float(kind) / 8.0, clampf(r / 0.12, 0.25, 1.0), 1.0)
	for i in planes.size():
		var n: Vector3 = planes[i][0]
		var d: float = planes[i][1]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := n.cross(u)
		var o := n * d
		var big_q := yt + 4.0
		var poly := PackedVector3Array([o + (u + v) * big_q, o + (u - v) * big_q, o + (-u - v) * big_q, o + (-u + v) * big_q])
		for j in planes.size():
			if j == i: continue
			poly = _clip(poly, planes[j][0], planes[j][1])
			if poly.size() < 3: break
		if poly.size() < 3: continue
		var mid := Vector3.ZERO
		for p in poly: mid += p
		mid /= poly.size()
		for k in poly.size():
			_tri(mid, poly[k], poly[(k + 1) % poly.size()], n, h, tint, yt)
	caps.append([f, b * Vector3.UP, L, r * (1.0 if flat > 0.9 else 0.8), b])
	ends.append(solid.positions.size())
	return caps.size() - 1

func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, h: Vector3, tint: Color, yt: float) -> void:
	var A := a * h
	var B := b * h
	var C := c * h
	var fn := (B - A).cross(C - A)
	if fn.length_squared() < 1e-16: return
	var wn := (solid.rotation * fn).normalized()
	var out := (solid.rotation * (n / h)).normalized()
	var order := [a, b, c] if wn.dot(out) < 0.0 else [a, c, b]
	if wn.dot(out) < 0.0: wn = -wn
	var uv := Vector2(yt, maxf(h.x, h.z))
	for p: Vector3 in order:
		solid.local_vertex(p, wn, tint, uv)

func _clip(points: PackedVector3Array, n: Vector3, d: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if points.is_empty(): return out
	var prev := points[-1]
	var da := prev.dot(n) - d
	for p in points:
		var db := p.dot(n) - d
		if (da < 0.0) != (db < 0.0): out.push_back(prev.lerp(p, da / (da - db)))
		if db < 0.0: out.push_back(p)
		da = db
		prev = p
	return out

# ---- placing -----------------------------------------------------------------------------------------------------

func _ground(a: float, r: float) -> Array:
	var p: Vector3 = stone.surface(a, r)
	var e := 0.02
	var px: Vector3 = stone.point(p.x + e, p.z)
	var mx: Vector3 = stone.point(p.x - e, p.z)
	var pz: Vector3 = stone.point(p.x, p.z + e)
	var mz: Vector3 = stone.point(p.x, p.z - e)
	var n := Vector3(-(px.y - mx.y) / (2 * e), 1.0, -(pz.y - mz.y) / (2 * e)).normalized()
	return [p, n]

func _ground_xz(x: float, z: float) -> Array:
	var r := sqrt((x * x) / (stone.width * stone.width) + (z * z) / (stone.depth * stone.depth))
	return _ground(atan2(z / stone.depth, x / stone.width), clampf(r, 0.0, 0.97))

## a crystal standing out of the ground at (x, z): its axis the ground's normal leaned toward `dir` by `lean`
func _put(x: float, z: float, L: float, r: float, dir: Vector3, lean: float, kind := 0) -> int:
	var g := _ground_xz(x, z)
	# (the ground's slope only half: a druse grows up, toward the light, more than off its bed)
	var n: Vector3 = ((g[1] as Vector3) + Vector3.UP * 1.2).normalized()
	var ax := (n * cos(lean) + dir.slide(n).normalized() * sin(lean)).normalized() if dir.length() > 0.001 else n
	return _crystal((g[0] as Vector3) - ax * r * 0.15, ax, L, r, 1.0, kind)

## a direction leaning out from the middle, toward the viewer a little
func _out(x: float, z: float) -> Vector3:
	return Vector3(x, 0, z + 0.25).normalized() if Vector2(x, z).length() > 0.02 else Vector3(_f(-1, 1), 0, 1).normalized()

func _leader(i: int) -> void:
	lead = i
	var f: Vector3 = caps[i][0]
	var ax: Vector3 = caps[i][1]
	var L: float = caps[i][2]
	var r: float = caps[i][3]
	var front := Vector3.BACK
	var side := ax.cross(Vector3.RIGHT).normalized()
	if side.dot(front) < 0.0: side = -side
	var at := func(k: float, out := 0.9) -> Vector3: return f + ax * L * k + side * r * out
	_badge("phantom", at.call(0.55, 0.3), side)
	_badge("chlorite", at.call(0.45, 0.4), side)
	_badge("zoned", at.call(0.85, 0.6), side)
	_badge("rutile", at.call(0.4, 0.5), side)
	_badge("clouds", at.call(0.28, 0.6), side)
	_badge("inkspots", at.call(0.62, 0.5), side)
	_badge("irid", at.call(0.75, 1.0), side)
	_badge("aurora", at.call(0.75, 1.0), side)
	_badge("anomaly", at.call(0.5, 1.0), side)
	_badge("atypical", at.call(0.9, 0.6), side)

# ---- the looks ---------------------------------------------------------------------------------------------------

## a brush fanned out of one root: the leader leaning a little, the middles spreading like a hand's fingers
func _fan() -> void:
	var x0 := -mirror * _f(0.05, 0.18)
	var z0 := _f(-0.18, -0.04)
	var L := _f(1.05, 1.3) * QS
	var R := L * _f(0.16, 0.2)
	var m := _put(x0, z0, L, R, Vector3(mirror * 0.3, 0, 0.4), _f(0.08, 0.22))
	_leader(m)
	# the fingers: out of the same root, each further over, each shorter
	var n := rng.randi_range(3, 5)
	for i in n:
		var side := (-1.0 if i % 2 == 0 else 1.0) * mirror
		var step := 1.0 + floorf(i / 2.0)
		var dx := side * R * _f(0.9, 1.3) * step
		var k := _f(0.5, 0.78) / (0.85 + 0.25 * step)
		_put(x0 + dx, z0 + _f(-0.08, 0.1), L * k, R * k * _f(0.85, 1.05), Vector3(side, 0, 0.25), _f(0.3, 0.5) * step * 0.6 + 0.1)
	# interesting from behind: a receding one
	_put(_f(-0.15, 0.2), -stone.depth * _f(0.45, 0.6), L * _f(0.45, 0.6), R * 0.7, Vector3(0, 0, -1), _f(0.2, 0.45))
	# a front row stepping down to the lip
	for i in rng.randi_range(3, 5):
		var a := _f(0.2, 0.8) * PI
		var x := stone.width * cos(a) * _f(0.3, 0.75)
		var z := stone.depth * sin(a) * _f(0.4, 0.8)
		var k := _f(0.18, 0.34)
		_put(x, z, L * k, R * k * 1.1, _out(x, z), _f(0.25, 0.8))

## one long point leaning on a pebble, its foot sunk, a few small ones at its foot
func _pencil() -> void:
	var L := _f(0.95, 1.15) * QS
	var R := L * _f(0.11, 0.14)
	var dir := Vector3(mirror * _f(0.6, 1.0), 0, _f(0.2, 0.5))
	var g := _ground_xz(-mirror * stone.width * 0.32, _f(-0.1, 0.05))
	var tl := _f(0.55, 0.8)
	var ax := (Vector3.UP * cos(tl) + dir.normalized() * sin(tl)).normalized()
	var m := _crystal((g[0] as Vector3) - ax * R * 0.3, ax, L, R)
	_leader(m)
	for i in rng.randi_range(2, 4):
		var a := _f(0, TAU)
		var x := stone.width * cos(a) * _f(0.3, 0.8)
		var z := stone.depth * sin(a) * _f(0.3, 0.8)
		var k := _f(0.16, 0.3)
		_put(x, z, L * k, R * k * 1.4, _out(x, z), _f(0.2, 0.8))

## a tall leader standing up, a crown of near-parallel crystals round its foot, tips stepping down
func _cathedral() -> void:
	var x0 := -mirror * _f(0.0, 0.12)
	var z0 := _f(-0.15, 0.0)
	var L := _f(1.25, 1.5) * QS
	var R := L * _f(0.14, 0.17)
	var m := _put(x0, z0, L, R, Vector3(_f(-0.3, 0.3), 0, 0.3), _f(0.02, 0.1))
	_leader(m)
	var lax: Vector3 = caps[m][1]
	var n := rng.randi_range(6, 9)
	for i in n:
		var a := (i + _f(-0.3, 0.3)) * TAU / n
		var dist := R * _f(1.4, 2.1)
		var x := x0 + cos(a) * dist
		var z := z0 + sin(a) * dist * 0.8
		var k := _f(0.32, 0.68) * (0.75 if sin(a) > 0.3 else 1.0)   # (the front ones lower: the leader seen)
		var g := _ground_xz(x, z)
		var ax := (lax + Vector3(cos(a), 0, sin(a)) * _f(0.1, 0.28)).normalized()
		_crystal((g[0] as Vector3) - ax * R * 0.2, ax, L * k, R * k * _f(1.05, 1.3))
	for i in rng.randi_range(2, 4):
		var a := _f(0.15, 0.85) * PI
		var x := stone.width * cos(a) * _f(0.45, 0.8)
		var z := stone.depth * sin(a) * _f(0.45, 0.8)
		var k := _f(0.15, 0.28)
		_put(x, z, L * k, R * k * 1.2, _out(x, z), _f(0.3, 0.8))

## a Japan-law twin: two flattened crystals from one root, their axes 84.5 degrees apart, a V facing the viewer
func _japan() -> void:
	var g := _ground_xz(-mirror * _f(0.0, 0.1), _f(-0.1, 0.02))
	var L := _f(0.8, 0.95) * QS
	var R := L * _f(0.28, 0.33)
	var half := deg_to_rad(84.5) * 0.5
	var tilt := _f(-0.15, 0.15)
	var a1 := (Vector3.UP * cos(half + tilt) + Vector3.RIGHT * sin(half + tilt)).normalized()
	var a2 := (Vector3.UP * cos(half - tilt) + Vector3.LEFT * sin(half - tilt)).normalized()
	a1 = (a1 + Vector3.BACK * 0.12).normalized()
	a2 = (a2 + Vector3.BACK * 0.12).normalized()
	var foot: Vector3 = (g[0] as Vector3) + Vector3.UP * R * 0.15
	# (each plate turned so its flat faces the viewer: a roll with the flat axis z toward +Z)
	var m := _crystal(foot, a1, L, R, 0.38, 0, _f(-0.15, 0.15))
	_crystal(foot, a2, L * _f(0.88, 1.0), R * _f(0.9, 1.0), 0.38, 0, _f(-0.15, 0.15))
	_leader(m)
	_badge("twin", foot + Vector3.UP * L * 0.35 + Vector3.BACK * R * 0.5, Vector3.BACK)
	for i in rng.randi_range(4, 6):
		var a := _f(0, TAU)
		var x := stone.width * cos(a) * _f(0.35, 0.8)
		var z := stone.depth * sin(a) * _f(0.35, 0.8)
		var k := _f(0.16, 0.3)
		_put(x, z, L * k, R * k, _out(x, z), _f(0.3, 0.8))

## the leader's tip a fatter second growth on a thin stem; a couple of plain middles
func _sceptre() -> void:
	var x0 := -mirror * _f(0.0, 0.12)
	var z0 := _f(-0.12, 0.0)
	var L := _f(0.95, 1.15) * QS
	var R := L * _f(0.085, 0.1)
	var m := _put(x0, z0, L, R, Vector3(mirror, 0, 0.3), _f(0.05, 0.18))
	var f: Vector3 = caps[m][0]
	var ax: Vector3 = caps[m][1]
	var hk := _f(0.32, 0.42)
	var head := _crystal(f + ax * L * (1.0 - hk * 0.85), ax, L * hk, R * _f(1.6, 1.9), 1.0, 1)
	_leader(head)
	_badge("scepter", f + ax * L * 0.98 + Vector3.BACK * R * 2.0, Vector3.BACK)
	for i in 2:
		var side := (-1.0 if i == 0 else 1.0) * mirror
		_put(x0 + side * R * _f(2.6, 3.4), z0 + _f(-0.05, 0.12), L * _f(0.45, 0.62), R * _f(1.4, 1.8), Vector3(side, 0, 0.2), _f(0.25, 0.45))
	for i in rng.randi_range(3, 5):
		var a := _f(0.1, 0.9) * PI
		var x := stone.width * cos(a) * _f(0.35, 0.8)
		var z := stone.depth * sin(a) * _f(0.35, 0.8)
		var k := _f(0.15, 0.3)
		_put(x, z, L * k, R * k * 2.2, _out(x, z), _f(0.3, 0.8))

## points every way out of a dome: no leader standing tall, one bigger than the rest
func _hedgehog() -> void:
	var L := _f(0.7, 0.85) * QS
	var R := L * _f(0.14, 0.17)
	var m := _put(-mirror * _f(0.0, 0.1), _f(-0.05, 0.08), L, R, Vector3(mirror * 0.4, 0, 1), _f(0.25, 0.45))
	_leader(m)
	var n := rng.randi_range(14, 20)
	for i in n:
		var a := (i + _f(-0.35, 0.35)) * TAU / n
		var r := _f(0.15, 0.75)
		var x := stone.width * cos(a) * r
		var z := stone.depth * sin(a) * r
		var k := _f(0.35, 0.8)
		_put(x, z, L * k, R * k * _f(0.85, 1.1), Vector3(cos(a), 0, sin(a)), _f(0.35, 1.1))

## the ladder's lower rungs: small points round the stone's lip
func _rim_crowd() -> void:
	var n := rng.randi_range(7, 12) if not pebble else rng.randi_range(2, 4)
	for i in n:
		var a := (i + _f(-0.4, 0.4)) * TAU / n
		var r := _f(0.6, 0.92)
		var x := stone.width * cos(a) * r
		var z := stone.depth * sin(a) * r
		var L := _f(0.1, 0.24) * QS
		if _crowded(Vector3(x, 0, z), L * 0.25): continue
		_put(x, z, L, L * _f(0.18, 0.26), _out(x, z), _f(0.2, 1.0))

func _crowded(g: Vector3, s: float) -> bool:
	for c: Array in caps:
		var f: Vector3 = c[0]
		if Vector2(f.x - g.x, f.z - g.z).length() < float(c[3]) * 1.3 + s: return true
	return false

## the sugar: hundreds of tiny points in patches over the stone (a druse); with the druzy gene a dusting of them over
## the big crystals' prism faces too
func _sugar(druzy: bool) -> void:
	var patches := rng.randi_range(3, 6) if not pebble else 2
	for i in patches:
		var sector := (i + rng.randf()) * TAU / patches
		var sc := _f(0.7, 1.3)
		for j in rng.randi_range(30, 70):
			var a := sector + rng.randfn(0, 0.4)
			var g := _ground(a, _f(0.35, 0.96))
			var p: Vector3 = g[0]
			var s := sc * _f(0.008, 0.022)
			if _inside(p, s): continue
			var ax := ((g[1] as Vector3) + Vector3(_f(-1, 1), _f(-0.2, 0.5), _f(-1, 1)) * 0.6).normalized()
			_point(p - ax * s * 0.5, ax, s)
	if druzy:
		var big := mini(caps.size(), 4)
		for k in 220:
			var i := rng.randi_range(0, big - 1)
			var f: Vector3 = caps[i][0]
			var ax: Vector3 = caps[i][1]
			var L: float = caps[i][2]
			var r: float = caps[i][3]
			if r < 0.05: continue
			var a := _f(0, TAU)
			var side := (ax.cross(Vector3.RIGHT if absf(ax.x) < 0.9 else Vector3.UP).normalized()).rotated(ax, a)
			var p := f + ax * L * _f(0.2, 0.7) + side * r * 0.97
			var s := _f(0.005, 0.012)
			_point(p, (side + ax * 0.6).normalized(), s)
			if k == 0: _badge("druzy", p, side)

## a tiny quartz point for the sugar (shaded against the rest as it is made)
func _point(p: Vector3, ax: Vector3, s: float) -> void:
	var b := Basis(Quaternion(Vector3.UP, ax)) * Basis(Vector3.UP, _f(0, TAU))
	var planes := []
	for i in 6:
		var an := i * TAU / 6.0
		planes.append([Vector3(cos(an), 0, sin(an)), 1.0])
		planes.append([Vector3(CS * cos(an), CN, CS * sin(an)), CS + CN * 1.2])
	planes.append([Vector3.DOWN, 0.5])
	solid.frame = b * Basis.from_scale(Vector3(s, s, s))
	solid.rotation = b.get_rotation_quaternion()
	solid.origin = p
	solid.height = 1.2
	var tint := Color(rng.randf(), 1.0 / 8.0, 0.2, exposure(p, ax))
	for i in planes.size():
		var n: Vector3 = planes[i][0]
		var d: float = planes[i][1]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := n.cross(u)
		var o := n * d
		var poly := PackedVector3Array([o + (u + v) * 6.0, o + (u - v) * 6.0, o + (-u - v) * 6.0, o + (-u + v) * 6.0])
		for j in planes.size():
			if j == i: continue
			poly = _clip(poly, planes[j][0], planes[j][1])
			if poly.size() < 3: break
		if poly.size() < 3: continue
		for k in range(1, poly.size() - 1):
			_tri(poly[0], poly[k], poly[k + 1], n, Vector3(s, s, s), tint, 2.47)

func _inside(p: Vector3, s: float) -> bool:
	for c: Array in caps:
		var f: Vector3 = c[0]
		var ax: Vector3 = c[1]
		var t := clampf((p - f).dot(ax), 0.0, float(c[2]))
		if (f + ax * t).distance_to(p) < float(c[3]) * 1.05 + s: return true
	return false

# ---- contact shading ---------------------------------------------------------------------------------------------

## how much light reaches a point with normal n, by how close the other crystals crowd it (hers, for capsules)
func exposure(p: Vector3, n: Vector3, ignore := -1) -> float:
	var shade := 0.0
	for i in caps.size():
		if i == ignore: continue
		var c: Array = caps[i]
		var f: Vector3 = c[0]
		var ax: Vector3 = c[1]
		var L: float = c[2]
		var r: float = c[3]
		var v := p - f
		var delta := ax * clampf(ax.dot(v), 0.0, L) - v
		var width := 0.06 + r * 0.8
		if delta.length_squared() > (r + width) * (r + width): continue
		var dist := delta.length()
		var fall := 1.0 - smoothstep(r * 0.72, r + width, dist)
		var toward := maxf(0.0, n.dot(delta) / maxf(0.001, dist))
		shade += fall * (0.8 + 1.6 * toward)
	return 0.25 + 0.75 / (1.0 + shade)

func _contacts() -> void:
	var owner := 0
	var cols := solid.tints
	for i in cols.size():
		while owner < ends.size() and i >= ends[owner]: owner += 1
		if owner >= ends.size(): break   # (the sugar: shaded as it was made)
		cols[i].a *= exposure(solid.positions[i], solid.normals[i], owner)
	solid.tints = cols

# ---- the stone and the materials ---------------------------------------------------------------------------------

## the stone: her broken plate's shape, our own pale rock on it (shaders/quartz_rock.gdshader): quartzite, a banded
## matrix or an iron-stained one, the scan only its grain; darker under and between the crystals
func _stone_make(root: Node3D, opts: Dictionary) -> void:
	var batch := Batch.new()
	var last := PackedVector3Array()
	var total: int = Agate.CROWN + Agate.WALL + Agate.SOLE
	var low := INF
	for c: Array in caps: low = minf(low, (c[0] as Vector3).y)
	for j in total + 1:
		var ring := PackedVector3Array()
		var cap := j == 0 or j == total
		for i in Agate.SLICES:
			var jitter := rng.randf_range(-0.25, 0.25)
			var bearing := TAU * (i + jitter + 0.42 * (j % 2)) / Agate.SLICES
			var y := j + (0.0 if cap else rng.randf_range(-0.27, 0.27))
			ring.push_back(stone._slice(bearing, y, 0.0 if cap else rng.randf_range(-0.019, 0.019)))
		if j > 0:
			for i in Agate.SLICES:
				var a := last[i - 1]
				var b := last[i]
				var c := ring[i - 1]
				var d := ring[i]
				var shade := rng.randf_range(0.35, 0.65)
				var m1 := (a + b + c) / 3.0
				var m2 := (c + b + d) / 3.0
				var n1 := (b - a).cross(c - a)
				var n2 := (b - c).cross(d - c)
				var e1 := 1.0 if m1.y < low - 0.25 else exposure(m1, n1.normalized())
				var e2 := 1.0 if m2.y < low - 0.25 else exposure(m2, n2.normalized())
				batch.triangle(a, b, c, n1, Color(shade, float(j) / total, e1))
				batch.triangle(c, b, d, n2, Color(shade, float(j) / total, e2))
		last = ring
	stone.crown_faces = batch.positions.slice(0, 6 * Agate.SLICES * (Agate.CROWN + 1))
	stone_pos = batch.positions
	var m: ShaderMaterial = stone.material
	m.shader = load("res://shaders/quartz_rock.gdshader")
	m.set_shader_parameter("stone", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("kind", int(opts.get("rock_kind", rng.randi_range(0, 2))))
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
	m.set_shader_parameter("silver", float(opts.get("silver", 0.0)))
	m.set_shader_parameter("seed", rng.randf())
	batch.finish(root, "Stone", m)
	stone_mi = root.get_child(-1) as MeshInstance3D

static func geo_of(pos: PackedVector3Array) -> Geo:
	var g := Geo.new()
	g.v = pos
	var ix := PackedInt32Array()
	ix.resize(pos.size())
	for i in pos.size(): ix[i] = i
	g.idx = ix
	return g

func _material(opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/quartz_body.gdshader")
	m.render_priority = 2
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("tint", opts.get("tint", Color(0.93, 0.95, 1.0)))
	for k in ["phantom", "chlorite", "clouds", "ink", "rutile", "zoned", "film", "smoky", "rust"]:
		m.set_shader_parameter(k, float(opts.get(k, 0.0)))
	m.set_shader_parameter("hue_shift", float(opts.get("hue", 0.0)))
	m.set_shader_parameter("milk_k", float(opts.get("milk", 1.0)))
	return m

## the leader's own triangles, for what lives "in the main crystal" and the callouts — in the crystal's own frame
## (lead_frame places it): its box is the crystal's, so what is scattered in that box (gold flecks) is in the crystal
var lead_frame := Transform3D.IDENTITY
func leader_mesh() -> ArrayMesh:
	var from := 0 if lead == 0 else ends[lead - 1]
	var b: Basis = caps[lead][4]
	lead_frame = Transform3D(b, caps[lead][0])
	var inv := lead_frame.affine_inverse()
	var pos := solid.positions.slice(from, ends[lead])
	var nrm := solid.normals.slice(from, ends[lead])
	for i in pos.size():
		pos[i] = inv * pos[i]
		nrm[i] = b.inverse() * nrm[i]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	lead_pos = arr[Mesh.ARRAY_VERTEX]
	return am
