class_name GemCuts
## The cuts the lapidary's wheel knows (16.12, branch `cutting`). Every cut is a convex body — a list of planes
## (xyz the outward normal, w the offset: inside is dot(n, x) <= w), in the gem's own space (the girdle round y = 0, its
## middle at Lapidary.CENTRE) — and the order a cutter grinds them in (steps, PLANS).
## The round brilliant is SpecGem's (Lapidary.gem_plane); oval, pear and princess come out of one maker from the
## girdle's outline (a support function: how far the outline reaches along a direction, and where it touches); the
## emerald cut is a step cut (bands parallel to the girdle); the rose has a flat back and a dome of triangles.
##   GemCuts.make("oval")            -> {planes, rings}: the planes, and their numbers ring by ring, in order round
##   GemCuts.steps("oval", tier)     -> the groups of steps a cutter goes by; tier = the mine the stone came from
##   GemCuts.faces(planes)           -> each plane's face (its polygon on the body), for the facet map
##   GemCuts.fit(planes, rough)      -> how big the gem can be inside the rough crystal, turned which way
## A cut's look on the wheel and in the card is the same shader (gem_carve), so a new cut is only data.

## id, name, difficulty (1-3: the zone narrower), its price against the brilliant's, a word on it
const LIST := [
	["rose", "Rose", 1, 0.8, "An old cut: a flat back and a dome of facets. Quick and forgiving."],
	["brilliant", "Brilliant", 2, 1.0, "Round, all fire. The classic."],
	["oval", "Oval", 2, 1.05, "A stretched brilliant: more stone from a long crystal."],
	["emerald", "Emerald", 3, 1.15, "Steps like a hall of mirrors. Long straight facets: be precise."],
	["princess", "Princess", 3, 1.1, "A square brilliant. Sharp corners chip easily."],
	["pear", "Pear", 3, 1.15, "A drop. Its point is the hardest place to grind."],
]
## how wide a cut's zone is, against the stone's own
const ZONE_K := {rose = 1.25, brilliant = 1.0, oval = 0.95, emerald = 0.8, princess = 0.85, pear = 0.85}

const HC := 0.32       # the crown's height (the table), girdle radius 1
const HP := 0.86       # the pavilion's depth (the culet)

static func info(id: String) -> Array:
	for c in LIST:
		if c[0] == id: return c
	return LIST[1]

## (23.12, the user: 12-19 steps are too many to begin with) how a cut is parted into steps, by the stone's mine: about six
## in Old Adit, more in each further one. A group is [its name, the rings ground in it, how many steps]: a step takes the
## same share of every ring of its group, side by side round the stone, so one tap clears a whole side. The names matter:
## Table/Back, Girdle, then what is ground below and above
const PLANS := {
	round = [
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion", ["mains", "lower"], 2], ["Crown", ["bezel", "star", "upper"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion", ["mains", "lower"], 4], ["Crown", ["bezel", "star", "upper"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion", ["mains", "lower"], 4], ["Crown", ["bezel", "star", "upper"], 4]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion", ["mains"], 4], ["Crown", ["bezel"], 2], ["Lower girdles", ["lower"], 2], ["Stars and upper girdles", ["star", "upper"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion", ["mains"], 4], ["Crown", ["bezel"], 4], ["Lower girdles", ["lower"], 2], ["Stars and upper girdles", ["star", "upper"], 2]],
	],
	emerald = [
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion steps", ["p1", "p2", "p3"], 2], ["Crown steps", ["c1", "c2", "c3"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion steps", ["p1", "p2", "p3"], 4], ["Crown steps", ["c1", "c2", "c3"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion steps", ["p1", "p2", "p3"], 4], ["Crown steps", ["c1", "c2", "c3"], 4]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion steps", ["p1", "p2"], 4], ["Crown steps", ["c1", "c2"], 2], ["Keel", ["p3"], 2], ["Top steps", ["c3"], 2]],
		[["Table", ["table"], 1], ["Girdle", ["girdle"], 1], ["Pavilion steps", ["p1", "p2"], 4], ["Crown steps", ["c1", "c2"], 4], ["Keel", ["p3"], 2], ["Top steps", ["c3"], 2]],
	],
	rose = [
		[["Back", ["back"], 1], ["Girdle", ["girdle"], 1], ["Dome", ["dome"], 2], ["Crown", ["crown"], 1]],
		[["Back", ["back"], 1], ["Girdle", ["girdle"], 1], ["Dome", ["dome"], 3], ["Crown", ["crown"], 1]],
		[["Back", ["back"], 1], ["Girdle", ["girdle"], 1], ["Dome", ["dome"], 4], ["Crown", ["crown"], 2]],
		[["Back", ["back"], 1], ["Girdle", ["girdle"], 1], ["Dome", ["dome"], 4], ["Crown", ["crown"], 3]],
		[["Back", ["back"], 1], ["Girdle", ["girdle"], 1], ["Dome", ["dome"], 6], ["Crown", ["crown"], 2]],
	],
}

static func steps(id: String, tier: int, rings := {}) -> Array:
	if rings.is_empty(): rings = make(id).rings
	var plans: Array = PLANS.get(id, PLANS.round)
	var out := []
	for g: Array in plans[clampi(tier, 0, plans.size() - 1)]:
		var parts := []
		for k in int(g[2]):
			var step := []
			for r: String in g[1]:
				var ring: Array = rings.get(r, [])   # (the princess has no stars)
				step.append_array(ring.slice(ring.size() * k / int(g[2]), ring.size() * (k + 1) / int(g[2])))
			parts.append(step)
		out.append([g[0], parts])
	# (the emerald's flat keel goes with its last step below)
	if rings.has("keel"):
		for g: Array in out:
			if String(g[0]) == ("Keel" if out.size() > 4 else "Pavilion steps"): ((g[1] as Array).back() as Array).append_array(rings.keel)
	return out

static func count(groups: Array) -> int:
	var n := 0
	for g: Array in groups: n += (g[1] as Array).size()
	return n

static func make(id: String) -> Dictionary:
	match id:
		"brilliant": return _brilliant()
		"oval": return _outline(func(u: Vector2) -> float: return sqrt(pow(1.32 * u.x, 2) + pow(0.82 * u.y, 2)),
				func(u: Vector2) -> Vector2:
					var h := sqrt(pow(1.32 * u.x, 2) + pow(0.82 * u.y, 2))
					return Vector2(1.32 * 1.32 * u.x, 0.82 * 0.82 * u.y) / h, 16)
		"pear": return _outline(func(u: Vector2) -> float: return maxf(0.9, u.dot(Vector2(1.55, 0))),
				func(u: Vector2) -> Vector2: return Vector2(1.55, 0) if u.dot(Vector2(1.55, 0)) > 0.9 else u * 0.9, 16)
		"princess": return _outline(func(u: Vector2) -> float: return _sq(u), func(u: Vector2) -> Vector2: return _sq_pt(u), 8, true)
		"emerald": return _emerald()
		"rose": return _rose()
	return _brilliant()

# ---------------------------------------------------------------- the round brilliant (as the wheel had it)

static func _brilliant() -> Dictionary:
	var planes: Array[Vector4] = []
	for i in 73: planes.append(Lapidary.gem_plane(i))
	return {planes = planes, rings = {table = [56], girdle = range(57, 73), mains = range(0, 8), lower = range(8, 24),
		bezel = range(24, 32), star = range(32, 40), upper = range(40, 56)}}

# ---------------------------------------------------------------- brilliants of any outline

## a square (half side 0.82) with its corners just taken off: how far it reaches along u (one of 8 directions: the
## sides and the corners), and the middle of the face there
static func _sq(u: Vector2) -> float:
	var corner := absf(absf(u.x) - absf(u.y)) < 0.2
	return 0.82 * (1.414 * 0.9 if corner else 1.0)

static func _sq_pt(u: Vector2) -> Vector2:
	return u * _sq(u)

## a plane through the line along t at p (y = 0) and the point q, its normal turned to face out along u
static func _plane3(p: Vector3, t: Vector3, q: Vector3, out: Vector3) -> Vector4:
	var n := t.cross(q - p).normalized()
	if n.dot(out) < 0.0: n = -n
	return Vector4(n.x, n.y, n.z, n.dot(p))

## N directions round: the girdle (upright), pavilion mains to the culet, lower girdles between them, crown bezels up
## to the table, stars by the table, upper girdles between the bezels, the table. square: princess (its mains and
## bezels on the sides and corners; no stars)
static func _outline(h: Callable, pt: Callable, n: int, square := false) -> Dictionary:
	var planes: Array[Vector4] = []
	var c := Vector3(0, 0, 0)
	var culet := Vector3(0, -HP, 0)
	var ids := {girdle = [], mains = [], lower = [], bezel = [], star = [], upper = []}
	var add := func(kind: String, p: Vector4) -> void:
		planes.append(p)
		(ids[kind] as Array).append(planes.size() - 1)
	for k in n:
		var a := k * TAU / n
		var u := Vector2(cos(a), sin(a))
		var u3 := Vector3(u.x, 0, u.y)
		var t := Vector3(-u.y, 0, u.x)
		var p2: Vector2 = pt.call(u)
		var p := Vector3(p2.x, 0, p2.y)
		var hh: float = h.call(u)
		add.call("girdle", Vector4(u3.x, 0, u3.z, hh))
		add.call("mains", _plane3(p, t, culet, u3 - Vector3(0, 1, 0)))
		add.call("bezel", _plane3(p, t, p * 0.56 + Vector3(0, HC, 0), u3 + Vector3(0, 1, 0)))
		# between this direction and the next: the small facets
		var a2 := (k + 0.5) * TAU / n
		var v := Vector2(cos(a2), sin(a2))
		var v3 := Vector3(v.x, 0, v.y)
		var tv := Vector3(-v.y, 0, v.x)
		var q2: Vector2 = pt.call(v)
		var q := Vector3(q2.x, 0, q2.y)
		add.call("lower", _plane3(q, tv, q * 0.55 + Vector3(0, -0.5, 0), v3 - Vector3(0, 1, 0)))
		add.call("upper", _plane3(q, tv, q * 0.8 + Vector3(0, 0.22, 0), v3 + Vector3(0, 1, 0)))
		if not square: add.call("star", _plane3(q * 0.56 + Vector3(0, HC, 0), tv, q * 0.8 + Vector3(0, 0.2, 0), v3 + Vector3(0, 2.4, 0)))
	planes.append(Vector4(0, 1, 0, HC))
	var table := planes.size() - 1
	ids.table = [table]
	return {planes = planes, rings = ids}

# ---------------------------------------------------------------- the emerald cut: steps

static func _emerald() -> Dictionary:
	# the girdle: a rectangle 1.3 by 0.85 with its corners cut — 8 sides
	var dirs := []
	var reach := []
	for k in 8:
		var a := k * TAU / 8.0
		var u := Vector2(cos(a), sin(a))
		dirs.append(u)
		# (sides: x 1.3, z 0.85; corners at 45°: cut at 0.86 of the corner's reach)
		var r: float
		if k % 2 == 0: r = 1.3 if k % 4 == 0 else 0.85
		else: r = (1.3 * absf(u.x) + 0.85 * absf(u.y)) * 0.86
		reach.append(r)
	var planes: Array[Vector4] = []
	var girdle := []
	for k in 8:
		var u: Vector2 = dirs[k]
		planes.append(Vector4(u.x, 0, u.y, reach[k]))
		girdle.append(planes.size() - 1)
	# bands: each a ring of 8 planes, steeper near the girdle; the crown three, the pavilion three
	var band := func(slope: float, at: float, y: float) -> Array:
		var out := []
		for k in 8:
			var u: Vector2 = dirs[k]
			var n := Vector3(u.x * slope, signf(y), u.y * slope).normalized()
			var p := Vector3(u.x, 0, u.y) * float(reach[k]) * at + Vector3(0, y, 0)
			planes.append(Vector4(n.x, n.y, n.z, n.dot(p)))
			out.append(planes.size() - 1)
		return out
	var c1: Array = band.call(2.2, 1.0, 0.001)
	var c2: Array = band.call(1.1, 0.86, 0.1)
	var c3: Array = band.call(0.55, 0.72, 0.22)
	var p1: Array = band.call(2.0, 1.0, -0.001)
	var p2: Array = band.call(1.2, 0.8, -0.3)
	var p3: Array = band.call(0.7, 0.55, -0.6)
	planes.append(Vector4(0, 1, 0, HC))
	var table := planes.size() - 1
	planes.append(Vector4(0, -1, 0, HP * 0.95))
	var keel := planes.size() - 1
	return {planes = planes, rings = {table = [table], girdle = girdle, c1 = c1, c2 = c2, c3 = c3, p1 = p1, p2 = p2, p3 = p3, keel = [keel]}}

# ---------------------------------------------------------------- the rose: a flat back, a dome

static func _rose() -> Dictionary:
	var planes: Array[Vector4] = []
	planes.append(Vector4(0, -1, 0, 0.3))
	var back := 0
	var girdle := []
	for k in 12:
		var a := k * TAU / 12.0
		planes.append(Vector4(cos(a), 0, sin(a), 1.0))
		girdle.append(planes.size() - 1)
	var ring1 := []
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0
		var n := Vector3(cos(a), 1.25, sin(a)).normalized()
		planes.append(Vector4(n.x, n.y, n.z, n.dot(Vector3(cos(a), 0, sin(a)) * 0.97 + Vector3(0, 0.02, 0))))
		ring1.append(planes.size() - 1)
	var ring2 := []
	for k in 6:
		var a := k * TAU / 6.0
		var n := Vector3(cos(a), 0.55, sin(a)).normalized()
		planes.append(Vector4(n.x, n.y, n.z, n.dot(Vector3(cos(a), 0, sin(a)) * 0.55 + Vector3(0, 0.5, 0))))
		ring2.append(planes.size() - 1)
	return {planes = planes, rings = {back = [back], girdle = girdle, dome = ring1, crown = ring2}}

# ---------------------------------------------------------------- shapes of planes

## each plane's face on the body: a big square on its plane cut by every other plane (an empty array where a plane
## leaves no face). Points in the planes' space.
static func faces(planes: Array) -> Array:
	var out := []
	for i in planes.size():
		var p: Vector4 = planes[i]
		var poly := _square(p)
		for j in planes.size():
			if j == i or poly.is_empty(): continue
			poly = _clip(poly, planes[j])
		out.append(poly)
	return out

static func _clip(poly: PackedVector3Array, q: Vector4) -> PackedVector3Array:
	var n := Vector3(q.x, q.y, q.z)
	var out := PackedVector3Array()
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var da := n.dot(a) - q.w
		var db := n.dot(b) - q.w
		if da <= 1e-6: out.append(a)
		if (da < -1e-6 and db > 1e-6) or (da > 1e-6 and db < -1e-6):
			out.append(a.lerp(b, da / (da - db)))
	return out

## the body's volume (its faces: a third of area × distance, round its own middle)
static func volume(fs: Array) -> float:
	var c := Vector3.ZERO
	var n := 0
	for f: PackedVector3Array in fs:
		for p in f:
			c += p
			n += 1
	if n == 0: return 0.0
	c /= n
	var v := 0.0
	for f: PackedVector3Array in fs:
		for k in range(1, f.size() - 1):
			v += absf((f[0] - c).dot((f[k] - c).cross(f[k + 1] - c))) / 6.0
	return v

static func points(fs: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for f: PackedVector3Array in fs: out.append_array(f)
	return out

## a plane turned by b round c and grown by s round it
static func moved(p: Vector4, b: Basis, s: float, c: Vector3) -> Vector4:
	var n := Vector3(p.x, p.y, p.z)
	var n2 := (b * n).normalized()
	var w := s * (p.w - n.dot(c)) + n2.dot(c)
	return Vector4(n2.x, n2.y, n2.z, w)

## how the gem fits the rough: of a few ways to turn it (as it is; its long side upright; its long side across), the
## one that keeps most stone — {basis, s (its size), keep (its volume against the round brilliant's at size 1)}
static func fit(planes: Array, rough: Array, c: Vector3) -> Dictionary:
	var fs := faces(planes)
	var pts := points(fs)
	var vol := volume(fs)
	var ref := volume(faces(make("brilliant").planes))
	var best := {basis = Basis.IDENTITY, s = 1.0, keep = 0.0}
	for b: Basis in [Basis.IDENTITY, Basis(Vector3.FORWARD, PI * 0.5), Basis(Vector3.UP, PI * 0.5)]:
		var s := 9.0
		for r: Vector4 in rough:
			var n := Vector3(r.x, r.y, r.z)
			var reach := -1e9
			for p in pts: reach = maxf(reach, n.dot(b * (p - c)))
			if reach > 1e-4: s = minf(s, (r.w - n.dot(c)) / reach)
		s = minf(s * 0.97, 1.3)
		var keep := s * s * s * vol / ref
		if keep > float(best.keep): best = {basis = b, s = s, keep = keep}
	return best

static func _square(p: Vector4) -> PackedVector3Array:
	var n := Vector3(p.x, p.y, p.z)
	var o := n * p.w
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	return PackedVector3Array([o + (t1 + t2) * 4.0, o + (t1 - t2) * 4.0, o + (-t1 - t2) * 4.0, o + (-t1 + t2) * 4.0])

## Keep the clipped polygons between strokes. While a group is moving, start from
## the same stationary stock each frame and clip only against the moving planes.
static func shave(stock: Array, planes: Array[Vector4]) -> Array:
	var fs := stock.duplicate()
	var cutters: Array[Plane] = []
	for p in planes: cutters.append(Plane(Vector3(p.x, p.y, p.z), p.w))
	for i in range(stock.size(), planes.size()):
		var poly := _square(planes[i])
		for j in i:
			if not fs[j].is_empty(): fs[j] = Geometry3D.clip_polygon(fs[j], cutters[i])
			if not poly.is_empty(): poly = Geometry3D.clip_polygon(poly, cutters[j])
		fs.append(poly)
	return fs

## A fan per face. UV.x measures distance from the outer edge (zero
## along the perimeter only), UV.y is rough / polished / broken.
## UV2.x identifies a fresh face. UV2.y measures travel across just
## that polygon, so a narrow star gets the full polishing stroke too.
static func surface(fs: Array, planes: Array[Vector4], kinds: PackedFloat32Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in fs.size():
		var poly: PackedVector3Array = fs[i]
		if poly.size() < 3: continue
		var n := Vector3(planes[i].x, planes[i].y, planes[i].z)
		var c := Vector3.ZERO
		var axis := (Vector3.UP if absf(n.y) < 0.96 else Vector3.RIGHT).cross(n).normalized()
		var lo := INF
		var hi := -INF
		for p in poly:
			c += p
			var x := axis.dot(p)
			lo = minf(lo,x)
			hi = maxf(hi,x)
		c /= poly.size()
		var width := maxf(hi-lo,0.00001)
		for j in poly.size():
			var a := poly[j]
			var b := poly[(j + 1) % poly.size()]
			var area := (a - c).cross(b - c).length()
			if area < 0.0000001: continue
			vertices.append(c)
			vertices.append(a)
			vertices.append(b)
			uv.append(Vector2(area / a.distance_to(b), kinds[i]))
			uv.append(Vector2(0, kinds[i]))
			uv.append(Vector2(0, kinds[i]))
			for k in 3: normals.append(n)
			uv2.append(Vector2(i,(axis.dot(c)-lo)/width))
			uv2.append(Vector2(i,(axis.dot(a)-lo)/width))
			uv2.append(Vector2(i,(axis.dot(b)-lo)/width))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

## The rasterizer and the internal rays see the same convex solid. Keep
## frosted exits first so the shader can scatter rays that hit any uncut
## skin or chip. A buried plane can never be the first exit. Current
## maxima are 13 rough planes, 97 cuts and 3 chips within shell[128].
static func set_shell(mat: ShaderMaterial, fs: Array, planes: Array[Vector4], kinds: PackedFloat32Array) -> void:
	var scars := PackedVector4Array()
	var axes := PackedVector4Array()
	var habit := PackedVector4Array()
	for i in kinds.size():
		if kinds[i] == 0.0: habit.append(planes[i])
		if kinds[i] != 2.0 or fs[i].size() < 3: continue
		# Later cuts can trim the chip or grind it away completely.
		var center := Vector3.ZERO
		for point: Vector3 in fs[i]: center += point
		center /= fs[i].size()
		var radius := 0.01
		for point: Vector3 in fs[i]: radius = maxf(radius,point.distance_to(center))
		scars.append(Vector4(center.x,center.y,center.z,radius))
		var axis := planes[i]
		axis.w = i
		axes.append(axis)
	mat.set_shader_parameter("break_count",scars.size())
	mat.set_shader_parameter("breaks",scars)
	mat.set_shader_parameter("break_axis",axes)
	mat.set_shader_parameter("habit", habit)
	mat.set_shader_parameter("habit_count", habit.size())
	var shell := PackedVector4Array()
	for polished in [false, true]:
		for i in fs.size():
			if fs[i].size() < 3 or (kinds[i] == 1.0) != polished: continue
			shell.append(planes[i])
		if not polished: mat.set_shader_parameter("matte_count", shell.size())
	mat.set_shader_parameter("shell", shell)
	mat.set_shader_parameter("count", shell.size())

## How much of the original skin can still scatter light behind a window?
## Measure the residual rough polygons, independent of the order of the cuts.
static func crust(fs: Array, rough_count: int) -> float:
	var area := 0.0
	for i in rough_count:
		var f: PackedVector3Array = fs[i]
		for j in range(1, f.size()-1):
			area += (f[j] - f[0]).cross(f[j+1] - f[0]).length() * 0.5
	return smoothstep(0.0, 4.0, area)
