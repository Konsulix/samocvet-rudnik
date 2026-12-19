## A mixed garnet habit. Coordinates are fractions of the long diagonal
## radius of the unmodified dodecahedron. No state shared between finds.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const MAX_SCARS := 3

var center: Vector3
var frame: Basis
var radius: float
var cut: float
var wear: float
var tone: float
var bevel: float
var planes: Array[Plane] = []
var scars := PackedVector4Array()
var faces: Array[PackedVector3Array] = []
var intact: int

func _init(p: Vector3, basis: Basis, size: float, habit: float, age: float, rng: RandomNumberGenerator) -> void:
    center = p
    frame = basis
    cut = habit
    radius = size * 2.0 / cut
    wear = age
    tone = rng.randf()
    bevel = rng.randf_range(0.0016,0.0065) + 0.011*wear
    # |x|+|y| <= 1 and 2|x|+|y|+|z| <= cut, cyclically.
    for i in 3:
        for a: float in [-1.0,1.0]:
            for b: float in [-1.0,1.0]:
                var n := Vector3.ZERO
                n[i] = a
                n[(i+1)%3] = b
                if cut > 1.5001:
                    _plane(n,1.0)
                if cut < 1.9999:
                    n[i] *= 2.0
                    for c: float in [-1.0,1.0]:
                        n[(i+2)%3] = c
                        _plane(n,cut)
    intact = planes.size()
    for i in intact:
        faces.append(_section(i))
    var chips := clampi(roundi(3.35*age + rng.randf_range(-0.49,0.58)),0,MAX_SCARS)
    for i in chips:
        _chip(rng)
    while scars.size() < MAX_SCARS:
        scars.append(Vector4(0,0,0,2))

func _plane(n: Vector3, distance: float) -> void:
    planes.append(Plane(n.normalized(),distance/n.length()))

# Clip a polygon in its own plane. Use the same signed distances for
# both sides of each new edge, including the accidental fracture planes.
func _clip(poly: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var out := PackedVector3Array()
    if poly.is_empty():
        return out
    var prev := poly[-1]
    var before := limit.distance_to(prev)
    for p in poly:
        var after := limit.distance_to(p)
        if (before>0.000002) != (after>0.000002):
            var q := prev.lerp(p,clampf(before/(before-after),0.0,1.0))
            if q.distance_squared_to(p)>1e-10 and q.distance_squared_to(prev)>1e-10:
                out.append(q)
        if after<=0.000002:
            out.append(p)
        prev = p
        before = after
    return out

func _section(index: int) -> PackedVector3Array:
    var face := planes[index]
    var t := face.normal.cross(Vector3.UP if absf(face.normal.y)<0.89 else Vector3.RIGHT).normalized()*1.6
    var s := t.cross(face.normal)
    var p := face.normal*face.d
    var poly := PackedVector3Array([p-t-s,p+t-s,p+t+s,p-t+s])
    for i in planes.size():
        if i != index:
            poly = _clip(poly,planes[i])
            if poly.size()<3:
                return PackedVector3Array()
    return poly

func _chip(rng: RandomNumberGenerator) -> void:
    var axis := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
    var far := 0.0
    for polygon in faces:
        for p in polygon:
            far = maxf(far,axis.dot(p))
    var gap := rng.randf_range(0.018,0.163) * (0.25+wear)
    var d := far - gap
    scars.append(Vector4(axis.x,axis.y,axis.z,d))
    var split := Plane(axis,d)
    planes.append(split)
    for i in faces.size():
        faces[i] = _clip(faces[i],split)
    faces.append(_section(planes.size()-1))

func surface(direction: Vector3) -> Array:
    var ray := frame.transposed()*direction.normalized()
    var reach := INF
    var n := Vector3.ZERO
    for face in planes:
        var denom := face.normal.dot(ray)
        if denom > 0.00001 and face.d/denom < reach:
            reach = face.d/denom
            n = face.normal
    return [center+frame*ray*reach*radius,frame*n]

# Work backwards from a point in the inclusion to the face through
# which the card's initial view sees it. Directions are in root space.
func sightline(focus: Vector3) -> Vector3:
    var eye := frame.transposed()*Vector3(0,0.21,1).normalized()
    var target := frame.transposed()*focus
    var best := 0.16
    var ray := focus+Vector3(0,0.13,0.60)
    for face in planes:
        var n := face.normal
        var c := n.dot(eye)
        if c<best:
            continue
        var d := -0.562*eye+n*(0.562*c-sqrt(1.0-0.562*0.562*(1.0-c*c)))
        var p := target-d*(face.distance_to(target)/n.dot(d))
        var fits := true
        for side in planes:
            if side.distance_to(p)>0.00001:
                fits = false
                break
        if fits:
            ray = frame*p
            best = c
    return ray

func pin(batch: Batch, first: int, direction: Vector3) -> Array:
    var ray := direction.normalized()
    var start := center+ray*radius*1.32
    for i in range(first,batch.positions.size(),3):
        if batch.normals[i].dot(ray)<=0.0:
            continue
        var hit: Variant = Geometry3D.ray_intersects_triangle(start,-ray,
            batch.positions[i],batch.positions[i+1],batch.positions[i+2])
        if hit != null:
            return [hit,batch.normals[i]]
    return surface(direction)

func draw(batch: Batch, id: int) -> void:
    batch.origin = center
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.scale = radius
    batch.height = cut
    var uv := Vector2(id,radius)
    var steps := 7 if radius>0.42 else (4 if radius>0.20 else 2)
    var grit := FastNoiseLite.new()
    grit.seed = int(tone*100000.0)+973
    grit.frequency = 4.91
    grit.fractal_octaves = 3
    for i in faces.size():
        var poly := faces[i]
        if poly.size() < 3:
            continue
        var mid := Vector3.ZERO
        for p in poly:
            mid += p
        mid /= float(poly.size())
        var n := planes[i].normal
        var color := Color(tone,wear,1.0 if i>=intact else 0.0)
        var width := INF
        for j in poly.size():
            var line := (poly[j]-poly[j-1]).normalized()
            width = minf(width,line.cross(mid-poly[j]).length())
        # A continuous 3D field evaluated on the *shared* edge cuts
        # matching notches into both faces. Keep the centre planar.
        var lip := PackedVector3Array()
        var skin := PackedVector3Array()
        var breaks := PackedFloat32Array()
        for j in poly.size():
            var a := poly[j-1]
            var b := poly[j]
            for k in steps:
                var p := a.lerp(b,k/float(steps))
                var f := grit.get_noise_3dv(p)
                var damage := smoothstep(0.08,0.67,f)*wear*wear
                var dent := 0.048*damage
                var inset := minf(0.37,(bevel*(1.0+f*wear*0.75)+1.16*dent)/maxf(0.002,width))
                lip.append(p*(1.0-0.43*bevel-dent))
                skin.append(p.lerp(mid,inset))
                breaks.append(damage)
        for j in lip.size():
            var u := skin[j-1]
            var v := skin[j]
            var a := lip[j-1]
            var b := lip[j]
            var edge := Color(tone,wear,minf(1.0,0.5+maxf(breaks[j-1],breaks[j])))
            batch.local_tri(mid,u,v,n,color,uv)
            batch.local_tri(u,a,b,a+b,edge,uv)
            batch.local_tri(u,b,v,a+b,edge,uv)
