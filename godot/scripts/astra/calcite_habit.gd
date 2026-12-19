## Trigonal growth in a right-handed frame. The optic axis is local Y.
## The glass uses these same plane triplets, including the oblique waist.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
enum Form { TOOTH, RHOMB, NAIL }

var center: Vector3
var frame: Basis
var radius: float
var kind: Form
var wear: float
var tone: float
var length_y: float
var axes := PackedVector3Array()
var spacing := Vector3.ONE
var cuts := PackedVector4Array()
var planes: Array[Plane] = []
var faces: Array[PackedVector3Array] = []
var footprint := 0.0

# Each v gives six half-spaces |dot(p, R_y(120° i) v)| <= 1.
# Two opposed sets of steep planes produce scalene triangles. Varying
# their separation moves alternating vertices up and down the girdle.
func _init(at: Vector3, basis: Basis, size: float, form: Form, height: float,
        angle: float, truncation: float, rough: float, value: float, widths := Vector3.ONE) -> void:
    center = at
    frame = basis
    radius = size
    kind = form
    wear = rough
    tone = value
    length_y = height
    match kind:
        Form.TOOTH:
            _triplet(Vector3(cos(angle),1.0/height,sin(angle)))
            _triplet(Vector3(cos(angle),1.0/height,-sin(angle)))
            # A younger rhombohedral termination truncates just the summit.
            _triplet(Vector3(-0.49,1.0/(height*truncation),0.0))
            length_y *= truncation
        Form.RHOMB:
            spacing = widths
            _triplet(Vector3(1.0,1.0/height,0.0),widths)
            _triplet(Vector3(-0.48,0.32/height,0.0)*truncation)
            _triplet(Vector3(0.0,0.86*truncation/height,0.0))
        Form.NAIL:
            _triplet(Vector3(1.0,0.0,0.0))
            _triplet(Vector3(-angle,1.0/height,0.0))
            _triplet(Vector3(0.69,0.71/height,0.0)*truncation)

func _triplet(v: Vector3,widths := Vector3.ONE) -> void:
    axes.append(v/widths.x)
    var scale_v := v.length()
    for i in 3:
        var n := v.rotated(Vector3.UP,i*TAU/3.0)/scale_v
        # The exactly basal plane occurs only once.
        if i>0 and absf(n.y)>0.99999:
            break
        planes.append(Plane(n,widths[i]/scale_v))
        planes.append(Plane(-n,widths[i]/scale_v))

func _clip(polygon: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var out := PackedVector3Array()
    var a := polygon[-1]
    var da := limit.distance_to(a)
    for b in polygon:
        var db := limit.distance_to(b)
        if (da>0.000002)!=(db>0.000002):
            var p := a.lerp(b,clampf(da/(da-db),0,1))
            if p.distance_squared_to(a)>1e-10 and p.distance_squared_to(b)>1e-10:
                out.append(p)
        if db<=0.000002:
            out.append(b)
        a = b
        da = db
    return out

func _polygon(face: Plane) -> PackedVector3Array:
    var n := face.normal
    var u := n.cross(Vector3.UP if absf(n.y)<0.88 else Vector3.RIGHT).normalized()*6.0
    var v := n.cross(u)
    var q := face.get_center()
    var poly := PackedVector3Array([q-u-v,q-u+v,q+u+v,q+u-v])
    for limit in planes:
        if limit != face:
            poly = _clip(poly,limit)
            if poly.size()<3:
                return PackedVector3Array()
    return poly

func _cut(n: Vector3, distance: float) -> void:
    var face := Plane(n,distance)
    cuts.append(Vector4(n.x,n.y,n.z,distance))
    for i in faces.size():
        if not faces[i].is_empty():
            faces[i] = _clip(faces[i],face)
    faces.append(_polygon(face))
    planes.append(face)

func support(n: Vector3) -> float:
    var far := -INF
    for polygon in faces:
        for p in polygon:
            far = maxf(far,n.dot(p))
    return far

func finish(rng: RandomNumberGenerator, boundary: Plane = Plane()) -> void:
    for limit in planes:
        faces.append(_polygon(limit))
    if boundary.normal.length_squared()>0.5:
        _cut(frame.transposed()*boundary.normal,-boundary.distance_to(center)/radius)
    # Cleave corners in directions near the three rhombohedral normals.
    # A twin reserves one cut for its common plane.
    var count := clampi(roundi(2.4*wear+rng.randf_range(-0.5,0.5)),0,2-cuts.size())
    for i in count:
        var n := Vector3(1.0,rng.randf_range(0.39,0.74),rng.randf_range(-0.29,0.29))
        n = n.normalized().rotated(Vector3.UP,rng.randi_range(0,2)*TAU/3.0)
        if rng.randf()<0.34:
            n = -n
        var distance := support(n)
        _cut(n,distance-rng.randf_range(0.042,0.24)*(wear+0.18))
    while cuts.size()<2:
        cuts.append(Vector4(0,0,0,8))
    for poly in faces:
        for p in poly:
            footprint = maxf(footprint,p.length()*radius)

func to_root(p: Vector3) -> Vector3:
    return center+frame*(p*radius)

func contains(p: Vector3, allowance: float = 0.0) -> bool:
    var q := frame.transposed()*(p-center)/radius
    for limit in planes:
        if limit.distance_to(q)>allowance:
            return false
    return true

# Ray in root space, used by both the nursery and the callout picker.
func blocks(p: Vector3, direction: Vector3, pad := 0.0) -> bool:
    var delta := p-center
    var nearest := delta+direction*maxf(0.0,-delta.dot(direction))
    if nearest.length_squared()>(footprint+pad)*(footprint+pad):
        return false
    var origin := frame.transposed()*delta/radius
    var d := frame.transposed()*direction
    var lo := 0.0
    var hi := INF
    for plane in planes:
        var q := d.dot(plane.normal)
        var distance := pad/radius-plane.distance_to(origin)
        if q>0.00001:
            hi = minf(hi,distance/q)
        elif q< -0.00001:
            lo = maxf(lo,distance/q)
        elif distance<0.0:
            return false
        if hi<=lo:
            return false
    return true

# The unbroken faces are single planes. The two sides of a worn ridge
# sample the same local points along its length, right down to the nicks.
func emit(batch: Batch, index: int, grit: FastNoiseLite) -> void:
    batch.origin = center
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.scale = radius
    batch.height = length_y
    var uv := Vector2(index,radius)
    var ordinary := planes.size() - (1 if cuts[0].w<8 else 0) - (1 if cuts[1].w<8 else 0)
    var edge := (0.0039+0.008*wear)*(0.82+0.49*tone)
    for i in faces.size():
        var poly := faces[i]
        if poly.size()<3:
            continue
        var n := planes[i].normal
        var mid := Vector3.ZERO
        for p in poly:
            mid += p
        mid /= float(poly.size())
        var tint := Color(tone,wear,0.37 if i>=ordinary else 0.0,fposmod(0.75488*i+tone,1.0))
        var lip := PackedVector3Array()
        var inner := PackedVector3Array()
        for j in poly.size():
            var a := poly[j-1]
            var b := poly[j]
            var steps := clampi(roundi(a.distance_to(b)*radius*9.0),1,15)
            for k in steps:
                var p := a.lerp(b,float(k)/steps)
                var salt := grit.get_noise_3dv(p+Vector3.ONE*tone)
                var chip := smoothstep(0.22,0.73,salt)*wear*wear
                var width := edge*(1.0+0.71*salt)+0.041*chip
                lip.append(p*(1.0-0.42*width))
                inner.append(p.lerp(mid,clampf(1.8*width,0.002,0.19)))
        for j in lip.size():
            var a := inner[j-1]
            var b := inner[j]
            var c := lip[j]
            var d := lip[j-1]
            var rim := Color(tone,wear,1.0,tint.a)
            batch.local_tri(mid,a,b,n,tint,uv)
            batch.local_tri(a,d,c,n,rim,uv)
            batch.local_tri(a,c,b,n,rim,uv)
