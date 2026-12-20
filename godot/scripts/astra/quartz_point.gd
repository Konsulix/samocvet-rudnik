## One solid in units of its radius. Opposite prism faces have equal spacing,
## but the three spacings, the apex and the two rhombohedra are independent.
## The glass uses these same half-spaces for the return path of the ray.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const AXES := [Vector3.RIGHT, Vector3(-0.5,0,0.866025404), Vector3(-0.5,0,-0.866025404)]
const EPS := 0.00001
var origin: Vector3
var frame: Basis
var radius: float
var height: float
var widths: Vector4 # prism apothems, lower termination slope
var crown: Vector4 # crown offset XZ, r and z slopes
var chip := Vector4(0,0,0,100)
var fracture := Vector4(0,0,0,100)
var phase: float
var haze: float
var wear: float
var bevel: float
var faces: Array[PackedVector3Array] = []
var bounds := PackedVector4Array()
var tip: Vector3

func _init(rng: RandomNumberGenerator, foot: Vector3, direction: Vector3, roll: float,
        length: float, size: float, grade: float, pointed := false, flat := 1.0,
        youth := 0.0) -> void:
    origin = foot
    frame = Basis(Quaternion(Vector3.UP,direction.normalized())) * Basis(Vector3.UP,roll)
    radius = size
    height = length/size
    phase = rng.randf()
    haze = clampf(grade+rng.randf_range(-0.18,0.19),0.015,0.98)
    wear = clampf(0.39*grade+rng.randf_range(-0.044,0.66),0.018,0.99)
    var chip_chance := 0.12+0.69*wear
    bevel = rng.randf_range(0.011,0.020)+0.011*wear
    widths = Vector4(flat*rng.randf_range(0.79,0.94),rng.randf_range(0.79,0.93),
        rng.randf_range(0.80,0.94),rng.randf_range(0.95,1.35) if pointed else 0.36)
    var steep := minf(0.42*height,rng.randf_range(1.16,1.54))
    crown = Vector4(rng.randf_range(-0.14,0.14)*flat,rng.randf_range(-0.17,0.17),
        steep,rng.randf_range(0.60,0.94)*steep)
    # Keep the facet stream intact. Some small points are flattened blades,
    # others are squat, with one dominant rhomb and a displaced summit.
    if youth>0.0:
        widths.x *= 1.0+youth*(0.39*phase-0.31)
        crown.x *= 1.0+0.69*youth
        crown.y *= 1.0+0.72*youth
        crown.z *= 1.0+youth*(0.48*wear-0.30)
        crown.w *= 1.0+youth*(0.55*phase-0.32)
        haze = clampf(haze+youth*(0.84*phase-0.47),0.025,0.99)
        wear = clampf(wear+youth*(0.39-0.48*phase),0.03,1.0)
        bevel *= 1.0-0.37*youth
    tip = Vector3(crown.x,height,crown.y)
    _prism()
    for i in 3:
        var axis: Vector3 = AXES[i]
        var n := Vector3.UP + axis*crown.z
        _cut(n,n.dot(tip))
        n = Vector3.UP - axis*crown.w
        _cut(n,n.dot(tip))
        _cut(Vector3.DOWN + axis*widths.w,0)
        _cut(Vector3.DOWN - axis*widths.w,0)
    # A knocked shoulder or a flake split off the point. Keep the actual
    # cut, including its offset, for rays entering on the other side.
    if rng.randf() < chip_chance:
        var angle := rng.randf_range(0.0,TAU)
        var up := rng.randf_range(0.28,0.78) if rng.randf()<0.8 else rng.randf_range(1.1,2.4)
        if youth>0.0 and phase<0.44:
            up += youth*(1.15+2.6*wear)
        var n := Vector3(cos(angle),up,sin(angle)).normalized()
        var limit := -INF
        for face in faces:
            for p in face:
                limit = maxf(limit,p.dot(n))
        limit -= (0.03+0.16*wear+0.44*youth*wear)*rng.randf_range(0.6,1.34)
        chip = Vector4(n.x,n.y,n.z,limit)
        _cut(n,limit)

# A fresh break is separate from the seed's natural chip. Keep both
# planes for the transmitted ray and use the same cuts for the solid.
func break_tip(integ: int, bridge: bool, leader: bool) -> void:
    var across := frame.transposed()*Vector3(0.74 if phase>0.5 else -0.74,0,1)
    across.y = 0.0
    var tilt := 0.72+0.38*phase if integ>=50 else 0.15+0.26*phase
    var n := (Vector3.UP+across.normalized()*tilt).normalized()
    var limit := -INF
    for face in faces:
        for p in face: limit = maxf(limit,p.dot(n))
    if integ>=70:
        limit -= 0.15+0.036*phase
    elif integ>=50:
        limit -= 0.62+0.18*phase
    else:
        # Preserve both bridge supports and the centre of the inclusion.
        var left := 0.61+0.07*phase if leader else 0.41+0.21*phase
        if bridge: left = 0.82
        limit = height*n.y*left
    limit = maxf(limit,0.39+n.y*height*(0.50 if leader else 0.21))
    fracture = Vector4(n.x,n.y,n.z,limit)
    _cut(n,limit)

# The set of six lower rhombs has a regular hexagonal cross section.
# Stop there and leave that opening uncapped. The stem ends on its rim.
func open_base(level: float) -> void:
    _cut(Vector3.DOWN,-level)
    faces.pop_back()
    bounds.resize(bounds.size()-1)

func open_stem(apothem: float) -> void:
    widths = Vector4(apothem,apothem,apothem,widths.w)
    crown = Vector4.ZERO
    chip = Vector4(0,0,0,100)
    tip = Vector3.UP*height
    faces.clear()
    bounds.clear()
    _prism()
    for axis: Vector3 in AXES:
        _cut(Vector3.DOWN+axis*widths.w,0)
        _cut(Vector3.DOWN-axis*widths.w,0)
    _cut(Vector3.UP,height)
    faces.pop_back()
    bounds.resize(bounds.size()-1)

func _prism() -> void:
    # Six side quads. Their provisional ends will be completely cut away.
    var sides := PackedVector3Array()
    var ring := PackedVector3Array()
    for i in 6:
        sides.append(AXES[i%3] if i%2==0 else -AXES[i%3])
    for i in 6:
        var a := sides[i-1]
        var b := sides[i]
        var u := widths[(i+2)%3]
        var v := widths[i%3]
        ring.append((a*(u-0.5*v)+b*(v-0.5*u))/0.75)
    for i in 6:
        var n := sides[i]
        var a := ring[i]
        var b := ring[(i+1)%6]
        var end := Vector3.UP*(height+3.0)
        bounds.append(Vector4(n.x,n.y,n.z,widths[i%3]))
        faces.append(PackedVector3Array([a+Vector3.DOWN*3,b+Vector3.DOWN*3,b+end,a+end]))

# Clip the whole polyhedron, reusing cut vertices across all the faces.
# Always interpolate from the inside endpoint to preserve bitwise seams.
func _cut(n: Vector3, limit: float) -> void:
    var contour := {}
    for i in faces.size():
        var poly := faces[i]
        if poly.is_empty(): continue
        var next := PackedVector3Array()
        var a := poly[-1]
        var da := a.dot(n)-limit
        for b in poly:
            var db := b.dot(n)-limit
            if (da < -EPS and db > EPS) or (db < -EPS and da > EPS):
                var p := a.lerp(b,da/(da-db)) if da < 0 else b.lerp(a,db/(db-da))
                next.append(p)
                contour[p] = true
            if db <= EPS:
                next.append(b)
                if db >= -EPS: contour[b] = true
            a = b
            da = db
        if next.size() < 3: next.clear()
        faces[i] = next
    if contour.size()<3: return
    var center := Vector3.ZERO
    for p: Vector3 in contour: center += p
    center /= contour.size()
    var u := n.cross(Vector3.RIGHT).normalized()
    var v := u.cross(n).normalized()
    var angles := {}
    var points := contour.keys()
    for p: Vector3 in points:
        angles[p] = atan2(v.dot(p-center),u.dot(p-center))
    points.sort_custom(func(a: Vector3,b: Vector3) -> bool: return angles[a]<angles[b])
    faces.append(PackedVector3Array(points))
    bounds.append(Vector4(n.x,n.y,n.z,limit))

func world(p: Vector3) -> Vector3:
    return origin+frame*(p*radius)

# Project the badge onto a real face, even when a chip clipped its corner.
func anchor(level: float, toward := Vector3.BACK) -> Array:
    var start := Vector3.UP*minf(height*level,height-0.58)
    if fracture.y>0.0: start.y = minf(start.y,fracture.w/fracture.y-0.21)
    return project(start,toward)

func project(start: Vector3, toward: Vector3) -> Array:
    var ray := frame.transposed()*toward.normalized()
    var t := INF
    var outward := Vector3.UP
    for plane in bounds:
        var n := Vector3(plane.x,plane.y,plane.z)
        var rise := ray.dot(n)
        if rise <= 0.00001: continue
        var distance := (plane.w-n.dot(start))/rise
        if distance < t:
            t = distance
            outward = n.normalized()
    return [world(start+ray*t+outward*bevel*0.39),frame*outward]

func emit(batch: Batch, index: int) -> void:
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.origin = origin
    batch.scale = radius
    batch.height = height
    var uv := Vector2(index,radius)
    var glaze := Color(phase,haze,0.0,wear)
    var edge := Color(phase,haze,1.0,wear)
    for k in faces.size():
        var poly := faces[k]
        if poly.size()<3: continue
        var plane := bounds[k]
        var n := Vector3(plane.x,plane.y,plane.z).normalized()
        var center := Vector3.ZERO
        for p in poly: center += p
        center /= poly.size()
        # The narrow bevel is actual geometry. Stop short of the inradius
        # on the very small triangular faces left between rhombohedra.
        var span := bevel
        for i in poly.size():
            var dir := (poly[i]-poly[i-1]).normalized()
            span = minf(span,0.37*(poly[i]-center).cross(dir).length())
            var next := poly[(i+1)%poly.size()]-poly[i]
            var sine := sqrt(maxf(0.0,(1.0+dir.dot(next.normalized()))*0.5))
            span = minf(span,0.31*minf(next.length(),poly[i].distance_to(poly[i-1]))*sine)
        glaze.b = 0.49 if plane == chip or plane == fracture else 0.0
        # A sliver between almost coincident faces needs no extra bevel.
        if span < 0.0014:
            for i in range(2,poly.size()):
                batch.local_tri(poly[0],poly[i-1],poly[i],n,glaze,uv)
            continue
        var rise := n*span*0.39
        var ring := PackedVector3Array()
        for i in poly.size():
            var a := poly[i-1]-poly[i]
            var b := poly[(i+1)%poly.size()]-poly[i]
            var bisect := (a.normalized()+b.normalized()).normalized()
            var width := span/maxf(0.00001,bisect.cross(a.normalized()).length())
            ring.append(poly[i]+bisect*width+rise)
        for i in poly.size():
            batch.local_tri(center+rise,ring[i-1],ring[i],n,glaze,uv)
            batch.local_tri(ring[i-1],poly[i-1],ring[i],n,edge,uv)
            batch.local_tri(ring[i],poly[i-1],poly[i],n,edge,uv)
