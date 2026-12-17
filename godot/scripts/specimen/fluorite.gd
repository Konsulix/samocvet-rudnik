## Fluorite as a museum specimen (17.12, after Astra's amethyst — her lessons, our own code): a composed find, not a
## roll of cubes. Six looks, each with a leader, a few middles, a crowd of small cubes and a sugar of tiny ones:
##   brush     a big cube off the middle, middles beside and grown off its faces, a receding one behind
##   single    one big cube tipped on a small rock, cubelets clinging at its foot and perched on a face
##   stair     a cube built of cubes: sub-cubes grown out of its faces and edges in steps
##   scatter   a plate strewn with cubes of every size, one a little bigger
##   hopper    skeletal cubes, their faces stepping in towards their middles (Matryoshka's fluorite)
##   octa      octahedra, their corners cut by the cube (our "atypical habit")
## and a penetration twin for the leader when the gene says so.
## Every crystal is a convex solid cut by planes (the cube, its chamfered edges, its octahedral corners, each plane a
## touch off true): flat faces, each its own normal, no smoothed mesh to read as lacquer. Inside, the shader traces the
## eye's ray through the cube (shaders/fluorite.gdshader): colour zones by depth, the core, the phantom, the growth
## bands parallel to the faces, healed cleavage along the octahedron. Where neighbours crowd it a face is darker
## (exposure, as her contact shading). Units are hers (the stone about 1.2 across), one transform `xf` to ours.
extends RefCounted

const Batch := preload("res://scripts/specimen/astra/batch.gd")
const Agate := preload("res://scripts/specimen/astra/agate.gd")

## how big the crystals stand on the stone (the stone about 1.2 across: a cube is the find, the stone its stand)
const SZ := 2.05

enum Look { BRUSH, SINGLE, STAIR, SCATTER, HOPPER, OCTA }

var rng := RandomNumberGenerator.new()
var stone: Agate
var solid := Batch.new()   # every crystal (and the sugar), traced by the fluorite shader
var look := Look.BRUSH
var mirror := 1.0
## the crystals: [centre, basis, half size, kind] (kind 0 cube, 1 octahedron, 2 hopper, 3 quartz point)
var boxes := []
## each crystal's vertex range in `solid`
var ends := PackedInt32Array()
var marks := {}
var stone_mi: MeshInstance3D
var solid_mi: MeshInstance3D
var lead := 0
var rock_kind := 0
var twin := false
var octa := false

func _f(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi)

func _badge(key: String, p: Vector3, n: Vector3) -> void:
	if not marks.has(key): marks[key] = [p, n]

## opts: form (our layout: cluster, single, hopper, pile, columnar), twin, atypical, druzy; colours body, core (linear),
## zoned, phantom (0..1), clouds, ink, chlorite, hue (an anomaly's turn), rust (limonite on the stone)
func make(root: Node3D, seed_v: int, xf: Transform3D, opts := {}) -> void:
	rng.seed = seed_v ^ 0x2f6a91c3
	mirror = 1.0 if rng.randf() > 0.5 else -1.0
	var form := String(opts.get("form", "cluster"))
	twin = opts.get("twin", false)
	octa = opts.get("atypical", false)
	var a := rng.randf()
	if octa: look = Look.OCTA
	elif form == "hopper": look = Look.HOPPER
	elif form == "single": look = Look.STAIR if a < 0.3 else Look.SINGLE
	else: look = Look.SCATTER if a < 0.22 else Look.STAIR if a < 0.4 else Look.BRUSH
	if twin and look in [Look.SCATTER]: look = Look.BRUSH
	var span := _f(1.05, 1.3) if look != Look.SINGLE else _f(0.85, 1.0)
	if look == Look.SCATTER: span = _f(1.3, 1.45)
	# (playtest 17.12: a small dark lump under the crystals, "sitting on a coal") a plate, wider than they are, thin
	span *= 1.18
	stone = Agate.new(rng, span)
	stone.drop *= 0.62   # (thick: a lump of rock, not a stand)
	# the stone's kind on its own stream (the looks above stay as they were): 0 a cream limestone, 1 a buff dolomite,
	# 2 a white crust of small quartz, 3 a dark limestone, 4 a rusty ironstone
	var kr := RandomNumberGenerator.new()
	kr.seed = seed_v ^ 0x6c1e33a7
	var kw := [3.0, 2.0, 3.0, 1.0, 1.0]
	var pick := kr.randf() * 10.0
	rock_kind = 0
	while rock_kind < 4 and pick > kw[rock_kind]:
		pick -= kw[rock_kind]
		rock_kind += 1
	match look:
		Look.BRUSH: _brush()
		Look.SINGLE: _single()
		Look.STAIR: _stair()
		Look.SCATTER: _scatter()
		Look.HOPPER: _hoppers()
		Look.OCTA: _octas()
	_rim_crowd()
	_sugar(opts.get("druzy", false))
	_contacts()
	_stone_make(root, opts)
	solid.finish(root, "Fluorite", _material(opts))
	solid_mi = root.get_child(-1) as MeshInstance3D
	for mi: MeshInstance3D in [stone_mi, solid_mi]:
		mi.transform = xf

# ---- the solids ------------------------------------------------------------------------------------------------

## a convex solid of planes [normal, distance] (in the crystal's frame, half sizes 1): each plane's face is a big
## square in it cut by all the others; flat, its own normal
func _solid(planes: Array, c: Vector3, b: Basis, h: Vector3, kind: int, tint: Color) -> void:
	solid.frame = b * Basis.from_scale(h)   # (its scale in the frame: local_vertex places p * h)
	solid.rotation = b.get_rotation_quaternion()
	solid.origin = c
	solid.scale = 1.0
	solid.height = float(kind)
	var sc := h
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
			var p0 := poly[k]
			var p1 := poly[(k + 1) % poly.size()]
			_tri(mid, p0, p1, n, sc, tint)

## the triangle a, b, c of the unit solid (scaled by h into the crystal's frame), facing n; CUSTOM0 its point in the
## unit solid (the shader traces there), UV.y the crystal's size
func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, h: Vector3, tint: Color) -> void:
	var A := a * h
	var B := b * h
	var C := c * h
	var fn := (B - A).cross(C - A)
	if fn.length_squared() < 1e-14: return
	var wn := (solid.rotation * fn).normalized()
	var out := (solid.rotation * (n / h)).normalized()
	var order := [a, b, c] if wn.dot(out) < 0.0 else [a, c, b]   # (Godot: front faces wind clockwise)
	if wn.dot(out) < 0.0: wn = -wn
	var uv := Vector2(0, maxf(h.x, maxf(h.y, h.z)))
	# (through Batch's own method: a packed array pushed to from outside is copied whole every time)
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

## a fluorite cube's planes: six faces a touch off true, chamfered edges (dodecahedron) and cut corners (octahedron)
## — small but each catching the light its own way; `jit` how far a plane may stray
func _cube_planes(chamfer: float, corner: float, jit: float) -> Array:
	var ps := []
	for ax in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var n: Vector3 = (ax + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.35).normalized()
		ps.append([n, 1.0 + _f(-jit, jit)])
	if chamfer > 0.0:
		for i in 3:
			for s1 in [-1.0, 1.0]:
				for s2 in [-1.0, 1.0]:
					var n := Vector3.ZERO
					n[i] = s1
					n[(i + 1) % 3] = s2
					n = n.normalized()
					ps.append([n, 1.41421 * (1.0 - chamfer * _f(0.6, 1.4))])
	if corner > 0.0:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					ps.append([Vector3(sx, sy, sz).normalized(), 1.732 * (1.0 - corner * _f(0.5, 1.5))])
	return ps

func _octa_planes(cut: float, jit: float) -> Array:
	var ps := []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				ps.append([(Vector3(sx, sy, sz) + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.3).normalized(), 0.577 * (1.0 + _f(-jit, jit))])
	for ax in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		ps.append([ax, 1.0 - cut * _f(0.6, 1.4)])
	return ps

## a tint: seed, kind / 8, light (smaller crystals paler: less depth to colour them), exposure later
func _tint(kind: int, light := 1.0) -> Color:
	return Color(rng.randf(), kind / 8.0, light, 1.0)

## one crystal: a cube (or octahedron, hopper, quartz point) of half size `h` centred at `c`, turned `b`
func _crystal(c: Vector3, b: Basis, h: float, kind := 0, steps := true) -> int:
	var hv := Vector3(h, h, h) * Vector3(_f(0.94, 1.06), _f(0.94, 1.06), _f(0.94, 1.06))
	var tint := _tint(kind, clampf(h / 0.4, 0.25, 1.0))
	match kind:
		1:
			_solid(_octa_planes(_f(0.04, 0.22), 0.025), c, b, hv * 1.25, 1, tint)
		2:
			_hopper(c, b, hv, tint)
		3:
			_solid(_quartz_planes(), c, b, Vector3(h, h * _f(2.2, 3.2), h), 3, tint)
		_:
			var big := h > 0.12
			_solid(_cube_planes(_f(0.03, 0.07) if big else 0.05, _f(0.02, 0.05) if big else 0.0, 0.018 if big else 0.03), c, b, hv, 0, tint)
			if steps and big: _terraces(c, b, hv)
	var bh := hv * (1.25 if kind == 1 else 1.0)
	boxes.append([c, b, bh, kind, b.inverse(), bh.length()])
	ends.append(solid.positions.size())
	return boxes.size() - 1

## growth hillocks on a big cube's faces: a low square step or two near the middle of some faces, its own solid
func _terraces(c: Vector3, b: Basis, hv: Vector3) -> void:
	for ax in [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		if rng.randf() < 0.82: continue   # (17.12 playtest: a square on every face read as a frame in a frame)
		var lift := _f(0.003, 0.008)
		var s := _f(0.3, 0.7)
		var off := Vector3(_f(-0.25, 0.25), _f(-0.25, 0.25), _f(-0.25, 0.25)).slide(ax)
		var ctr: Vector3 = c + b * ((ax + off * (1.0 - s)) * hv - ax * hv * 0.05)
		var hh := hv * s
		hh = hh * (Vector3.ONE - ax.abs()) + ax.abs() * (hv.x * (0.05 + lift))
		var tint := _tint(0, 1.0)
		_solid(_cube_planes(0.45, 0.0, 0.004), ctr, b, hh, 0, tint)

## a skeletal cube: each face a stair of square frames stepping in towards its middle
func _hopper(c: Vector3, b: Basis, hv: Vector3, tint: Color) -> void:
	# the core block the stairs step down to, then frames: each a slab on the face, smaller and lower
	var core := 0.55
	_solid(_cube_planes(0.05, 0.03, 0.015), c, b, hv * core, 2, tint)
	var levels := 3
	for ax in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u: Vector3 = (Vector3.UP if absf(ax.y) < 0.5 else Vector3.RIGHT)
		var v: Vector3 = ax.cross(u)
		for k in levels:
			# a stair down into the face: frame k spans w0..w1 of the face, its top at `top`, solid down to the core
			var w0 := lerpf(1.0, 0.35, float(k) / levels)
			var w1 := lerpf(1.0, 0.35, float(k + 1) / levels)
			var top := lerpf(1.0, core + 0.06, float(k) / levels)
			var half_w := (w0 - w1) * 0.5 + 0.01
			for side in 4:
				var dirv: Vector3 = [u, -u, v, -v][side]
				var along: Vector3 = v if side < 2 else u
				var bar_c: Vector3 = ax * (top + core) * 0.5 + dirv * (w0 - half_w)
				var hh: Vector3 = ax.abs() * (top - core) * 0.5 + dirv.abs() * half_w + along.abs() * w0
				_solid(_cube_planes(0.0, 0.0, 0.006), c + b * (bar_c * hv), b, hh * hv, 2, tint)

func _quartz_planes() -> Array:
	var ps := []
	for i in 6:
		var a := i * TAU / 6.0
		ps.append([Vector3(cos(a), 0, sin(a)), 1.0 + _f(-0.08, 0.08)])
		ps.append([Vector3(cos(a), 0.62, sin(a)).normalized(), 0.84])
	ps.append([Vector3.DOWN, 0.3])
	return ps

# ---- placing ---------------------------------------------------------------------------------------------------

## a point on the stone's top (polar: a its bearing, r 0..1 out to the rim) and the top's normal there
func _ground(a: float, r: float) -> Array:
	var p: Vector3 = stone.surface(a, r)
	var e := 0.02
	var hx: float = stone.surface(a, r).y
	var px: Vector3 = stone.point(p.x + e, p.z)
	var mx: Vector3 = stone.point(p.x - e, p.z)
	var pz: Vector3 = stone.point(p.x, p.z + e)
	var mz: Vector3 = stone.point(p.x, p.z - e)
	var n := Vector3(-(px.y - mx.y) / (2 * e), 1.0, -(pz.y - mz.y) / (2 * e)).normalized()
	return [Vector3(p.x, hx, p.z), n]

func _ground_xz(x: float, z: float) -> Array:
	var r := sqrt((x * x) / (stone.width * stone.width) + (z * z) / (stone.depth * stone.depth))
	return _ground(atan2(z / stone.depth, x / stone.width), clampf(r, 0.0, 0.97))

## a turn for a cube standing on ground of normal n: a face, an edge or a corner down, tipped by `tip`
func _turn(n: Vector3, how: int, tip: float) -> Basis:
	var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _f(0, TAU))
	match how:
		1: b = b * Basis(Vector3.RIGHT, PI * 0.25 + _f(-0.15, 0.15))
		2: b = b * Basis(Vector3.RIGHT, 0.6155) * Basis(Vector3.FORWARD, PI * 0.25)
	return b * Basis(Vector3(_f(-1, 1), 0, _f(-1, 1)).normalized(), tip)

## sunk into the ground by `sink` of its half size
func _put(x: float, z: float, h: float, how: int, tip: float, sink: float, kind := 0) -> int:
	var g := _ground_xz(x, z)
	var n: Vector3 = g[1]
	var b := _turn(n, how, tip)
	var lift := 1.0 if how == 0 else 1.41 if how == 1 else 1.6
	var c: Vector3 = (g[0] as Vector3) + n * h * (lift - sink)
	return _crystal(c, b, h, kind)

## a cube grown out of another's face: its centre pushed out along that face, sunk in it
func _off(i: int, ax: Vector3, h: float, out := 0.55, slide := Vector3.ZERO) -> int:
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var p := c + b * ((ax + slide) * hv + ax * h * (out - 1.0) + ax * h)
	var tb := b * Basis(ax, _f(-0.35, 0.35))
	return _crystal(p, tb, h, int(boxes[i][3]) if int(boxes[i][3]) != 2 else 0)

func _leader(i: int) -> void:
	lead = i
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var front := Vector3.BACK
	_badge("phantom", c, front)
	_badge("zoned", c + front * hv.x * 0.85, front)
	if octa: _badge("atypical", c + b * Vector3(0.4, 0.4, 0.4) * hv, front)

## a penetration twin: the same cube through the first, turned 60 degrees about their shared body diagonal
func _twin_of(i: int) -> void:
	var c: Vector3 = boxes[i][0]
	var b: Basis = boxes[i][1]
	var hv: Vector3 = boxes[i][2]
	var d := (b * Vector3(1, 1, 1)).normalized()
	var tb := Basis(d, PI / 3.0) * b
	_crystal(c, tb, hv.x * _f(0.92, 1.0), int(boxes[i][3]), false)
	# the twin's corner that stands out on the viewer's side
	var best := c
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var p: Vector3 = c + tb * (Vector3(sx, sy, sz) * hv)
				if p.z + p.y * 0.5 > best.z + best.y * 0.5: best = p
	_badge("twin", best, (best - c).normalized())

# ---- the looks -------------------------------------------------------------------------------------------------

func _brush() -> void:
	var x0 := -mirror * _f(0.08, 0.22)
	var z0 := _f(-0.22, -0.05)
	var H := SZ * _f(0.3, 0.38)
	var m := _put(x0, z0, H, 2 if rng.randf() < 0.35 else 1 if rng.randf() < 0.5 else 0, _f(0.05, 0.25), _f(0.3, 0.45))
	_leader(m)
	if twin: _twin_of(m)
	# middles: one leaning against it, one grown out of its flank, one on the other side
	_put(x0 + mirror * _f(0.33, 0.45), z0 + _f(0.05, 0.2), H * _f(0.5, 0.68), rng.randi_range(0, 2), _f(0.1, 0.4), _f(0.3, 0.5))
	_off(m, Vector3.RIGHT * -mirror, H * _f(0.35, 0.5), 0.5, Vector3(0, _f(-0.3, 0.2), _f(-0.3, 0.3)))
	_put(x0 - mirror * _f(0.32, 0.42), z0 + _f(0.12, 0.28), H * _f(0.38, 0.55), rng.randi_range(0, 2), _f(0.1, 0.5), _f(0.3, 0.5))
	if rng.randf() < 0.6: _off(m, Vector3.UP, H * _f(0.22, 0.34), 0.45, Vector3(_f(-0.4, 0.4), 0, _f(-0.4, 0.4)))
	# interesting from behind: a receding one
	_put(_f(-0.15, 0.2), -stone.depth * _f(0.5, 0.65), H * _f(0.45, 0.62), rng.randi_range(0, 2), _f(0.1, 0.35), 0.4)
	# a front row of smaller ones, stepping down to the lip
	for i in rng.randi_range(3, 5):
		var a := _f(0.25, 0.75) * PI
		var g := Vector3(stone.width * cos(a) * _f(0.25, 0.7), 0, stone.depth * sin(a) * _f(0.35, 0.8))
		_put(g.x, g.z, H * _f(0.16, 0.3), rng.randi_range(0, 2), _f(0.1, 0.6), _f(0.25, 0.5))

func _single() -> void:
	var H := SZ * _f(0.3, 0.36)
	var m := _put(-mirror * _f(0.0, 0.1), _f(-0.12, 0.02), H, 2 if rng.randf() < 0.5 else 1, _f(0.05, 0.3), _f(0.35, 0.5))
	_leader(m)
	if twin: _twin_of(m)
	for i in rng.randi_range(2, 4):
		var ax: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP][rng.randi_range(0, 4)]
		_off(m, ax, H * _f(0.12, 0.22), 0.4, Vector3(_f(-0.6, 0.6), _f(-0.6, 0.6), _f(-0.6, 0.6)).slide(ax))
	for i in rng.randi_range(3, 6):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.45, 0.8), 0, stone.depth * sin(a) * _f(0.45, 0.85))
		_put(g.x, g.z, H * _f(0.1, 0.2), rng.randi_range(0, 2), _f(0.1, 0.6), 0.4)

## a cube built of cubes: out of its faces and edges grow sub-cubes, out of them smaller ones — a stepped tower
func _stair() -> void:
	var H := SZ * _f(0.27, 0.33)
	var m := _put(-mirror * _f(0.0, 0.15), _f(-0.15, 0.0), H, 0, _f(0.05, 0.2), 0.4)
	_leader(m)
	if twin: _twin_of(m)
	var gen := [m]
	for depth in 2:
		var next := []
		for i: int in gen:
			for ax in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				if rng.randf() < (0.35 if depth == 0 else 0.55): continue
				var hv: Vector3 = boxes[i][2]
				var s := hv.x * _f(0.45, 0.62)
				var slide := Vector3(_f(-0.5, 0.5), _f(-0.5, 0.5), _f(-0.5, 0.5)).slide(ax)
				var c: Vector3 = boxes[i][0]
				var b: Basis = boxes[i][1]
				var p: Vector3 = c + b * ((ax + slide) * hv + ax * s * 0.5)
				next.append(_crystal(p, b, s, 0, true))
		gen = next
	_put(stone.width * 0.5 * mirror, stone.depth * 0.3, H * 0.45, 1, 0.3, 0.4)
	_put(-stone.width * 0.4 * mirror, stone.depth * 0.45, H * 0.32, 2, 0.3, 0.4)

## a plate strewn with cubes: no tower, one a little bigger, the rest in a falling ladder of sizes
func _scatter() -> void:
	var H := SZ * _f(0.2, 0.25)
	var m := _put(-mirror * _f(0.05, 0.2), _f(-0.1, 0.1), H, rng.randi_range(0, 2), _f(0.1, 0.3), 0.35)
	_leader(m)
	if twin: _twin_of(m)
	var n := rng.randi_range(9, 14)
	for i in n:
		var a := (i + _f(-0.3, 0.3)) * TAU / n
		var r := _f(0.3, 0.88)
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		var s := H * pow(_f(0.0, 1.0), 1.6) * 0.75 + H * 0.15
		_put(g.x, g.z, s, rng.randi_range(0, 2), _f(0.05, 0.7), _f(0.25, 0.5))

func _hoppers() -> void:
	var H := SZ * _f(0.3, 0.38)
	var m := _put(-mirror * _f(0.05, 0.2), _f(-0.15, 0.0), H, rng.randi_range(0, 2), _f(0.05, 0.3), 0.35, 2)
	_leader(m)
	_badge("hopper", (boxes[m][0] as Vector3) + Vector3.BACK * H * 0.9, Vector3.BACK)
	for i in rng.randi_range(3, 5):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.4, 0.75), 0, stone.depth * sin(a) * _f(0.4, 0.8))
		_put(g.x, g.z, H * _f(0.25, 0.5), rng.randi_range(0, 2), _f(0.1, 0.5), 0.35, 2 if rng.randf() < 0.3 else 0)

func _octas() -> void:
	var H := SZ * _f(0.27, 0.33)
	var m := _put(-mirror * _f(0.05, 0.2), _f(-0.15, 0.0), H, 0, _f(0.1, 0.4), 0.5, 1)
	_leader(m)
	if twin: _twin_of(m)
	for i in rng.randi_range(4, 7):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.3, 0.8), 0, stone.depth * sin(a) * _f(0.3, 0.85))
		_put(g.x, g.z, H * _f(0.2, 0.55), 0, _f(0.1, 0.8), 0.5, 1)

## the ladder's lower rungs: a crowd of small cubes round the stone's lip and in the gaps
func _rim_crowd() -> void:
	var n := rng.randi_range(8, 14) if look != Look.SINGLE else rng.randi_range(5, 8)
	for i in n:
		var a := (i + _f(-0.4, 0.4)) * TAU / n
		var r := _f(0.55, 0.9)
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		var s := _f(0.05, 0.13)
		if _crowded(g, s): continue
		_put(g.x, g.z, s, rng.randi_range(0, 2), _f(0.1, 0.9), _f(0.3, 0.55), 1 if octa else 0)

func _crowded(g: Vector3, s: float) -> bool:
	for bx: Array in boxes:
		var c: Vector3 = bx[0]
		var hv: Vector3 = bx[2]
		if Vector2(c.x - g.x, c.z - g.z).length() < hv.x * 1.1 + s: return true
	return false

## the sugar: hundreds of tiny cubes in patches over the stone's top (a fluorite druse), a few milky quartz points,
## and with the druzy gene a dusting of points over the big cubes' faces
func _sugar(druzy: bool) -> void:
	# (17.12 playtest: little cubes strewn like spilt sugar) the small fluorite grows in nests — cubes of many sizes
	# grown into one another, most of a nest turned alike, thickest round the feet of the big crystals where they meet
	# the stone; on the open plate a few small nests, never a lone crumb
	for bx: Array in boxes.duplicate():
		var hv: Vector3 = bx[2]
		if hv.x < 0.15: continue
		var c: Vector3 = bx[0]
		var reach: float = (bx[5] as float) * 0.72
		var n := rng.randi_range(3, 5)
		var a0 := _f(0, TAU)
		for k in n:
			var a := a0 + (k + _f(-0.3, 0.3)) * TAU / n
			var g := _ground_xz(c.x + cos(a) * reach, c.z + sin(a) * reach)
			_nest(g[0], g[1], rng.randi_range(9, 16), _f(0.045, 0.075))
	for k in rng.randi_range(2, 4):
		for tries in 8:
			var a := _f(0, TAU)
			var r := _f(0.4, 0.85)
			var g := _ground(a, r)
			if _crowded(g[0], 0.08): continue
			_nest(g[0], g[1], rng.randi_range(5, 9), _f(0.028, 0.045))
			break
	# a white quartz crust: a fine glitter of its points over the plate
	if rock_kind == 2:
		for i in rng.randi_range(4, 6):
			var sector := _f(0, TAU)
			for j in rng.randi_range(30, 60):
				var g := _ground(sector + rng.randfn(0, 0.4), _f(0.4, 0.95))
				var s := _f(0.012, 0.03)
				if _inside(g[0], s): continue
				var b := Basis(Quaternion(Vector3.UP, g[1])) * Basis(Vector3.UP, _f(0, TAU)) * Basis(Vector3.RIGHT, _f(0, 0.5))
				_small((g[0] as Vector3) + (g[1] as Vector3) * s * 0.3, b, s, 3)

	if druzy:
		var big := boxes.size()
		for k in 260:
			var i := rng.randi_range(0, mini(big, 4) - 1)
			var c: Vector3 = boxes[i][0]
			var b: Basis = boxes[i][1]
			var hv: Vector3 = boxes[i][2]
			if hv.x < 0.1: continue
			var ax: Vector3 = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD][rng.randi_range(0, 4)]
			var p := c + b * ((ax + Vector3(_f(-0.85, 0.85), _f(-0.85, 0.85), _f(-0.85, 0.85)).slide(ax)) * hv)
			var s := _f(0.006, 0.016)
			_small(p, b * Basis(ax, _f(0, 1.0)), s, 3)
			if k == 0: _badge("druzy", p, (b * ax).normalized())

## a nest of small cubes about p on ground of normal n: the first the biggest, the rest smaller and grown into it and one
## another, some perched on their neighbours; most turned as the first (they grew in parallel), a few askew
func _nest(p: Vector3, n: Vector3, count: int, big: float) -> void:
	var on := Basis(Quaternion(Vector3.UP, n))
	var turn := on * Basis(Vector3.UP, _f(0, TAU)) * Basis(Vector3.RIGHT, _f(0, 0.5))
	var placed := []
	for k in count:
		var t := pow(rng.randf(), 1.6)
		var s := big if k == 0 else lerpf(big * 0.85, big * 0.28, t)
		var q: Vector3
		if k > 0 and placed.size() and rng.randf() < 0.35:
			var pr: Array = placed[rng.randi_range(0, placed.size() - 1)]
			q = (pr[0] as Vector3) + on * Vector3(_f(-1, 1), _f(0.5, 1.0), _f(-1, 1)) * float(pr[1]) * 0.9
		else:
			var off := on * Vector3(rng.randfn(0, 1), 0, rng.randfn(0, 1)) * big * (0.6 + 1.1 * t)
			var g := _ground_xz(p.x + off.x, p.z + off.z)
			q = (g[0] as Vector3) + (g[1] as Vector3) * s * _f(-0.15, 0.45)
		var b := turn if rng.randf() < 0.7 else turn * Basis(Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)).normalized(), _f(0.25, 0.9))
		_small(q, b, s, 1 if octa else 0)
		placed.append([q, s])

## a tiny crystal into the sugar (no exposure box of its own: it shades against the rest)
func _small(p: Vector3, b: Basis, s: float, kind: int) -> void:
	var tint := _tint(kind, 0.3)
	tint.a = exposure(p, b * Vector3.UP)
	if kind == 3:
		_solid([[Vector3.UP, 1.0], [Vector3.DOWN, 1.0], [Vector3.RIGHT, 1.0], [Vector3.LEFT, 1.0], [Vector3.BACK, 1.0], [Vector3.FORWARD, 1.0],
				[Vector3(1, 1, 0).normalized(), 1.0], [Vector3(-1, 1, 0).normalized(), 1.0], [Vector3(0, 1, 1).normalized(), 1.0], [Vector3(0, 1, -1).normalized(), 1.0]],
				p, b, Vector3(s * 0.7, s * 2.2, s * 0.7), 3, tint)
	elif kind == 1:
		_solid([[Vector3(1, 1, 1).normalized(), 0.577], [Vector3(-1, 1, 1).normalized(), 0.577], [Vector3(1, -1, 1).normalized(), 0.577], [Vector3(1, 1, -1).normalized(), 0.577],
				[Vector3(-1, -1, 1).normalized(), 0.577], [Vector3(-1, 1, -1).normalized(), 0.577], [Vector3(1, -1, -1).normalized(), 0.577], [Vector3(-1, -1, -1).normalized(), 0.577]],
				p, b, Vector3(s, s, s) * 1.25, 1, tint)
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

## how much light reaches a point with normal n, by how close the other crystals crowd it (hers, for boxes)
func exposure(p: Vector3, n: Vector3, ignore := -1) -> float:
	var shade := 0.0
	for i in boxes.size():
		if i == ignore: continue
		var bx: Array = boxes[i]
		var c: Vector3 = bx[0]
		var hv: Vector3 = bx[2]
		var width := 0.06 + hv.x * 0.7
		var dc := p - c
		var reach: float = bx[5] + width
		if dc.length_squared() > reach * reach: continue
		var q: Vector3 = (bx[4] as Basis) * dc
		var o := q.abs() - hv
		var dist := Vector3(maxf(o.x, 0), maxf(o.y, 0), maxf(o.z, 0)).length() + minf(maxf(o.x, maxf(o.y, o.z)), 0.0)
		if dist > width: continue
		var fall := 1.0 - smoothstep(-0.02, width, dist)
		shade += fall * (0.7 + 1.5 * maxf(0.0, n.dot(-dc.normalized())))
	return 0.25 + 0.75 / (1.0 + shade)

func _contacts() -> void:
	var owner := 0
	var cols := solid.tints
	for i in cols.size():
		while owner < ends.size() and i >= ends[owner]: owner += 1
		if owner >= ends.size(): break   # (the sugar: shaded as it was made)
		cols[i].a *= exposure(solid.positions[i], solid.normals[i], owner)
	solid.tints = cols

# ---- the stone and the materials -------------------------------------------------------------------------------

## the stone: her broken plate's shape (astra/agate.gd make, as she cut it), our own rock on it
## (shaders/fluorite_rock.gdshader): its palette, the scan only its grain; darker under and between the crystals.
## Built here, not by hers: its points are kept (reading a mesh back waits for the video chip)
var stone_pos := PackedVector3Array()
func _stone_make(root: Node3D, opts: Dictionary) -> void:
	var batch := Batch.new()
	var last := PackedVector3Array()
	var CR: int = Agate.CROWN
	var total: int = Agate.CROWN + Agate.WALL + Agate.SOLE
	var low := INF
	for bx: Array in boxes: low = minf(low, (bx[0] as Vector3).y - float(bx[5]))
	var lump := FastNoiseLite.new()
	lump.seed = rng.randi()
	lump.frequency = 0.9
	lump.fractal_octaves = 3
	for j in total + 1:
		var ring := PackedVector3Array()
		var cap := j == 0 or j == total
		for i in Agate.SLICES:
			var jitter := rng.randf_range(-0.25, 0.25)
			var bearing := TAU * (i + jitter + 0.42 * (j % 2)) / Agate.SLICES
			var y := j + (0.0 if cap else rng.randf_range(-0.27, 0.27))
			var rough := 0.0 if cap else rng.randf_range(-0.019, 0.019)
			# below the top the break is torn: deeper chips, and the underside lumpy
			if j > CR and not cap: rough += rng.randf_range(-0.035, 0.035) + 0.09 * lump.get_noise_2d(cos(bearing) * 3.0 + j * 0.15, sin(bearing) * 3.0)
			var pt: Vector3 = stone._slice(bearing, y, rough)
			if j > CR + Agate.WALL: pt.y -= 0.12 * (0.5 + 0.5 * lump.get_noise_2d(pt.x * 2.2, pt.z * 2.2)) * stone.width
			ring.push_back(pt)
		if j > 0:
			for i in Agate.SLICES:
				var a := last[i - 1]
				var b := last[i]
				var c := ring[i - 1]
				var d := ring[i]
				var shade := rng.randf_range(0.35, 0.65)
				# (how much light the crystals leave it, per triangle at its middle — only near them)
				var m1 := (a + b + c) / 3.0
				var m2 := (c + b + d) / 3.0
				var n1 := (b - a).cross(c - a)
				var n2 := (b - c).cross(d - c)
				var e1 := 1.0 if m1.y < low - 0.2 else exposure(m1, n1.normalized())
				var e2 := 1.0 if m2.y < low - 0.2 else exposure(m2, n2.normalized())
				batch.triangle(a, b, c, n1, Color(shade, float(j) / total, e1))
				batch.triangle(c, b, d, n2, Color(shade, float(j) / total, e2))
		last = ring
	stone.crown_faces = batch.positions.slice(0, 6 * Agate.SLICES * (CR + 1))
	stone_pos = batch.positions
	var m: ShaderMaterial = stone.material
	m.shader = load("res://shaders/fluorite_rock.gdshader")
	m.set_shader_parameter("stone", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("kind", rock_kind)
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
	m.set_shader_parameter("tint", opts.get("body", Color(0.3, 0.1, 0.5)))
	batch.finish(root, "Stone", m)
	stone_mi = root.get_child(-1) as MeshInstance3D

## a Geo of the stone's or the crystals' triangles (the builder reads every mesh's Geo), from the points kept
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
	m.shader = load("res://shaders/fluorite.gdshader")
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("body", opts.get("body", Color(0.3, 0.1, 0.5)))
	m.set_shader_parameter("core", opts.get("core", Color(0.1, 0.02, 0.3)))
	m.set_shader_parameter("zoned", float(opts.get("zoned", 0.0)))
	m.set_shader_parameter("phantom", float(opts.get("phantom", 0.0)))
	m.set_shader_parameter("clouds", float(opts.get("clouds", 0.0)))
	m.set_shader_parameter("ink", float(opts.get("ink", 0.0)))
	m.set_shader_parameter("chlorite", float(opts.get("chlorite", 0.0)))
	m.set_shader_parameter("hue_shift", float(opts.get("hue", 0.0)))
	return m

## the leader's own triangles (her units), for what lives "in the main crystal" and the callouts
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
