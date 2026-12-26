## A rhombic dipyramid in units of its long equatorial radius. Each cut
## q denotes dot(p,q) <= 1. The optical hull uses these same coefficients.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")

var at: Vector3
var frame: Basis
var radius: float
var main: Vector4
var stops: Vector4
var cuts := PackedVector3Array()
var faces: Array[PackedVector3Array] = []
var wear: float
var phase: float
var haze: float
var honey: float
var pole: float
var depth: float
var belt: float
var plane_count := 0

func _init(center: Vector3, axes: Basis, size: float) -> void:
    at = center
    frame = axes
    radius = size

func _pair(q: Vector3) -> void:
    cuts.append(q)
    cuts.append(-q)

# Four pairs of {111}, two pairs of {110}, the secondary pyramids and
# the three pinacoids. Changing a support removes a face continuously.
func shape(rise: float, waist: float, thick: float, end: float,
        across: float, front: float, shoulder: float) -> void:
    depth = thick
    pole = end
    belt = waist
    var u := 1.0 / (1.0 + waist / rise)
    main = Vector4(u, u / rise, u / thick, 1.0 / thick)
    stops = Vector4(1.0 / across, 1.0 / end, 1.0 / front, shoulder)
    for sx: float in [-1.0,1.0]:
        for sz: float in [-1.0,1.0]:
            _pair(Vector3(sx * main.x, main.y, sz * main.z))
    for sx: float in [-1.0,1.0]:
        _pair(Vector3(sx,0,main.w))
    for s: float in [-1.0,1.0]:
        _pair(Vector3(s * main.x * shoulder, main.y * 1.045, 0))
        _pair(Vector3(0, main.y * shoulder, s * main.z * 1.075))
    _pair(Vector3.RIGHT * stops.x)
    _pair(Vector3.UP * stops.y)
    _pair(Vector3.BACK * stops.z)
    plane_count = cuts.size()

# Clip a polygon against one half-space, retaining the actual intersections
# instead of reconstructing a rounded mesh from a distance function.
static func clip(poly: PackedVector3Array, q: Vector3) -> PackedVector3Array:
    var result := PackedVector3Array()
    if poly.is_empty(): return result
    var a := poly[-1]
    var da := a.dot(q)-1.0
    for b in poly:
        var db := b.dot(q)-1.0
        if (da>0.0) != (db>0.0):
            result.append(a.lerp(b,da/(da-db)))
        if db<=0.0: result.append(b)
        a = b
        da = db
    return result

static func section(planes: PackedVector3Array, index: int) -> PackedVector3Array:
    var q := planes[index]
    var base := q / q.length_squared()
    var u := q.cross(Vector3.UP if absf(q.normalized().y)<0.93 else Vector3.RIGHT).normalized()*5.0
    var v := q.normalized().cross(u)
    var poly := PackedVector3Array([base-u-v, base+u-v, base+u+v, base-u+v])
    for j in planes.size():
        if j==index: continue
        poly = clip(poly,planes[j])
        if poly.size()<3: break
    return poly

func finish(rng: RandomNumberGenerator, damage: float) -> void:
    phase = rng.randf()
    wear = clampf(damage + rng.randf_range(-0.15,0.17),0.015,1.0)
    # A primary cleavage followed by one or two sympathetic breaks.
    if wear > 0.15:
        var axis := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(0.31,1.0)).normalized()
        var steps := 1 + int(wear>0.38) + int(wear>0.67)
        for k in steps:
            var n := axis
            if k>0:
                n = (axis+Vector3(rng.randf_range(-0.49,0.49),rng.randf_range(-0.45,0.45),0)).normalized()
            var h := maxf(absf(n.y)*pole, maxf(absf(n.x),absf(n.z)*depth)+belt*absf(n.y))
            cuts.append(n/(h*(1.0-rng.randf_range(0.12,0.38)*wear)))
    for i in cuts.size():
        faces.append(section(cuts,i))

func point(p: Vector3) -> Vector3:
    return at + frame * (p*radius)

func highest() -> Vector3:
    var best := at
    for poly in faces:
        for p in poly:
            var here := point(p)
            if here.y>best.y: best = here
    return best

func emit(mesh: Batch, idx: int, bevel := true) -> void:
    mesh.origin = at
    mesh.frame = frame
    mesh.rotation = frame.get_rotation_quaternion()
    mesh.scale = radius
    mesh.height = pole
    var key := Vector2(idx,radius)
    for j in faces.size():
        var poly := faces[j]
        if poly.size()<3: continue
        var mid := Vector3.ZERO
        for p in poly: mid += p
        mid /= float(poly.size())
        var q := cuts[j]
        var n := q.normalized()
        var color := Color(fposmod(phase+float(j)*0.618,1.0),wear,0.51 if j>=plane_count else 0.0,phase)
        if not bevel:
            for k in range(2,poly.size()):
                mesh.local_tri(poly[0],poly[k-1],poly[k],n,color,key)
            continue
        # The outer seam is shared by adjacent faces. Lift an inset polygon
        # off it, leaving a narrow sliver that catches the lamps in motion.
        var span := 10.0
        for k in poly.size():
            var edge := poly[k]-poly[k-1]
            if edge.length_squared()>0.0000001:
                span = minf(span,edge.normalized().cross(mid-poly[k]).length())
        var lift := minf(0.00155+0.0039*wear,0.13*span)
        var inward := minf(0.17,lift*1.43/maxf(0.0001,span))
        var rim := Color(color.r,wear,1.0,phase)
        var inside := PackedVector3Array()
        for p in poly: inside.append(p.lerp(mid,inward) + n*lift)
        for k in poly.size():
            mesh.local_tri(poly[k-1],poly[k],inside[k],n,rim,key)
            mesh.local_tri(poly[k-1],inside[k],inside[k-1],n,rim,key)
            if k>1: mesh.local_tri(inside[0],inside[k-1],inside[k],n,color,key)
