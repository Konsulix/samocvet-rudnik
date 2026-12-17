## Calcite as a museum specimen (17.12, by the lessons of Astra's amethyst and our fluorite): a composed find, a leader,
## middles, nests of small ones at their feet and a dusting of tiny ones — not a roll of crystals. Its looks:
##   brush      dogtooth scalenohedra fanned out of the plate, a tall leader off the middle
##   crust      a crust of dogteeth over the plate, two or three standing out of it ("pёсья зубчатка")
##   nailhead   short six-sided prisms under low flat caps, standing in a crowd
##   stack      cleavage rhombs grown on one another in parallel steps (Iceland spar likes this one)
##   butterfly  two dogteeth from one foot in a V (the twin gene)
##   urchin     a half ball of dogteeth radiating from a point (the atypical habit)
## Every crystal is a convex solid cut by planes, each plane a touch off true: flat faces, no smoothed mesh to read as
## lacquer. Inside, shaders/calcite.gdshader traces the eye's ray through the same solid (its planes are the shader's):
## growth zones, a phantom, a milky foot under a clear tip, cleavage sheets catching a rainbow, Iceland spar's doubled
## edges. Units are the fluorite's (the stone about 1.2 across), one transform `xf` to ours.
extends RefCounted

const Batch := preload("res://scripts/specimen/astra/batch.gd")
const Agate := preload("res://scripts/specimen/astra/agate.gd")

## what of our genes the calcite body shows itself (the builder leaves the rest to its own layer)
const SHOWN := ["twin", "phantom", "zoned", "atypical", "druzy", "inkspots", "clouds", "chlorite", "limonite", "anomaly", "irid", "aurora"]
## the legends that live round the find, not in its glass (those in the glass keep our old body)
const FX_OK := ["jellyfish", "fireflies", "flutter"]

const SZ := 3.1
## the plane sets: the scalenohedron's faces alternate in reach (ditrigonal), its lower half offset by 30 degrees
const K_ALT := 0.8
const LOW := 0.55
const RH := 0.7027   # sin of the cleavage rhomb's face to the c axis (44.6 degrees)
const RC := 0.7115
const NAIL_TOP := 0.55
const NAIL_LOW := 1.4
const NAIL_T := 0.4942   # tan(26.3), the flat cap's slope

enum Look { BRUSH, CRUST, NAILHEAD, STACK, BUTTERFLY, URCHIN }
const LOOK_N := ["brush", "crust", "nailhead", "stack", "butterfly", "urchin"]

## its own colours (sRGB): body, core, how clear (Iceland spar), how milky, weight
const PALETTE := [
	[0xf2f1ec, 0xd8dde0, 1.0, 0.05, 2.5],   # Iceland spar, water-clear
	[0xf7c872, 0xd88a2c, 0.25, 0.15, 3.0],   # honey
	[0xf4efe6, 0xffffff, 0.0, 0.8, 2.0],    # milky white
	[0xf6bccb, 0xe0789a, 0.15, 0.25, 1.2],  # pink, manganoan
	[0xf6a95a, 0xd8701e, 0.15, 0.2, 1.0],   # orange
	[0xd8e8c8, 0xa0c088, 0.4, 0.3, 0.5],    # a pale green
]

var rng := RandomNumberGenerator.new()
var stone: Agate
var solid := Batch.new()
var look := Look.BRUSH
var mirror := 1.0
## the crystals: [centre, basis, box half size, kind, inverse basis, reach]; kind 0 scaleno, 1 rhomb, 2 nailhead
var boxes := []
var ends := PackedInt32Array()
var marks := {}
var stone_mi: MeshInstance3D
var solid_mi: MeshInstance3D
var lead := 0
var rock_kind := 0
var habit := 0
var stone_pos := PackedVector3Array()
var lead_pos := PackedVector3Array()
var body := Color()
var core := Color()
var clear := 0.0
var milky := 0.0

func _f(lo: float, hi: float) -> float:
	return rng.randf_range(lo, hi)

func _badge(key: String, p: Vector3, n: Vector3) -> void:
	if not marks.has(key): marks[key] = [p, n]

## opts: form, habit ("scaleno", "rhomb", "nailhead"), twin, atypical, druzy; anomaly_col (linear) when the stone grew
## in a colour not its own; zoned, phantom, clouds, ink, chlorite, rust, film
func make(root: Node3D, seed_v: int, xf: Transform3D, opts := {}) -> void:
	rng.seed = seed_v ^ 0x51c3a7e1
	mirror = 1.0 if rng.randf() > 0.5 else -1.0
	var form := String(opts.get("form", "cluster"))
	var hab := String(opts.get("habit", "scaleno"))
	var a := rng.randf()
	if opts.get("twin", false): look = Look.BUTTERFLY
	elif opts.get("atypical", false): look = Look.URCHIN if a < 0.6 else Look.NAILHEAD
	elif hab == "rhomb": look = Look.STACK
	elif hab == "nailhead": look = Look.NAILHEAD
	elif form == "pile": look = Look.CRUST
	elif form == "single": look = Look.BRUSH if a < 0.6 else Look.STACK
	else: look = Look.CRUST if a < 0.4 else Look.BRUSH
	habit = 1 if look == Look.STACK else 2 if look == Look.NAILHEAD else 0
	# its colour on its own stream
	var cr := RandomNumberGenerator.new()
	cr.seed = seed_v ^ 0x1b873593
	# the colour the species' palette gave it (SpecLooks.calcite: white, honey, pink — the awards read that pick),
	# each in its own shades: a white Iceland spar or milky, a honey honey or orange, a pink pink
	var pal_i := int(opts.get("pal", 0))
	var pi_ := 2
	if pal_i == 1: pi_ = 1 if cr.randf() < 0.65 else 4
	elif pal_i == 2: pi_ = 3
	else:
		pi_ = 0 if cr.randf() < (0.6 if look == Look.STACK else 0.45) else 2
		if cr.randf() < 0.08: pi_ = 5
	var pal: Array = PALETTE[pi_]
	body = Color.hex(int(pal[0]) << 8 | 0xff).srgb_to_linear()
	core = Color.hex(int(pal[1]) << 8 | 0xff).srgb_to_linear()
	clear = float(pal[2])
	milky = float(pal[3])
	if opts.has("anomaly_col"):
		body = opts.anomaly_col
		core = body * 0.6
		clear = 0.1
	var span := _f(0.78, 0.9)
	if look == Look.CRUST: span = _f(0.9, 1.02)
	if look == Look.STACK: span = _f(0.85, 0.98)
	if look == Look.NAILHEAD: span = _f(0.88, 1.0)
	stone = Agate.new(rng, span)
	# a massive plate, thicker than the fluorite's
	stone.drop *= 0.42
	# the rock its genome chose (Glass Half Full reads it: calcite on limestone), in our own palette
	var kr := RandomNumberGenerator.new()
	kr.seed = seed_v ^ 0x2545f491
	match String(opts.get("rock", "limestone")):
		"limestone", "gypsum", "marl": rock_kind = 0 if kr.randf() < 0.75 else 1
		"basalt", "lava": rock_kind = 2
		"slate", "shale", "black_shale": rock_kind = 3
		"ironstone": rock_kind = 4
		_: rock_kind = 1
	match look:
		Look.BRUSH: _brush(form == "single")
		Look.CRUST: _crust()
		Look.NAILHEAD: _nailheads()
		Look.STACK: _stack()
		Look.BUTTERFLY: _butterfly()
		Look.URCHIN: _urchin()
	_nests()
	_sugar(opts.get("druzy", false))
	_contacts()
	_stone_make(root, opts)
	solid.finish(root, "Calcite", _material(opts))
	solid_mi = root.get_child(-1) as MeshInstance3D
	for mi: MeshInstance3D in [stone_mi, solid_mi]:
		mi.transform = xf

# ---- the solids ------------------------------------------------------------------------------------------------

## the unit solid's planes, as the shader has them: [n, d] with n normalised (its plane n·p = d)
static func unit_planes(kind: int) -> Array:
	var ps := []
	match kind:
		1:
			for k in 3:
				var a := k * TAU / 3.0
				var n := Vector3(RH * cos(a), RC, RH * sin(a))
				ps.append([n, 1.0])
				ps.append([-n, 1.0])
		2:
			for i in 6:
				var a := i * TAU / 6.0
				ps.append([Vector3(cos(a), 0, sin(a)), 1.0])
			ps.append([Vector3.DOWN, NAIL_LOW])
			for k in 3:
				var b := PI / 6.0 + k * TAU / 3.0
				var n := Vector3(NAIL_T * cos(b), 1.0, NAIL_T * sin(b)) / NAIL_TOP
				ps.append([n.normalized(), 1.0 / n.length()])
		_:
			for i in 6:
				var a := i * TAU / 6.0
				var k := 1.0 if i % 2 == 0 else K_ALT
				var n := Vector3(k * cos(a), 1.0, k * sin(a))
				ps.append([n.normalized(), 1.0 / n.length()])
				var a2 := a + PI / 6.0
				var k2 := K_ALT if i % 2 == 0 else 1.0
				var n2 := Vector3(k2 * cos(a2), -1.0 / LOW, k2 * sin(a2))
				ps.append([n2.normalized(), 1.0 / n2.length()])
	return ps

## a convex solid of planes: each plane's face a big square cut by all the others; flat, its own normal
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
		var poly := PackedVector3Array([o + (u + v) * 6.0, o + (u - v) * 6.0, o + (-u - v) * 6.0, o + (-u + v) * 6.0])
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

## a crystal's planes: the unit solid's, each a touch off true; a big dogtooth's tip blunted by three small rhomb
## faces (as real ones end), a rhomb's edges and a nailhead's rim faintly bevelled
func _planes(kind: int, jit: float, big: bool) -> Array:
	var ps := []
	for e: Array in unit_planes(kind):
		var n: Vector3 = e[0]
		ps.append([(n + Vector3(_f(-1, 1), _f(-1, 1), _f(-1, 1)) * jit * 0.3).normalized(), float(e[1]) * (1.0 + _f(-jit, jit))])
	if big:
		match kind:
			0:
				var t := _f(0.86, 0.95)
				for k in 3:
					var a := k * TAU / 3.0 + _f(-0.1, 0.1)
					ps.append([Vector3(RH * cos(a), RC, RH * sin(a)), RC * t])
			1:
				# a rhomb's sharp corners just touched (the three side ones nicked)
				for k in 3:
					var a := k * TAU / 3.0 + PI / 3.0
					if rng.randf() < 0.5: ps.append([Vector3(cos(a), -0.2, sin(a)).normalized(), _f(1.12, 1.2)])
			2:
				for i in 6:
					var a := i * TAU / 6.0 + PI / 6.0
					ps.append([Vector3(cos(a) * 0.95, 0.31, sin(a) * 0.95).normalized(), _f(0.97, 1.0)])
	return ps

## a tint: seed, kind / 8, light (smaller crystals paler), exposure later
func _tint(kind: int, light := 1.0) -> Color:
	return Color(rng.randf(), kind / 8.0, light, 1.0)

## the box (half size) a unit solid of kind fills, for exposure and overlap
static func box_of(kind: int) -> Vector3:
	match kind:
		1: return Vector3(1.15, 1.15, 1.15)
		2: return Vector3(1.05, (NAIL_TOP + NAIL_LOW) * 0.5, 1.05)
	return Vector3(1.0, 0.78, 1.0)

## one crystal of kind at c, turned b, scaled h (its unit solid times h)
func _crystal(c: Vector3, b: Basis, h: Vector3, kind := 0) -> int:
	var big := h.y > 0.12
	var tint := _tint(kind, clampf(h.y / 0.45, 0.25, 1.0))
	_solid(_planes(kind, 0.02 if big else 0.035, big), c, b, h, kind, tint)
	var bh := box_of(kind) * h
	# (the box's centre: the scaleno's middle is above its origin, the nailhead's below)
	var off := Vector3(0, 0.22, 0) * h if kind == 0 else Vector3(0, -(NAIL_LOW - NAIL_TOP) * 0.5, 0) * h if kind == 2 else Vector3.ZERO
	boxes.append([c + b * off, b, bh, kind, b.inverse(), bh.length()])
	ends.append(solid.positions.size())
	return boxes.size() - 1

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

## a basis whose y is d, turned about it by `spin`
func _along(d: Vector3, spin: float) -> Basis:
	return Basis(Quaternion(Vector3.UP, d.normalized())) * Basis(Vector3.UP, spin)

## a dogtooth (kind 0) or nailhead (2) of height H standing out of the ground at x, z along `d` (the ground's
## normal leaned), its foot sunk; a rhomb (1) set on a face
func _stand(x: float, z: float, H: float, kind: int, lean: Vector3 = Vector3.ZERO, w := -1.0) -> int:
	var g := _ground_xz(x, z)
	var n: Vector3 = g[1]
	var d := (n + lean).normalized()
	var p: Vector3 = g[0]
	match kind:
		0:
			var r := H * (w if w > 0.0 else _f(0.22, 0.29))
			return _crystal(p + d * H * 0.12, _along(d, _f(0, TAU)), Vector3(r, H, r), 0)
		2:
			var r := H * (w if w > 0.0 else 1.0)
			var hv := Vector3(r, r * _f(0.9, 1.3), r)
			return _crystal(p + d * hv.y * _f(1.2, 1.32), _along(d, _f(0, TAU)), hv, 2)
	var s := H * _f(0.9, 1.1)
	var b := _rhomb_on(n, lean)
	return _crystal(p + n * s * _f(0.8, 0.95), b, Vector3(s, s, s), 1)

## a rhomb's turn so one face lies on ground of normal n (tipped by lean)
func _rhomb_on(n: Vector3, lean: Vector3) -> Basis:
	var f := Vector3(-RH, -RC, 0.0)   # its face to put down
	var b := Basis(Quaternion(f.normalized(), -(n + lean).normalized()))
	return Basis((n + lean).normalized(), _f(0, TAU)) * b

func _leader(i: int) -> void:
	lead = i
	var c: Vector3 = boxes[i][0]
	var hv: Vector3 = boxes[i][2]
	_badge("phantom", c, Vector3.BACK)
	_badge("zoned", c + Vector3.BACK * hv.x * 0.8, Vector3.BACK)
	_badge("irid", c + Vector3(0, hv.y * 0.3, hv.x * 0.8), Vector3.BACK)
	_badge("aurora", c + Vector3(0, hv.y * 0.3, hv.x * 0.8), Vector3.BACK)

# ---- the looks -------------------------------------------------------------------------------------------------

## a leader off the middle, middles fanned out leaning away from it, a receding one behind, smaller ones in front
func _brush(lone: bool) -> void:
	var x0 := -mirror * _f(0.05, 0.2)
	var z0 := _f(-0.2, -0.05)
	var H := SZ * _f(0.42, 0.5)
	var m := _stand(x0, z0, H, 0, Vector3(_f(-0.15, 0.15), 0, _f(0.0, 0.15)))
	_leader(m)
	var n := rng.randi_range(2, 3) if lone else rng.randi_range(4, 6)
	for i in n:
		var side := mirror if i % 2 == 0 else -mirror
		var a := _f(0.2, 0.55) * side
		var dx := side * _f(0.22, 0.45)
		var dz := _f(-0.25, 0.3)
		_stand(x0 + dx, z0 + dz, H * _f(0.4, 0.68) * (0.8 if i > 2 else 1.0), 0, Vector3(a, 0, dz * 0.6))
	# interesting from behind
	_stand(_f(-0.2, 0.2), -stone.depth * _f(0.5, 0.65), H * _f(0.5, 0.7), 0, Vector3(_f(-0.3, 0.3), 0, -0.35))
	for i in rng.randi_range(3, 5):
		var a := _f(0.2, 0.8) * PI
		var g := Vector3(stone.width * cos(a) * _f(0.25, 0.75), 0, stone.depth * sin(a) * _f(0.4, 0.85))
		if _crowded(g, H * 0.1): continue
		_stand(g.x, g.z, H * _f(0.16, 0.3), 0, Vector3(_f(-0.4, 0.4), 0, _f(0.0, 0.4)))

## a crust of dogteeth over the plate, two or three standing out of it
func _crust() -> void:
	var H := SZ * _f(0.44, 0.5)
	var m := _stand(-mirror * _f(0.05, 0.2), _f(-0.12, 0.05), H, 0, Vector3(_f(-0.1, 0.1), 0, _f(0.0, 0.12)))
	_leader(m)
	_stand(mirror * _f(0.3, 0.45), _f(-0.25, 0.0), H * _f(0.6, 0.75), 0, Vector3(mirror * 0.25, 0, 0.05))
	if rng.randf() < 0.6: _stand(-mirror * _f(0.4, 0.55), _f(0.05, 0.3), H * _f(0.45, 0.6), 0, Vector3(-mirror * 0.3, 0, 0.15))
	# the crust: a falling ladder of sizes, all roughly up, packed
	for i in 140:
		var a := _f(0, TAU)
		var r := sqrt(_f(0.02, 0.9))
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		var s := H * (0.06 + 0.2 * pow(_f(0, 1), 2.2))
		if _crowded(g, s * 0.25): continue
		_stand(g.x, g.z, s, 0, Vector3(_f(-0.25, 0.25), 0, _f(-0.25, 0.25)))

func _nailheads() -> void:
	var H := SZ * _f(0.12, 0.145)
	var m := _stand(-mirror * _f(0.05, 0.18), _f(-0.15, 0.0), H, 2, Vector3(_f(-0.15, 0.15), 0, _f(0.0, 0.2)))
	_leader(m)
	_badge("atypical", (boxes[m][0] as Vector3) + Vector3(0, H * 0.4, H * 0.6), Vector3.BACK)
	var n := rng.randi_range(9, 14)
	for i in n:
		var a := (i + _f(-0.3, 0.3)) * TAU / n
		var r := _f(0.25, 0.85)
		var g := Vector3(stone.width * cos(a) * r, 0, stone.depth * sin(a) * r)
		var s := H * (0.3 + 0.55 * pow(_f(0, 1), 1.5))
		if _crowded(g, s * 0.6): continue
		_stand(g.x, g.z, s, 2, Vector3(_f(-0.35, 0.35), 0, _f(-0.35, 0.35)))

## cleavage rhombs grown on one another in parallel steps
func _stack() -> void:
	var H := SZ * _f(0.11, 0.135)
	var m := _stand(-mirror * _f(0.0, 0.15), _f(-0.15, 0.0), H, 1, Vector3(_f(-0.15, 0.15), 0, _f(0.05, 0.25)))
	_leader(m)
	var gen := [m]
	for depth in 2:
		var next := []
		for i: int in gen:
			var c: Vector3 = boxes[i][0]
			var b: Basis = boxes[i][1]
			var s: float = (boxes[i][2] as Vector3).x / 1.15
			for k in 3:
				if rng.randf() < (0.3 if depth == 0 else 0.55): continue
				var sgn := 1.0 if rng.randf() < 0.7 else -1.0
				var a := k * TAU / 3.0
				var fn := Vector3(RH * cos(a), RC, RH * sin(a)) * sgn
				# a smaller rhomb in parallel growth, sitting half out of this one's face
				var s2 := s * _f(0.42, 0.6)
				var slide := Vector3(_f(-0.5, 0.5), _f(-0.5, 0.5), _f(-0.5, 0.5)).slide(fn.normalized()) * s * 0.5
				var p: Vector3 = c + b * (fn * (s + s2 * 0.35) + slide)
				if p.y < (stone.point(p.x, p.z).y): continue
				next.append(_crystal(p, b, Vector3(s2, s2, s2), 1))
		gen = next
	for i in rng.randi_range(3, 5):
		var a := _f(0, TAU)
		var g := Vector3(stone.width * cos(a) * _f(0.4, 0.65), 0, stone.depth * sin(a) * _f(0.4, 0.65))
		if _crowded(g, H * 0.3): continue
		_stand(g.x, g.z, H * _f(0.2, 0.42), 1, Vector3(_f(-0.4, 0.4), 0, _f(-0.4, 0.4)))

## a butterfly twin: two dogteeth from one foot in a V, leaning to the viewer
func _butterfly() -> void:
	var H := SZ * _f(0.42, 0.48)
	var g := _ground_xz(-mirror * _f(0.0, 0.1), _f(-0.12, 0.0))
	var p: Vector3 = g[0]
	var n: Vector3 = g[1]
	var open := _f(0.38, 0.5)
	var side := Vector3.RIGHT
	var fwd := Vector3(0, 0, 1) * 0.18
	var spin := _f(0, TAU)
	var r := H * _f(0.24, 0.29)
	var d1 := (n + side * tan(open) + fwd).normalized()
	var d2 := (n - side * tan(open) + fwd).normalized()
	var m := _crystal(p + d1 * H * 0.18, _along(d1, spin), Vector3(r, H, r), 0)
	_crystal(p + d2 * H * 0.18, _along(d2, -spin) * Basis(Vector3.UP, PI / 6.0), Vector3(r, H * _f(0.9, 1.0), r), 0)
	_leader(m)
	_badge("twin", p + n * H * 0.55 + Vector3(0, 0, r), Vector3.BACK)
	for i in rng.randi_range(3, 5):
		var a := _f(0, TAU)
		var q := Vector3(stone.width * cos(a) * _f(0.4, 0.85), 0, stone.depth * sin(a) * _f(0.45, 0.85))
		if _crowded(q, H * 0.12): continue
		_stand(q.x, q.z, H * _f(0.15, 0.32), 0, Vector3(_f(-0.4, 0.4), 0, _f(-0.2, 0.4)))

## a half ball of dogteeth radiating from one point (the atypical habit)
func _urchin() -> void:
	var g := _ground_xz(-mirror * _f(0.0, 0.12), _f(-0.12, 0.0))
	var H := SZ * _f(0.3, 0.36)
	var c0: Vector3 = (g[0] as Vector3) + (g[1] as Vector3) * H * 0.18
	var n := rng.randi_range(26, 36)
	var first := -1
	for i in n:
		# a Fibonacci spread over the upper half, a touch towards the viewer
		var y := 1.0 - (i + 0.5) / n * 0.95
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996 + _f(-0.15, 0.15)
		var d := Vector3(cos(a) * rr, y, sin(a) * rr + 0.15).normalized()
		var h := H * _f(0.6, 1.0) * (1.0 if d.y > 0.25 else 0.8)
		var r := h * _f(0.16, 0.21)
		var j := _crystal(c0 + d * h * 0.3, _along(d, _f(0, TAU)), Vector3(r, h, r), 0)
		if first < 0 or (d.z > 0.3 and h > float((boxes[first][2] as Vector3).y)): first = j
	_leader(first)
	_badge("atypical", c0 + Vector3(0, H * 0.5, H * 0.5), Vector3.BACK)

func _crowded(g: Vector3, s: float) -> bool:
	for bx: Array in boxes:
		var c: Vector3 = bx[0]
		var hv: Vector3 = bx[2]
		if Vector2(c.x - g.x, c.z - g.z).length() < hv.x * 0.9 + s: return true
	return false

func _inside(p: Vector3, s: float) -> bool:
	for bx: Array in boxes:
		var q: Vector3 = (bx[4] as Basis) * (p - (bx[0] as Vector3))
		var hv: Vector3 = bx[2]
		if absf(q.x) < hv.x * 0.8 + s and absf(q.y) < hv.y * 0.9 + s and absf(q.z) < hv.z * 0.8 + s: return true
	return false

## nests of small crystals grown together at the feet of the big ones, thickest close in (not a sprinkled sugar)
func _nests() -> void:
	var kind := 2 if habit == 2 else 1 if habit == 1 else 0
	for bx: Array in boxes.duplicate():
		var hv: Vector3 = bx[2]
		if hv.y < 0.18: continue
		var c: Vector3 = bx[0]
		var foot := c - (bx[1] as Basis).y.normalized() * hv.y * 0.8
		var reach := hv.x * 1.5 + 0.12
		for j in rng.randi_range(10, 18):
			var a := _f(0, TAU)
			var r := reach * pow(_f(0.15, 1.0), 0.8)
			var g := _ground_xz(foot.x + cos(a) * r, foot.z + sin(a) * r)
			var p: Vector3 = g[0]
			var s := hv.y * _f(0.08, 0.2) * (1.2 - r / reach * 0.6)
			if _inside(p, s * 0.1): continue
			var lean := (Vector3(cos(a), 0, sin(a)) * _f(0.2, 0.6))
			var d := ((g[1] as Vector3) + lean).normalized()
			_small(p, d, s, kind)

## the dusting: a few patches of tiny crystals over the plate; with the druzy gene a frosting of tiny points over the
## big ones' faces
func _sugar(druzy: bool) -> void:
	var kind := 1 if habit == 1 else 0
	var patches := rng.randi_range(2, 4)
	for i in patches:
		var sector := (i + rng.randf()) * TAU / patches
		var rad := _f(0.5, 0.9)
		var ctr := Vector3(stone.width * cos(sector) * rad, 0, stone.depth * sin(sector) * rad)
		for j in rng.randi_range(18, 34):
			var a := _f(0, TAU)
			var r := 0.16 * pow(_f(0, 1), 0.7)
			var g := _ground_xz(ctr.x + cos(a) * r, ctr.z + sin(a) * r)
			var s := _f(0.015, 0.04) * (1.3 - r / 0.16 * 0.6)
			if _inside(g[0], s * 0.3): continue
			_small(g[0], ((g[1] as Vector3) + Vector3(_f(-0.4, 0.4), 0, _f(-0.4, 0.4))).normalized(), s, kind)
	if druzy:
		for k in 240:
			var i := rng.randi_range(0, mini(boxes.size(), 5) - 1)
			var c: Vector3 = boxes[i][0]
			var b: Basis = boxes[i][1]
			var hv: Vector3 = boxes[i][2]
			if hv.y < 0.1: continue
			var q := Vector3(_f(-1, 1), _f(-0.6, 0.9), _f(-1, 1))
			var p := c + b * (q * hv * 0.85)
			var out: Vector3 = (b * Vector3(q.x, 0.0, q.z)).normalized()
			p += out * hv.x * 0.3
			_small(p, (out + b.y * 0.5).normalized(), _f(0.006, 0.014), 0)
			_badge("druzy", p, out)

func _small(p: Vector3, d: Vector3, s: float, kind: int) -> void:
	var tint := _tint(kind, 0.3)
	tint.a = exposure(p, d)
	var b := _along(d, _f(0, TAU))
	match kind:
		1: _solid(_planes(1, 0.05, false), p + d * s * 0.5, b, Vector3(s, s, s) * 0.7, 1, tint)
		2: _solid(_planes(2, 0.05, false), p + d * s * 0.6, b, Vector3(s, s, s) * 0.8, 2, tint)
		_: _solid(_planes(0, 0.05, false), p + d * s * 0.1, b, Vector3(s * 0.32, s, s * 0.32), 0, tint)

# ---- contact shading -------------------------------------------------------------------------------------------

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
		if owner >= ends.size(): break
		cols[i].a *= exposure(solid.positions[i], solid.normals[i], owner)
	solid.tints = cols

# ---- the stone and the materials -------------------------------------------------------------------------------

func _stone_make(root: Node3D, opts: Dictionary) -> void:
	var batch := Batch.new()
	var last := PackedVector3Array()
	var total: int = Agate.CROWN + Agate.WALL + Agate.SOLE
	var low := INF
	for bx: Array in boxes: low = minf(low, (bx[0] as Vector3).y - float(bx[5]))
	for j in total + 1:
		var ring := PackedVector3Array()
		var cap := j == 0 or j == total
		for i in Agate.SLICES:
			var jitter := rng.randf_range(-0.25, 0.25)
			var bearing := TAU * (i + jitter + 0.42 * (j % 2)) / Agate.SLICES
			var y := j + (0.0 if cap else rng.randf_range(-0.27, 0.27))
			# (the underside broken rough: big chips the deeper it goes)
			var rough := 0.0 if cap else rng.randf_range(-0.019, 0.019) * (1.0 + 2.5 * smoothstep(float(Agate.CROWN + 4), float(total), float(j)))
			ring.push_back(stone._slice(bearing, y, rough))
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
				var e1 := 1.0 if m1.y < low - 0.2 else exposure(m1, n1.normalized())
				var e2 := 1.0 if m2.y < low - 0.2 else exposure(m2, n2.normalized())
				batch.triangle(a, b, c, n1, Color(shade, float(j) / total, e1))
				batch.triangle(c, b, d, n2, Color(shade, float(j) / total, e2))
		last = ring
	stone.crown_faces = batch.positions.slice(0, 6 * Agate.SLICES * (Agate.CROWN + 1))
	stone_pos = batch.positions
	var m: ShaderMaterial = stone.material
	m.shader = load("res://shaders/calcite_rock.gdshader")
	m.set_shader_parameter("stone", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("kind", rock_kind)
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
	m.set_shader_parameter("tint", body)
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
	m.shader = load("res://shaders/calcite.gdshader")
	m.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	m.set_shader_parameter("body", body)
	m.set_shader_parameter("core", core)
	m.set_shader_parameter("clear", clear)
	m.set_shader_parameter("milky", milky)
	m.set_shader_parameter("zoned", float(opts.get("zoned", 0.0)))
	m.set_shader_parameter("phantom", float(opts.get("phantom", 0.0)))
	m.set_shader_parameter("clouds", float(opts.get("clouds", 0.0)))
	m.set_shader_parameter("ink", float(opts.get("ink", 0.0)))
	m.set_shader_parameter("chlorite", float(opts.get("chlorite", 0.0)))
	m.set_shader_parameter("film", float(opts.get("film", 0.0)))
	m.set_shader_parameter("rust", float(opts.get("rust", 0.0)))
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

# ---- the builder's hook ----------------------------------------------------------------------------------------

## whether a calcite takes this body (not a geode, skull or floater — a floater has no plate, not an enhydro, no legend that lives in our glass)
static func takes(sid: String, layout: String, tr: Array, fx: Array) -> bool:
	if OS.get_cmdline_user_args().has("ca_old"): return false   # (a test key: the old body, to compare)
	return sid == "calcite" and not layout in ["geode", "skull", "floater"] and not "enhydro" in tr \
		and fx.all(func(f: String) -> bool: return f in FX_OK)

## builds it into the builder `B` (SpecimenBuilder): marks its genes, gives the shared layer its rock; returns the
## leader's invisible stand-in (what lives "in the main crystal" and the callouts use it)
static func attach(B, tr: Array, gs: float, seed_v: int, st: Dictionary, gene: Dictionary, layout: String, col: Color) -> MeshInstance3D:
	var C = (load("res://scripts/specimen/calcite.gd") as GDScript).new()
	B.life_k = 0.4
	var K := 0.5 * gs
	var UP := Vector3.UP
	var view: Vector3 = B.VIEW_DIR
	var side := UP.cross(view).normalized()
	var xf := Transform3D(Basis(side, UP, view).scaled(Vector3(K, K, K)), Vector3.ZERO)
	var opts := {form = layout, habit = String(gene.get("habit", "scaleno")), twin = "twin" in tr, atypical = "atypical" in tr,
		druzy = "druzy" in tr, zoned = 1.0 if "zoned" in tr else 0.0, phantom = 1.0 if "phantom" in tr else 0.0,
		clouds = 1.0 if "clouds" in tr else 0.0, ink = 1.0 if "inkspots" in tr else 0.0, chlorite = 1.0 if "chlorite" in tr else 0.0,
		rust = 1.0 if "limonite" in tr else 0.0, film = 1.0 if "aurora" in tr else 0.55 if "irid" in tr else 0.0}
	if "anomaly" in tr: opts.anomaly_col = col
	opts.rock = String(gene.get("rock", "limestone"))
	var pal: Array = SpecLooks.of("calcite").get("palette", [])
	var ws: Array = []
	for i in pal.size(): ws.append([i, float(pal[i][2])])
	if ws.size(): opts.pal = int(Stones.pick_w(ws, Rng32.new((seed_v * 1597334677 + 31) % 4294967296)))
	C.make(B.root, seed_v, xf, opts)
	C.stone_mi.set_meta("geo", geo_of(C.stone_pos))
	C.solid_mi.set_meta("geo", geo_of(C.solid.positions))
	for mi: MeshInstance3D in [C.stone_mi, C.solid_mi]:
		mi.set_meta("astra", true)
	C.solid_mi.set_meta("col", true)
	C.stone_mi.set_meta("base", Color(0.2, 0.2, 0.2))
	B.root.set_meta("calcite_look", LOOK_N[C.look])
	if OS.get_cmdline_user_args().has("ca_say"): print("CALCITE ", seed_v, " ", LOOK_N[C.look], " ", layout, " ", gene.get("habit", ""), " ", tr)
	var lc: Vector3 = C.boxes[C.lead][0]
	var lh: Vector3 = C.boxes[C.lead][2]
	for id: String in C.marks:
		if id in tr:
			var m: Array = C.marks[id]
			B._mark(id, xf * (m[0] as Vector3), (xf.basis * (m[1] as Vector3)).normalized())
	for e: Array in [["inkspots", 0.2], ["clouds", -0.2], ["chlorite", 0.0], ["anomaly", 0.4]]:
		if String(e[0]) in tr:
			B._mark(String(e[0]), xf * (lc + Vector3(0, float(e[1]), 0.8) * lh), xf.basis.z.normalized())
	if "limonite" in tr:
		B._mark("limonite", xf * (C.stone.surface(PI * 0.5, 0.9) as Vector3), UP)
	var stone = C.stone
	var nrm_of := func(p: Vector3) -> Vector3:
		var e := 0.01
		var hx: float = (stone.point(p.x + e, p.z) as Vector3).y - (stone.point(p.x - e, p.z) as Vector3).y
		var hz: float = (stone.point(p.x, p.z + e) as Vector3).y - (stone.point(p.x, p.z - e) as Vector3).y
		return Vector3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)).normalized()
	var inv := xf.affine_inverse()
	var rng = B.rng
	st.rocky = true
	st.rock = C.stone_mi
	var rg := Geo.new()
	for v: Vector3 in stone.crown_faces: rg.v.append(xf * v)
	st.rock_geo = rg
	st.pick = func() -> Vector3: return xf * (stone.surface(rng.next() * TAU, sqrt(rng.next()) * 0.95) as Vector3)
	st.nrm = func(w: Vector3) -> Vector3: return (xf.basis * (nrm_of.call(inv * w) as Vector3)).normalized()
	var hol := []
	for i in 60:
		var p: Vector3 = stone.surface(rng.next() * TAU, 0.4 + rng.next() * 0.55)
		if C.exposure(p, Vector3.UP) < 0.7: hol.append([xf * p, (xf.basis * (nrm_of.call(p) as Vector3)).normalized()])
	st.hollows = hol
	for bx: Array in C.boxes:
		var hv: Vector3 = bx[2]
		# (the small crowd may be grown over: a crust of dogteeth left no room for a tuft of straw)
		if hv.y < 0.16: continue
		B.keep_out.append([xf * (bx[0] as Vector3), hv.length() * K * 0.8])
	var mi := MeshInstance3D.new()
	mi.mesh = C.leader_mesh()
	mi.transparency = 1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xf
	mi.set_meta("geo", geo_of(C.lead_pos))
	mi.set_meta("col", true)
	mi.set_meta("astra", true)   # (a metal may perch on it: SpecForms.perch reads the leader's Geo)
	B.root.add_child(mi)
	return mi
