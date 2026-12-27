## A short monoclinic prism. All support planes are in half-widths.
## The exit ray and the actual mesh use the same clipping planes.
extends RefCounted

const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
var growth: Facets

var origin: Vector3
var axes: Basis
var radius: float
var high: float
var depth: float
var lines := Vector3.ZERO
var planes: Array[Plane] = []
var wear := 0.0
var roll := 0.0
var heat := 0.0
var foot := 0.0
var rim := 0.0
var fracture := 0
# Offset and full length, in half-widths, before a temporal fracture.
var intact := Vector2.ZERO

# Aim the broad face roughly towards +Z. Turning about the growth
# axis then exposes one of the two unequal longitudinal pinacoids.
static func frame(axis: Vector3, turn: float) -> Basis:
    var y := axis.normalized()
    var x := y.cross(Vector3.BACK)
    if x.length_squared() < 0.001:
        x = y.cross(Vector3.UP)
    x = x.normalized().rotated(y, turn)
    return Basis(x, y, x.cross(y))

func _init(o: Vector3, basis: Basis, r: float, length_v: float, thick: float) -> void:
    origin = o
    axes = basis
    radius = r
    high = length_v / r
    depth = thick

func spot(local: Vector3) -> Vector3:
    return origin + axes * local * radius

func cut(n: Vector3, offset: float) -> void:
    planes.append(Plane(n.normalized(), offset / n.length()))

# All members of a bundle inherit the same handedness and inclined
# lattice. Small shifts in the support distances give different habits.
func grow(rng: RandomNumberGenerator, lattice: Vector3, damage: float, dye: float,
        head := 1.0, end := 0.0) -> void:
    roll = rng.randf()
    heat = clampf(dye + rng.randf_range(-0.15, 0.15), 0.0, 1.0)
    wear = clampf(damage * rng.randf_range(0.52, 1.49), 0.016, 1.0)
    rim = rng.randf_range(0.007, 0.017) + 0.019 * wear
    lines = lattice * Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.7, 1.3), 1.0)
    foot = end
    var u := Vector3(1, 0, lines.z)
    var v := Vector3(lines.x, 1, lines.y)
    var w := Vector3.BACK
    cut(u, 1.0)
    cut(-u, 1.0)
    cut(w, depth)
    cut(-w, depth)
    cut(v, high)
    cut(-v, -foot)
    for sx: float in [-1.0, 1.0]:
        for sz: float in [-1.0, 1.0]:
            var broad := 1.0 if sx * sz * lines.z > 0 else 0.64
            var shave := rng.randf_range(0.19, 0.72) * broad * minf(depth * 1.35, 1.0)
            cut(sx * u + sz * w, 1.0 + depth - shave)
    var slope := rng.randf_range(0.48, 1.11)
    var shoulder := minf(1.0, (high - foot) * 0.5) * head
    for side: float in [-1.0, 1.0]:
        var x := rng.randf_range(0.22, 0.80) * shoulder
        var z := rng.randf_range(0.16, 0.7) * shoulder * depth
        var k := slope * rng.randf_range(0.82, 1.35)
        var l := slope * rng.randf_range(0.61, 1.07)
        cut(u * side + k * v, 1.0 - x + k * high)
        cut(w * side + l * v, depth - z + l * high)
    # Pick a corner of the actual terminated crystal, then cleave
    # through it. The opposite heel may be exposed on a leaning arm.
    var hull := Geometry3D.compute_convex_mesh_points(planes)
    for i in 2:
        var facet := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.5, 1.1),
                rng.randf_range(-1, 1)).normalized()
        if i == 1:
            facet.y = -facet.y
        var reach := -INF
        for p in hull:
            reach = maxf(reach, p.dot(facet))
        var chip := minf(0.21 * (high - foot), rng.randf_range(0.04, 0.36) * (0.38 + wear))
        cut(facet, reach - chip)

# Geometry, inspection and light transport share the same plane record.
# The two lower bevels of a doubly terminated crystal must survive a
# break at the opposite end. They occupy slots 15 and 16.
func break_tip(stage: int, loss: float, swing: float, support: bool) -> void:
    fracture = stage
    var u := Vector3(1,0,lines.z)
    var v := Vector3(lines.x,1,lines.y)
    var w := Vector3.BACK
    var side := 1.0 if swing>=0.0 else -1.0
    var front := 1.0 if axes.z.z>=0.0 else -1.0
    if stage==3:
        high = maxf(high*0.42,high*(1.0-loss))
        planes[4] = Plane(v.normalized(),high/v.length())
    var end := high
    var slope := 0.72+absf(swing)*0.46
    var shoulder := minf(1.0,high*0.43)
    var margin := [0.0,0.86,0.21,0.12][stage] as float
    if support: margin = maxf(margin,0.58)
    var a := slope*v+side*u+front*w*(0.39+0.38*loss)
    var b := v-side*u*0.32+front*w*0.73
    if stage==1 or planes.size()>16:
        # A nick must meet the real, already bevelled corner.
        var reach := -INF
        for p in Geometry3D.compute_convex_mesh_points(planes):
            reach = maxf(reach,p.dot(a))
        var nick := 0.24 if stage==1 else 0.84
        planes[14] = Plane(a.normalized(),(reach-shoulder*nick)/a.length())
    else:
        planes[14] = Plane(a.normalized(),(slope*end+1.0-(1.0-margin)*shoulder)/a.length())
        planes[15] = Plane(b.normalized(),(end+depth*(margin-0.18)*0.91)/b.length())
    rim = 0.019+stage*0.008

# Ray along the inspection direction to get a real pin on the surface.
func pin(level: float, across := 0.0) -> Array:
    var ray := axes.transposed() * Vector3(0, 0.18, 1).normalized()
    var pos := Vector3(across, lerpf(foot, high, level), 0.0)
    var best := INF
    var hit := Vector3.UP
    for plane in planes:
        var speed := plane.normal.dot(ray)
        if speed <= 0.00001:
            continue
        var distance := -plane.distance_to(pos) / speed
        if distance < best:
            best = distance
            hit = plane.normal
    return [spot(pos + ray * best), axes * hit]

# Clip by index. Both adjoining faces reuse the same intersection,
# including at the short edges between two corner truncations.
static func _clip(pl: Plane, pts: PackedVector3Array, faces: Array[PackedInt32Array]) -> void:
    var gaps := PackedFloat32Array()
    for p in pts:
        var d := pl.distance_to(p)
        gaps.append(0.0 if absf(d) < 0.000003 else d)
    var crossing := {}
    var cap := {}
    for f in faces.size():
        var loop := faces[f]
        var outside := 0
        for a in loop:
            if gaps[a] > 0.0:
                outside += 1
        if outside == 0:
            continue
        var kept := PackedInt32Array()
        if outside != loop.size():
            var a := loop[-1]
            for b in loop:
                if gaps[a] * gaps[b] < 0.0:
                    var key := Vector2i(mini(a, b), maxi(a, b))
                    if not crossing.has(key):
                        crossing[key] = pts.size()
                        pts.append(pts[a].lerp(pts[b], gaps[a] / (gaps[a] - gaps[b])))
                    var id: int = crossing[key]
                    cap[id] = true
                    kept.append(id)
                if gaps[b] <= 0.0:
                    kept.append(b)
                    if gaps[b] == 0.0:
                        cap[b] = true
                a = b
        faces[f] = kept if kept.size() >= 3 else PackedInt32Array()
    if cap.size() < 3:
        faces.append(PackedInt32Array())
        return
    var ids := cap.keys()
    var center := Vector3.ZERO
    for i: int in ids:
        center += pts[i]
    center /= float(ids.size())
    var x := (pts[ids[0]] - center).normalized()
    var y := pl.normal.cross(x)
    for i: int in ids:
        var delta := pts[i] - center
        cap[i] = atan2(delta.dot(y), delta.dot(x))
    ids.sort_custom(func(i: int, j: int) -> bool: return cap[i] < cap[j])
    faces.append(PackedInt32Array(ids))

# The six first planes are the three pairs of pinacoids. Every cut
# after that keeps its face index even if a later chip erases it.
func emit(batch: Batch, index: int, detailed := true, divisions := 0) -> void:
    var pts := PackedVector3Array()
    for i in 8:
        pts.append(planes[i & 1].intersect_3(planes[2 + ((i >> 1) & 1)], planes[4 + (i >> 2)]))
    var faces: Array[PackedInt32Array] = [
        PackedInt32Array([0,2,6,4]), PackedInt32Array([1,3,7,5]),
        PackedInt32Array([0,1,5,4]), PackedInt32Array([2,3,7,6]),
        PackedInt32Array([0,1,3,2]), PackedInt32Array([4,5,7,6])]
    var supports: Array[Plane] = planes.duplicate()
    for i in range(6, planes.size()):
        _clip(planes[i], pts, faces)
    if detailed:
        var edge := {}
        for f in faces.size():
            var poly := faces[f]
            for j in poly.size():
                var p := poly[j - 1]
                var q := poly[j]
                var key := Vector2i(mini(p, q), maxi(p, q))
                if not edge.has(key):
                    edge[key] = f
                    continue
                var a := planes[f]
                var b := planes[edge[key]]
                var n := a.normal + b.normal
                var amount := 1.0 - a.normal.dot(b.normal)
                if amount > 0.064:
                    supports.append(Plane(n.normalized(), (a.d + b.d - rim * amount) / n.length()))
        for i in range(planes.size(), supports.size()):
            _clip(supports[i], pts, faces)

    batch.origin = origin
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.scale = radius
    batch.height = high
    var uv := Vector2(index, radius)
    for f in faces.size():
        var ids := faces[f]
        if ids.size() < 3:
            continue
        var n := supports[f].normal
        var kind := 1.0 if f >= planes.size() else (0.6 if f >= 14 else 0.0)
        if fracture>0 and (f==14 or (fracture>=2 and f==15) or (fracture==3 and f==4)):
            kind = 0.27
        var tone := Color(roll, wear, heat, kind)
        var normal := axes * n
        var root := pts[ids[0]]
        var forward := n.dot((pts[ids[1]] - root).cross(pts[ids[2]] - root)) > 0
        if f<14 and (growth or (batch.fans and detailed)):
            var polygon := PackedVector3Array()
            var center := Vector3.ZERO
            for j in ids:
                polygon.append(pts[j])
                center += pts[j]
            if growth: growth.add(polygon,n)
            if batch.fans and detailed:
                center /= ids.size()
                batch.corners.clear()
                for j in ids.size():
                    var a := pts[ids[j if forward else j-1]]
                    var b := pts[ids[j-1 if forward else j]]
                    var begin := batch.positions.size()
                    _facet(batch,center,a,b,normal,tone,uv,divisions)
                    batch.wedge(spot(center),spot(a),spot(b),normal,uv,begin)
                continue
        if divisions == 0:
            var first := batch.positions.size()
            for id in ids:
                batch.local_vertex(pts[id],normal,tone,uv)
            for t in range(2,ids.size()):
                batch.indices.append(first)
                batch.indices.append(first + (t if forward else t-1))
                batch.indices.append(first + (t-1 if forward else t))
            continue
        batch.corners.clear()
        for t in range(2, ids.size()):
            _facet(batch, root, pts[ids[t if forward else t-1]], pts[ids[t-1 if forward else t]],
                    normal, tone, uv, divisions)

# Subdivide shared edges by exactly the same midpoints. The small
# growth deviations in the vertex shader then agree on both faces.
func _facet(batch: Batch, a: Vector3, b: Vector3, c: Vector3, n: Vector3,
        tone: Color, uv: Vector2, divisions: int) -> void:
    if divisions > 0:
        var ab := (a+b)*0.5
        var bc := (b+c)*0.5
        var ac := (a+c)*0.5
        _facet(batch, a, ab, ac, n, tone, uv, divisions-1)
        _facet(batch, ab, b, bc, n, tone, uv, divisions-1)
        _facet(batch, ac, bc, c, n, tone, uv, divisions-1)
        _facet(batch, ab, bc, ac, n, tone, uv, divisions-1)
        return
    batch.corner(a,n,tone,uv)
    batch.corner(b,n,tone,uv)
    batch.corner(c,n,tone,uv)
