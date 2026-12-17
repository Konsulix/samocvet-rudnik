## Pyrite as a museum specimen (17.12, after Astra's amethyst and our fluorite — her lessons, our own code): a
## composed find, not a roll of brassy cubes. Six looks, each with a leader, a few middles, nests of small crystals at
## their feet and a scatter round the lip:
##   cluster   an intergrown group of cubes of every size, the leader off the middle, cubes grown through its faces
##   navajun   one near-perfect cube half sunk in a thick grey marl plate (Navajún), a cubelet or two beside it
##   pyrito    pyritohedra (pentagon dodecahedra) in a brush, the leader cut by small cube faces
##   sun       a "pyrite sun": a flat radiating disc on black shale, small cubes perched on it
##   octa      octahedra (our "atypical habit")
##   caviar    pyrite caviar: a plate crusted with a thousand tiny crystals, a few bigger ones standing out of it
## with the twin gene the leader is an iron cross (two pyritohedra through each other, a quarter turn apart).
## Every crystal is a convex solid cut by planes, each a touch off true: flat faces, each its own normal. The metal is
## drawn by its own shader (shaders/pyrite.gdshader): a brass mirror of the studio, the striations of each face
## perpendicular to its neighbours', tarnish in patches, darker where neighbours crowd it (exposure). Units are the
## fluorite's (the stone about 1.2 across), one transform `xf` to ours.
extends RefCounted

const Batch := preload("res://scripts/specimen/astra/batch.gd")

const SZ := 2.6

enum Look { CLUSTER, NAVAJUN, PYRITO, SUN, OCTA, CAVIAR }
const LOOK_N := ["cluster", "navajun", "pyrito", "sun", "octa", "caviar"]

var rng := RandomNumberGenerator.new()
var stone: Plate
var solid := Batch.new()
var disc := Batch.new()   # the sun's radiating disc (its own kind in the same shader)
var look := Look.CLUSTER
var mirror := 1.0
## the crystals: [centre, basis, half sizes, kind, inverse basis, reach] (kind 0 cube, 1 pyritohedron, 2 octahedron)
var boxes := []
var ends := PackedInt32Array()
var marks := {}
var stone_mi: MeshInstance3D
var solid_mi: MeshInstance3D
var disc_mi: MeshInstance3D
var lead := 0
var rock_kind := 0
var twin := false
var octa := false
var pyrito := false
## the sun's disc (centre, normal, radius) when there is one: its cubes perch on it, nothing else grows there
var sun_c := Vector3.ZERO
var sun_n := Vector3.UP
var sun_r := 0.0

## the plate: a massive block of rock (after her broken plate, astra/agate.gd, but our own: a flatter top, a thick
## body, rough broken walls and a chipped sole — her lip's waves read as a lettuce leaf under the brass's studio)
class Plate extends RefCounted:
	const SLICES := 96
	const CROWN := 14
	const WALL := 19
	const SOLE := 9
	var width: float
	var depth: float
	var drop: float
	var tilt: float
	var slope: float
	var bump: float
	var phase: float
	var lean: float
	var bed := FastNoiseLite.new()
	var chisel := FastNoiseLite.new()
	var crown_faces := PackedVector3Array()
	var material := ShaderMaterial.new()

	func _init(rng: RandomNumberGenerator, span: float, flat := 0.5) -> void:
		width = span
		depth = rng.randf_range(0.68, 0.84) * span
		drop = rng.randf_range(0.34, 0.44) * span
		tilt = rng.randf_range(-0.08, 0.08)
		slope = -rng.randf_range(0.04, 0.14) * (1.0 - flat)
		bump = rng.randf_range(0.04, 0.09) * (1.0 - flat * 0.6)
		phase = rng.randf_range(-PI, PI)
		lean = rng.randf_range(-0.1, 0.1)
		bed.seed = rng.randi()
		bed.frequency = 1.4
		bed.fractal_octaves = 3
		chisel.seed = rng.randi()
		chisel.frequency = 4.2
		chisel.fractal_octaves = 4

	func point(x: float, z: float) -> Vector3:
		return Vector3(x, slope * z + tilt * x + bump * bed.get_noise_2d(x, z), z)

	func rim(a: float, radius: float = 1.0) -> Vector3:
		var r := radius * (1.0 + 0.06 * sin(3 * a + phase) + 0.035 * sin(5 * a - phase) + 0.02 * sin(8 * a + 2.6 * phase))
		return point(width * cos(a) * r, depth * sin(a) * r)

	func surface(a: float, radius: float) -> Vector3:
		return _slice(a, CROWN * radius, 0.0)

	func _slice(a: float, level: float, rough: float) -> Vector3:
		var t := clampf((level - CROWN) / WALL, 0.0, 1.0)
		var s := clampf(1.0 - (level - CROWN - WALL) / SOLE, 0.0, 1.0)
		var radius := minf(1, level / CROWN) * s
		# the wall: down nearly straight, bulging a little mid-way, its broken face in big flat chips
		var lip := rim(a, radius * (1.0 + 0.04 * sin(PI * t * 0.8) - 0.3 * t * t))
		var fault := bed.get_noise_3d(lip.x * 0.8, t * 0.9, lip.z * 0.8)
		var facet := chisel.get_noise_3d(lip.x, t * 0.7, lip.z)
		var face := smoothstep(0.75, 1, radius)
		var p := lip + Vector3.DOWN * (drop * (1.0 + 0.12 * sin(phase + 2.0 * lip.x))) * t
		p += Vector3(cos(a), 0, sin(a)) * face * (0.07 * fault + 0.05 * facet + rough)
		p.x += lean * t
		p.y += 0.012 * facet * face + rough * 0.6 - 0.1 * (1.0 - s)
		return p

func sq(x: float) -> float:
	return x * x

func _f(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi)

func _badge(key: String, p: Vector3, n: Vector3) -> void:
	if not marks.has(key): marks[key] = [p, n]

## opts: form (our layout: cluster, single, pile, columnar), habit (cube / pyritohedron), twin, atypical, druzy,
## irid (tarnish film 0..1), rust (limonite), hue (an anomaly's turn), look (pin a look by name, for the tests)
func make(root: Node3D, seed_v: int, xf: Transform3D, opts := {}) -> void:
	rng.seed = seed_v ^ 0x51f3a7d9
	mirror = 1.0 if rng.randf() > 0.5 else -1.0
	var form := String(opts.get("form", "cluster"))
	twin = opts.get("twin", false)
	octa = opts.get("atypical", false)
	pyrito = String(opts.get("habit", "cube")) == "pyritohedron"
	var a := rng.randf()
	if octa: look = Look.OCTA
	elif form == "single": look = Look.NAVAJUN if a < 0.75 else Look.CLUSTER
	elif form == "pile": look = Look.CAVIAR if a < 0.5 else Look.SUN
	elif pyrito: look = Look.PYRITO
	else: look = Look.CLUSTER if a < 0.78 else Look.CAVIAR
	if opts.has("look"): look = LOOK_N.find(String(opts.look)) as Look
	if twin and look in [Look.SUN, Look.CAVIAR, Look.NAVAJUN]: look = Look.PYRITO
	if twin and look == Look.CLUSTER: pyrito = true
	var span := _f(1.1, 1.3)
	if look == Look.NAVAJUN: span = _f(1.0, 1.15)
	if look == Look.SUN: span = _f(1.3, 1.45)
	if look == Look.CAVIAR: span = _f(1.15, 1.3)
	span *= 1.06
	stone = Plate.new(rng, span, 0.85 if look == Look.NAVAJUN else 0.4)
	# a massive piece of rock, thicker than its crystals stand (not a biscuit): the marl of Navajún thickest
	if look == Look.NAVAJUN: stone.drop *= 1.1
	# a sun is shown face on: its slab's top tipped to the viewer
	if look == Look.SUN:
		stone.slope = -_f(0.5, 0.62)
		stone.bump *= 0.4
	# the stone's kind on its own stream: 0 a grey marl, 1 a blue-grey slate, 2 a white quartz crust, 3 a buff
	# limestone, 4 a black shale
	var kr := RandomNumberGenerator.new()
	kr.seed = seed_v ^ 0x2bd0c615
	var kw := [3.5, 3.5, 1.0, 1.5, 1.5]
	var pick := kr.randf() * 11.0
	rock_kind = 0
	while rock_kind < 4 and pick > kw[rock_kind]:
		pick -= kw[rock_kind]
		rock_kind += 1
	if look == Look.NAVAJUN: rock_kind = 0
	elif look == Look.SUN: rock_kind = 4
	match look:
		Look.CLUSTER: _cluster()
		Look.NAVAJUN: _navajun()
		Look.PYRITO: _pyritos()
		Look.SUN: _sun()
		Look.OCTA: _octas()
		Look.CAVIAR: _caviar()
	_rim_crowd()
	_nests(opts.get("druzy", false))
	_contacts()
	_stone_make(root, opts)
	var mat := _material(opts)
	solid.finish(root, "Pyrite", mat)
	solid_mi = root.get_child(-1) as MeshInstance3D
	var parts: Array = [stone_mi, solid_mi]
	if not disc.positions.is_empty():
		disc.finish(root, "PyriteSun", mat)
		disc_mi = root.get_child(-1) as MeshInstance3D
		parts.append(disc_mi)
	for mi: MeshInstance3D in parts:
		mi.transform = xf

# ---- the solids ------------------------------------------------------------------------------------------------

func _solid(planes: Array, c: Vector3, b: Basis, h: Vector3, kind: int, tint: Color) -> void:
	solid.frame = b * Basis.from_scale(h)
	solid.rotation = b.get_rotation_quaternion()
	solid.origin = c
	solid.scale = 1.0
	solid.height = float(kind)
	for i in planes.size():
		var n: Vector3 = planes[i][0]
		var d: float = planes[i][1]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := n.cross(u)
		var o := n * d
		var poly := PackedVector3Array([o + (u + v) * 4.0, o + (u - v) * 4.0, o + (-u - v) * 4.0, o + (-u + v) * 4.0])
		for j in planes.size():
			if j == i: continue
			poly = _clip(poly, planes[j][0], planes[j][1])
			if poly.size() < 3: break
		if poly.size() < 3: continue
		var mid := Vector3.ZERO
		for p in poly: mid += p
		mid /= poly.size()
		for k in poly.size():
			_tri(mid, poly[k], poly[(k + 1) % poly.size()], n, h, tint)

func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, h: Vector3, tint: Color) -> void:
	var A := a * h
	var B := b * h
	var C := c * h
	var fn := (B - A).cross(C - A)
	if fn.length_squared() < 1e-14: return
	var wn := (solid.rotation * fn).normalized()
	var out := (solid.rotation * (n / h)).normalized()
	var order := [a, b, c] if wn.dot(out) < 0.0 else [a, c, b]
	if wn.dot(out) < 0.0: wn = -wn
	var uv := Vector2(0, maxf(h.x, maxf(h.y, h.z)))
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

const AXES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

## a pyrite cube: six faces a hair off true (pyrite's are flat mirrors), thin bevels on some edges, now and then the
## octahedron's corners or the pyritohedron's small faces cutting it (the combinations real cubes show)
func _cube_planes(jit: float, bevel: float, octa_k: float, pyr_k: float) -> Array:
	var ps := []
	for ax: Vector3 in AXES:
		var n: Vector3 = (ax + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.25).normalized()
		ps.append([n, 1.0 + _f(-jit, jit)])
	if bevel > 0.0:
		for i in 3:
			for s1 in [-1.0, 1.0]:
				for s2 in [-1.0, 1.0]:
					if rng.randf() < 0.4: continue
					var n := Vector3.ZERO
					n[i] = s1
					n[(i + 1) % 3] = s2
					ps.append([n.normalized(), 1.41421 * (1.0 - bevel * _f(0.5, 1.5))])
	if octa_k > 0.0:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					ps.append([Vector3(sx, sy, sz).normalized(), 1.732 * (1.0 - octa_k * _f(0.6, 1.4))])
	if pyr_k > 0.0:
		ps.append_array(_pyr_planes(0.0, 1.118 * (1.0 - pyr_k)))
	return ps

## the pyritohedron's twelve pentagons: normals (0, ±1, ±h) and their cyclic turns (h = 1/2 for {210})
func _pyr_planes(jit: float, dist := 1.0) -> Array:
	var ps := []
	var hh := _f(0.45, 0.55)
	for perm in 3:
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var v := Vector3(0, s1, s2 * hh)
				if perm == 1: v = Vector3(s2 * hh, 0, s1)
				elif perm == 2: v = Vector3(s1, s2 * hh, 0)
				var n := (v + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.25).normalized()
				ps.append([n, dist * (1.0 + _f(-jit, jit))])
	return ps

func _octa_planes(cut: float, jit: float) -> Array:
	var ps := []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				ps.append([(Vector3(sx, sy, sz) + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.3).normalized(), 0.577 * (1.0 + _f(-jit, jit))])
	for ax: Vector3 in AXES:
		ps.append([ax, 1.0 - cut * _f(0.6, 1.4)])
	return ps

## a tint: seed, kind / 8, how much tarnish this crystal took (some crystals bright, some dulled), exposure later
func _tint(kind: int, dull := -1.0) -> Color:
	var t := dull if dull >= 0.0 else (rng.randf() * rng.randf())
	return Color(rng.randf(), kind / 8.0, t, 1.0)

## one crystal: a cube (or pyritohedron, octahedron) of half size `h` centred at `c`, turned `b`
func _crystal(c: Vector3, b: Basis, h: float, kind := 0, steps := true, perfect := false) -> int:
	var hv := Vector3(h, h, h) * (Vector3.ONE if perfect else Vector3(_f(0.93, 1.07), _f(0.93, 1.07), _f(0.93, 1.07)))
	var tint := _tint(kind, 0.05 if perfect else -1.0)
	var big := h > 0.1
	match kind:
		1:
			var ps := _pyr_planes(0.02 if big else 0.035)
			if big and rng.randf() < 0.5: ps.append_array(_cube_planes(0.01, 0.0, 0.0, 0.0).map(func(p: Array) -> Array: return [p[0], float(p[1]) * _f(0.9, 0.98)]))
			_solid(ps, c, b, hv, 1, tint)
		2:
			_solid(_octa_planes(_f(0.0, 0.18), 0.025), c, b, hv * 1.3, 2, tint)
		_:
			var jit := 0.004 if perfect else (0.012 if big else 0.025)
			_solid(_cube_planes(jit, 0.04 if big and not perfect else 0.0, _f(0.03, 0.12) if big and rng.randf() < 0.3 else 0.0,
				_f(0.06, 0.15) if big and rng.randf() < 0.22 else 0.0), c, b, hv, 0, tint)
			if steps and big and not perfect: _terraces(c, b, hv)
	var bh := hv * (1.3 if kind == 2 else 1.1 if kind == 1 else 1.0)
	boxes.append([c, b, bh, kind, b.inverse(), bh.length()])
	ends.append(solid.positions.size())
	return boxes.size() - 1

## growth steps on a big cube's faces: a low square plate near an edge of some faces, its own flat solid
func _terraces(c: Vector3, b: Basis, hv: Vector3) -> void:
	for ax: Vector3 in [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		if rng.randf() < 0.55: continue
		var s := _f(0.35, 0.75)
		var off := Vector3(_f(-0.6, 0.6), _f(-0.6, 0.6), _f(-0.6, 0.6)).slide(ax) * (1.0 - s)
		var ctr: Vector3 = c + b * ((ax + off) * hv - ax * hv * 0.04)
		var hh := hv * s
		hh = hh * (Vector3.ONE - ax.abs()) + ax.abs() * hv.x * _f(0.05, 0.09)
		_solid(_cube_planes(0.003, 0.0, 0.0, 0.0), ctr, b, hh, 0, _tint(0))

# ---- placing ---------------------------------------------------------------------------------------------------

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

## a turn for a crystal on ground of normal n: a face, an edge or a corner down, tipped by `tip`
func _turn(n: Vector3, how: int, tip: float) -> Basis:
	var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _f(0, TAU))
	match how:
		1: b = b * Basis(Vector3.RIGHT, PI * 0.25 + _f(-0.15, 0.15))
		2: b = b * Basis(Vector3.RIGHT, 0.6155) * Basis(Vector3.FORWARD, PI * 0.25)
	return b * Basis(Vector3(_f(-1, 1), 0, _f(-1, 1)).normalized(), tip)

func _put(x: float, z: float, h: float, how: int, tip: float, sink: float, kind := 0, perfect := false) -> int:
	var g := _ground_xz(x, z)
	var n: Vector3 = g[1]
	var b := _turn(n, how, tip)
	var lift := 1.0 if how == 0 or kind != 0 else 1.41 if how == 1 else 1.6
	var c: Vector3 = (g[0] as Vector3) + n * h * (lift - sink)
	return _crystal(c, b, h, kind, true, perfect)

## a crystal grown through another's face: its centre pushed out along that face, half sunk in it
func _off(i: int, ax: Vector3, h: float, out := 0.5, slide := Vector3.ZERO, kind := -1) -> int:
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var p := c + b * ((ax + slide) * hv + ax * h * out)
	var tb := b * Basis(Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)).normalized(), _f(0.2, 0.7))
	return _crystal(p, tb, h, int(boxes[i][3]) if kind < 0 else kind)

func _leader(i: int) -> void:
	lead = i
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var front := Vector3.BACK
	_badge("irid", c + b * Vector3(0.3, 0.6, 0.6) * hv, front)
	_badge("aurora", c + b * Vector3(0.3, 0.6, 0.6) * hv, front)
	_badge("anomaly", c + front * hv.x * 0.8, front)
	if octa: _badge("atypical", c + b * Vector3(0.35, 0.35, 0.35) * hv, front)

## an iron cross: the same pyritohedron through the first, a quarter turn about one of its fourfold axes
func _twin_of(i: int) -> void:
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var ax := (b * Vector3.UP).normalized()
	var tb := Basis(ax, PI * 0.5) * b
	_crystal(c, tb, hv.x / 1.1 * _f(0.95, 1.0), 1, false)
	var best := c
	for k in 24:
		var d := Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)).normalized()
		var p: Vector3 = c + tb * (d * hv)
		if p.z + p.y * 0.5 > best.z + best.y * 0.5: best = p
	_badge("twin", best, (best - c).normalized())

# ---- the looks -------------------------------------------------------------------------------------------------

## an intergrown group: the leader off the middle, cubes grown through its faces and through each other, middles
## leaning on it, one behind (interesting from the back), a front row stepping down to the lip
func _cluster() -> void:
	var kind := 1 if pyrito else 0
	var x0 := -mirror * _f(0.05, 0.2)
	var z0 := _f(-0.2, -0.05)
	var H := SZ * _f(0.2, 0.235)
	var m := _put(x0, z0, H, rng.randi_range(0, 2), _f(0.05, 0.3), _f(0.3, 0.45), kind)
	_leader(m)
	if twin: _twin_of(m)
	# cubes through its faces: pyrite's groups interpenetrate
	for ax: Vector3 in [Vector3.RIGHT * -mirror, Vector3.UP, Vector3.BACK, Vector3.RIGHT * mirror]:
		if rng.randf() < 0.3: continue
		_off(m, ax, H * _f(0.38, 0.62), _f(0.0, 0.35), Vector3(_f(-0.5, 0.5), _f(-0.5, 0.5), _f(-0.5, 0.5)).slide(ax))
	# middles leaning on it
	var mid := _put(x0 + mirror * _f(0.38, 0.5), z0 + _f(0.05, 0.22), H * _f(0.55, 0.72), rng.randi_range(0, 2), _f(0.1, 0.45), _f(0.3, 0.5), kind)
	if rng.randf() < 0.7: _off(mid, Vector3.UP, H * _f(0.25, 0.4), 0.15, Vector3(_f(-0.4, 0.4), 0, _f(-0.4, 0.4)))
	_put(x0 - mirror * _f(0.38, 0.48), z0 + _f(0.1, 0.3), H * _f(0.42, 0.6), rng.randi_range(0, 2), _f(0.1, 0.5), _f(0.3, 0.5), kind)
	_put(_f(-0.15, 0.2), -stone.depth * _f(0.5, 0.62), H * _f(0.5, 0.7), rng.randi_range(0, 2), _f(0.1, 0.35), 0.4, kind)
	for i in rng.randi_range(3, 5):
		var a := _f(0.25, 0.75) * PI
		var g := Vector3(stone.width * cos(a) * _f(0.3, 0.72), 0, stone.depth * sin(a) * _f(0.4, 0.8))
		_put(g.x, g.z, H * _f(0.16, 0.3), rng.randi_range(0, 2), _f(0.1, 0.6), _f(0.25, 0.5), kind)

## Navajún: one cube, as true as pyrite grows, half sunk face-up in a thick grey marl plate; a cubelet or two near it
func _navajun() -> void:
	var H := SZ * _f(0.16, 0.19)
	var how := 0 if rng.randf() < 0.45 else 1
	var m := _put(-mirror * _f(0.0, 0.08), _f(-0.08, 0.04), H, how, _f(0.03, 0.12), _f(0.55, 0.7) if how == 0 else _f(0.85, 1.0), 0, true)
	_leader(m)
	for i in rng.randi_range(1, 3):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.5, 0.8), 0, stone.depth * sin(a) * _f(0.5, 0.8))
		_put(g.x, g.z, H * _f(0.15, 0.32), rng.randi_range(0, 1), _f(0.02, 0.2), _f(0.45, 0.7), 0, rng.randf() < 0.5)

func _pyritos() -> void:
	pyrito = true
	var H := SZ * _f(0.25, 0.3)
	var m := _put(-mirror * _f(0.05, 0.18), _f(-0.18, -0.02), H, 0, _f(0.1, 0.4), 0.4, 1)
	_leader(m)
	if twin: _twin_of(m)
	_off(m, Vector3.RIGHT * mirror, H * _f(0.4, 0.55), 0.1, Vector3(0, _f(-0.3, 0.3), _f(-0.3, 0.3)))
	_put(-mirror * _f(0.35, 0.45), _f(0.05, 0.25), H * _f(0.5, 0.7), 0, _f(0.1, 0.6), 0.4, 1)
	_put(mirror * _f(0.3, 0.42), _f(0.12, 0.3), H * _f(0.4, 0.55), 0, _f(0.1, 0.6), 0.4, 1)
	_put(_f(-0.2, 0.2), -stone.depth * _f(0.5, 0.62), H * _f(0.55, 0.7), 0, _f(0.1, 0.5), 0.4, 1)
	for i in rng.randi_range(4, 7):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.35, 0.8), 0, stone.depth * sin(a) * _f(0.35, 0.85))
		_put(g.x, g.z, H * _f(0.15, 0.32), 0, _f(0.1, 0.8), 0.4, 1)

## a pyrite sun: thin radiating blades grown flat between shale beds, split open; a few small cubes on it
func _sun() -> void:
	var g := _ground_xz(-mirror * _f(0.0, 0.1), _f(-0.08, 0.05))
	sun_c = g[0]
	sun_n = g[1]
	sun_r = minf(stone.width, stone.depth) * _f(0.72, 0.82)
	var b := Basis(Quaternion(Vector3.UP, sun_n)) * Basis(Vector3.UP, _f(0, TAU))
	disc.frame = b
	disc.rotation = b.get_rotation_quaternion()
	# (above the rock's bumps under it: it lies on the split bed, not sunk in it)
	var top := -INF
	for k in 40:
		var aa := TAU * k / 40.0
		for rr: float in [0.3, 0.7, 1.0]:
			var pp: Vector3 = sun_c + b * Vector3(cos(aa), 0, sin(aa)) * sun_r * rr
			top = maxf(top, ((_ground_xz(pp.x, pp.z)[0]) as Vector3).y)
	sun_c.y = maxf(sun_c.y, top)
	disc.origin = sun_c
	disc.scale = 1.0
	disc.height = 3.0
	# rings out, a slight dome, the rim ragged by its own blades' lengths
	var SEG := 120
	var RINGS := 14
	var reach := PackedFloat32Array()
	var rimn := FastNoiseLite.new()
	rimn.seed = rng.randi()
	rimn.frequency = 0.08
	for i in SEG: reach.push_back(1.0 - 0.07 * (rimn.get_noise_1d(i) * 0.5 + 0.5) - 0.025 * pow(rng.randf(), 3.0))
	var tint := _tint(3, 0.75)
	for k in RINGS:
		var r0 := float(k) / RINGS
		var r1 := float(k + 1) / RINGS
		for i in SEG:
			var a0 := TAU * i / SEG
			var a1 := TAU * (i + 1) / SEG
			var q := func(r: float, a: float, i0: int) -> Vector3:
				var rr := r * reach[i0 % SEG]
				# the blades: every other spoke raised a little — the disc's radiating fibres as real ridges, catching the
				# light by turns; and a low step at every growth ring
				var ridge := (0.018 if i0 % 2 == 0 else 0.0) * rr * (0.7 + 0.6 * float((i0 * 7919) % 13) / 13.0)
				return Vector3(cos(a) * rr, 0.05 * (1.0 - rr * rr) + ridge + 0.006 * float(int(rr * 9.0) % 2), sin(a) * rr)
			var p00: Vector3 = q.call(r0, a0, i)
			var p10: Vector3 = q.call(r1, a0, i)
			var p01: Vector3 = q.call(r0, a1, i + 1)
			var p11: Vector3 = q.call(r1, a1, i + 1)
			for t: Array in [[p00, p10, p11], [p00, p11, p01]]:
				_dtri(t[0], t[1], t[2], tint)
	_badge("sun", sun_c + sun_n * 0.03 + (b * Vector3(0.4, 0, 0.3)) * sun_r, sun_n)
	# small cubes perched on it and round its rim (the leader one of them)
	var H := SZ * _f(0.08, 0.1)
	var m := -1
	for i in rng.randi_range(3, 6):
		var a := _f(0, TAU)
		var rr := sun_r * (_f(0.15, 0.6) if i < 2 else _f(0.95, 1.15))
		var p := sun_c + b * Vector3(cos(a) * rr, 0, sin(a) * rr)
		var gg := _ground_xz(p.x, p.z)
		var n: Vector3 = gg[1]
		var h := H * (_f(0.8, 1.1) if i == 0 else _f(0.35, 0.7))
		var y: float = sun_c.y + 0.01 + 0.06 * sun_r * (1.0 - sq(rr / sun_r)) if rr < sun_r else (gg[0] as Vector3).y
		var c := Vector3(p.x, y, p.z) + n * h * 0.65
		var k := _crystal(c, _turn(n, rng.randi_range(0, 2), _f(0.05, 0.4)), h, 0)
		if m < 0: m = k
	_leader(m)

## a triangle of the sun's disc: its points (the disc's unit frame) laid on the rock beneath, a hair above it, domed
func _dtri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var w := []
	for p: Vector3 in [a, b, c]:
		var flat: Vector3 = disc.origin + disc.frame * (Vector3(p.x, 0, p.z) * sun_r)
		var g := _ground_xz(flat.x, flat.z)
		w.append(Vector3(flat.x, (g[0] as Vector3).y + 0.012 + p.y * sun_r, flat.z))
	var A: Vector3 = w[0]
	var B: Vector3 = w[1]
	var C: Vector3 = w[2]
	var fn := (B - A).cross(C - A)
	if fn.length_squared() < 1e-14: return
	var wn := fn.normalized()
	var idx := [0, 1, 2]
	if wn.y < 0.0: wn = -wn
	else: idx = [0, 2, 1]
	var loc := [a, b, c]
	var q := disc.rotation
	for k: int in idx:
		var p: Vector3 = loc[k]
		disc.vertex(w[k], wn, tint, Vector2(0, sun_r))
		disc.optical.append_array([p.x, p.y, p.z, 3.0])
		disc.rotations.append_array([q.x, q.y, q.z, q.w])

func _octas() -> void:
	var H := SZ * _f(0.24, 0.28)
	var m := _put(-mirror * _f(0.05, 0.2), _f(-0.15, 0.0), H, 0, _f(0.1, 0.45), 0.5, 2)
	_leader(m)
	if twin: _twin_of(m)
	_off(m, Vector3.UP, H * _f(0.35, 0.5), 0.0, Vector3(_f(-0.3, 0.3), 0, _f(-0.3, 0.3)))
	for i in rng.randi_range(4, 7):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.3, 0.8), 0, stone.depth * sin(a) * _f(0.3, 0.85))
		_put(g.x, g.z, H * _f(0.2, 0.55), 0, _f(0.1, 0.8), 0.5, 2)

## pyrite caviar: the plate crusted all over with tiny crystals, a few bigger ones standing out of the crust
func _caviar() -> void:
	var H := SZ * _f(0.17, 0.2)
	var kind := 1 if pyrito else 0
	var m := _put(-mirror * _f(0.05, 0.2), _f(-0.12, 0.05), H, rng.randi_range(0, 2), _f(0.1, 0.4), 0.45, kind)
	_leader(m)
	if twin: _twin_of(m)
	for i in rng.randi_range(6, 9):
		var a := _f(0, TAU)
		var r := _f(0.25, 0.78)
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		if _crowded(g, H * 0.4): continue
		_put(g.x, g.z, H * _f(0.35, 0.7), rng.randi_range(0, 2), _f(0.1, 0.7), 0.45, kind)

func _rim_crowd() -> void:
	if look == Look.NAVAJUN: return
	var n := rng.randi_range(7, 12)
	for i in n:
		var a := (i + _f(-0.4, 0.4)) * TAU / n
		var r := _f(0.55, 0.9)
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		var s := _f(0.04, 0.1)
		if _crowded(g, s) or _on_sun(g): continue
		_put(g.x, g.z, s, rng.randi_range(0, 2), _f(0.1, 0.9), _f(0.3, 0.55), 2 if octa else 1 if pyrito and rng.randf() < 0.6 else 0)

func _crowded(g: Vector3, s: float) -> bool:
	for bx: Array in boxes:
		var c: Vector3 = bx[0]
		var hv: Vector3 = bx[2]
		if Vector2(c.x - g.x, c.z - g.z).length() < hv.x * 1.1 + s: return true
	return false

func _on_sun(p: Vector3) -> bool:
	return sun_r > 0.0 and Vector2(p.x - sun_c.x, p.z - sun_c.z).length() < sun_r * 1.02

## the nests: clusters of small crystals grown together at the feet of the big ones (thickest where the leader stands),
## a few nests out on the plate, a dusting round them; caviar's whole crust; druzy — tiny cubes over the big faces
func _nests(druzy: bool) -> void:
	var kind := 2 if octa else 1 if pyrito else 0
	var big := []
	for bx: Array in boxes.duplicate():
		if (bx[2] as Vector3).x >= 0.09: big.append(bx)
	for bx: Array in big:
		var c: Vector3 = bx[0]
		var lead_k := 1.6 if bx == boxes[lead] else 1.0
		# two or three nests at its foot, each a tight knot of grown-together cubelets
		for k in rng.randi_range(2, 3):
			var a := _f(0, TAU)
			var nc := Vector3(c.x, 0, c.z) + Vector3(cos(a), 0, sin(a)) * (bx[5] as float) * _f(0.7, 1.05)
			_nest(nc, int(_f(14, 26) * lead_k), _f(0.06, 0.1) * lead_k, kind, _f(0.018, 0.04))
	var out := rng.randi_range(2, 4) if look != Look.NAVAJUN else rng.randi_range(0, 1)
	for i in out:
		var a := _f(0, TAU)
		var r := _f(0.35, 0.85)
		_nest(Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r), rng.randi_range(10, 20), _f(0.05, 0.09), kind, _f(0.015, 0.035))
	if look == Look.CAVIAR:
		# the crust: the plate's top beaded all over, the beads bigger in patches
		for j in 1400:
			var a := _f(0, TAU)
			var r := sqrt(rng.randf()) * 0.95
			var g := _ground(a, r)
			var p: Vector3 = g[0]
			var s := _f(0.012, 0.028) * (1.0 + 0.8 * maxf(0.0, sin(a * 3.0 + r * 7.0)))
			if _inside(p, s): continue
			var b := Basis(Quaternion(Vector3.UP, g[1])) * Basis(Vector3.UP, _f(0, TAU)) * Basis(Vector3.RIGHT, _f(0, 0.9))
			_small(p + (g[1] as Vector3) * s * 0.35, b, s, kind)
	if druzy:
		for k in 220:
			var i := rng.randi_range(0, mini(boxes.size(), 4) - 1)
			var c: Vector3 = boxes[i][0]
			var b: Basis = boxes[i][1]
			var hv: Vector3 = boxes[i][2]
			if hv.x < 0.08: continue
			var ax: Vector3 = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD][rng.randi_range(0, 4)]
			var p := c + b * ((ax + Vector3(_f(-0.85, 0.85), _f(-0.85, 0.85), _f(-0.85, 0.85)).slide(ax)) * hv)
			var s := _f(0.006, 0.014)
			_small(p, b * Basis(ax, _f(0, 1.0)), s, 0)
			if k == 0: _badge("druzy", p, (b * ax).normalized())

## a nest: small crystals packed tight round a point, biggest in its middle, sunk into each other
func _nest(nc: Vector3, n: int, rad: float, kind: int, smax: float) -> void:
	for j in n:
		var a := _f(0, TAU)
		var d := pow(rng.randf(), 0.8) * rad
		var p0 := nc + Vector3(cos(a), 0, sin(a)) * d
		if _on_sun(p0): continue
		var g := _ground_xz(p0.x, p0.z)
		var p: Vector3 = g[0]
		var s := smax * lerpf(1.0, 0.35, d / rad) * _f(0.7, 1.1)
		if _inside(p, s * 0.4): continue
		var b := Basis(Quaternion(Vector3.UP, g[1])) * Basis(Vector3.UP, _f(0, TAU)) * Basis(Vector3.RIGHT, _f(0, 1.1))
		_small(p + (g[1] as Vector3) * s * 0.35, b, s, kind)

## a tiny crystal (no box of its own: it shades against the rest as it is made)
func _small(p: Vector3, b: Basis, s: float, kind: int) -> void:
	var tint := _tint(kind)
	tint.a = exposure(p, b * Vector3.UP)
	if kind == 1:
		var ps := []
		for perm in 3:
			for s1 in [-1.0, 1.0]:
				for s2 in [-1.0, 1.0]:
					var v := Vector3(0, s1, s2 * 0.5)
					if perm == 1: v = Vector3(s2 * 0.5, 0, s1)
					elif perm == 2: v = Vector3(s1, s2 * 0.5, 0)
					ps.append([v.normalized(), 1.0])
		_solid(ps, p, b, Vector3(s, s, s), 1, tint)
	elif kind == 2:
		_solid([[Vector3(1, 1, 1).normalized(), 0.577], [Vector3(-1, 1, 1).normalized(), 0.577], [Vector3(1, -1, 1).normalized(), 0.577], [Vector3(1, 1, -1).normalized(), 0.577],
				[Vector3(-1, -1, 1).normalized(), 0.577], [Vector3(-1, 1, -1).normalized(), 0.577], [Vector3(1, -1, -1).normalized(), 0.577], [Vector3(-1, -1, -1).normalized(), 0.577]],
				p, b, Vector3(s, s, s) * 1.25, 2, tint)
	else:
		_solid([[Vector3.UP, 1.0], [Vector3.DOWN, 1.0], [Vector3.RIGHT, 1.0], [Vector3.LEFT, 1.0], [Vector3.BACK, 1.0], [Vector3.FORWARD, 1.0]],
				p, b, Vector3(s, s, s), 0, tint)

func _inside(p: Vector3, s: float) -> bool:
	for bx: Array in boxes:
		var q: Vector3 = (bx[4] as Basis) * (p - (bx[0] as Vector3))
		var hv: Vector3 = bx[2]
		if absf(q.x) < hv.x + s and absf(q.y) < hv.y + s and absf(q.z) < hv.z + s: return true
	return false

# ---- contact shading -------------------------------------------------------------------------------------------

## how much light reaches a point with normal n, by how close the other crystals crowd it
func exposure(p: Vector3, n: Vector3, ignore := -1) -> float:
	var shade := 0.0
	for i in boxes.size():
		if i == ignore: continue
		var bx: Array = boxes[i]
		var c: Vector3 = bx[0]
		var hv: Vector3 = bx[2]
		var width := 0.05 + hv.x * 0.7
		var dc := p - c
		var reach: float = bx[5] + width
		if dc.length_squared() > reach * reach: continue
		var q: Vector3 = (bx[4] as Basis) * dc
		var o := q.abs() - hv
		var dist := Vector3(maxf(o.x, 0), maxf(o.y, 0), maxf(o.z, 0)).length() + minf(maxf(o.x, maxf(o.y, o.z)), 0.0)
		if dist > width: continue
		var fall := 1.0 - smoothstep(-0.02, width, dist)
		shade += fall * (0.7 + 1.5 * maxf(0.0, n.dot(-dc.normalized())))
	return 0.22 + 0.78 / (1.0 + shade)

func _contacts() -> void:
	var owner := 0
	var cols := solid.tints
	for i in cols.size():
		while owner < ends.size() and i >= ends[owner]: owner += 1
		if owner >= ends.size(): break
		cols[i].a *= exposure(solid.positions[i], solid.normals[i], owner)
	solid.tints = cols
	if not disc.tints.is_empty():
		var dc := disc.tints
		for i in dc.size(): dc[i].a = exposure(disc.positions[i], disc.normals[i])
		disc.tints = dc

# ---- the stone and the materials -------------------------------------------------------------------------------

var stone_pos := PackedVector3Array()
func _stone_make(root: Node3D, opts: Dictionary) -> void:
	var batch := Batch.new()
	var last := PackedVector3Array()
	var total: int = Plate.CROWN + Plate.WALL + Plate.SOLE
	var low := INF
	for bx: Array in boxes: low = minf(low, (bx[0] as Vector3).y - float(bx[5]))
	for j in total + 1:
		var ring := PackedVector3Array()
		var cap := j == 0 or j == total
		for i in Plate.SLICES:
			var jitter := rng.randf_range(-0.25, 0.25)
			var bearing := TAU * (i + jitter + 0.42 * (j % 2)) / Plate.SLICES
			var y := j + (0.0 if cap else rng.randf_range(-0.12, 0.12))
			# (the wall smoother than the fluorite's — under the brass's bright studio it read as crumpled foil — the broken
			# underside rough: chips bigger below the wall)
			var rough := 0.0 if cap else rng.randf_range(-0.008, 0.008) * (3.0 if j > Plate.CROWN + Plate.WALL else 1.0)
			ring.push_back(stone._slice(bearing, y, rough))
		if j > 0:
			for i in Plate.SLICES:
				var a := last[i - 1]
				var b := last[i]
				var c := ring[i - 1]
				var d := ring[i]
				var shade := rng.randf_range(0.35, 0.65)
				var m1 := (a + b + c) / 3.0
				var m2 := (c + b + d) / 3.0
				var n1 := (b - a).cross(c - a)
				var n2 := (b - c).cross(d - c)
				var e1 := 1.0 if m1.y < low - 0.2 else exposure(m1, n1.normalized())
				var e2 := 1.0 if m2.y < low - 0.2 else exposure(m2, n2.normalized())
				if sun_r > 0.0:
					if _on_sun(m1): e1 *= 0.85
					if _on_sun(m2): e2 *= 0.85
				batch.triangle(a, b, c, n1, Color(shade, float(j) / total, e1))
				batch.triangle(c, b, d, n2, Color(shade, float(j) / total, e2))
		last = ring
	stone.crown_faces = batch.positions.slice(0, 6 * Plate.SLICES * (Plate.CROWN + 1))
	stone_pos = batch.positions
	var m: ShaderMaterial = stone.material
	m.shader = load("res://shaders/pyrite_rock.gdshader")
	m.set_shader_parameter("stone", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("kind", rock_kind)
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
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
	m.shader = load("res://shaders/pyrite.gdshader")
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("film", float(opts.get("irid", 0.0)))
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
	m.set_shader_parameter("hue_shift", float(opts.get("hue", 0.0)))
	return m

func leader_mesh() -> ArrayMesh:
	var from := 0 if lead == 0 else ends[lead - 1]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = solid.positions.slice(from, ends[lead])
	arr[Mesh.ARRAY_NORMAL] = solid.normals.slice(from, ends[lead])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	lead_pos = arr[Mesh.ARRAY_VERTEX]
	return am
var lead_pos := PackedVector3Array()
