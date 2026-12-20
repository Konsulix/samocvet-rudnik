## One quartz crystal. Distances are in circumradii, y runs from foot to tip.
## The two sets of rhombohedra have the same inclination. The three smaller
## faces start 'delay' later, so only three large ones meet at the summit.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const A := 0.866025403784439
const K := 1.275
const RIM := A*K
const SIDES := [
    Vector3(1,0,0), Vector3(0.5,0,A), Vector3(-0.5,0,A),
    Vector3(-1,0,0), Vector3(-0.5,0,-A), Vector3(0.5,0,-A)
]
const CORNERS := [
    Vector3(A,0,-0.5), Vector3(A,0,0.5), Vector3(0,0,1),
    Vector3(-A,0,0.5), Vector3(-A,0,-0.5), Vector3(0,0,-1)
]

var foot: Vector3
var axes: Basis
var radius: float
var high: float
var double_tip: bool
var delay: float
var age: float
var phase: float
var rims: float
var chips := PackedVector4Array()
var polygons: Array[PackedVector3Array] = []
var normals := PackedVector3Array()
var first_chip: int
var first_vertex: int
var last_vertex: int
var purpose: String

func _init(p: Vector3, direction: Vector3, size: float, length: float, roll: float,
        wear: float, rng: RandomNumberGenerator, both := false, tag := "") -> void:
    foot = p
    axes = Basis(Quaternion(Vector3.UP, direction.normalized())) * Basis(Vector3.UP, roll)
    radius = size
    double_tip = both
    purpose = tag
    high = maxf(2.42 if both else 1.27, length/size)
    phase = rng.randf()
    # Quantise here too, to match the normalised vertex attribute in the shader.
    age = roundf(clampf(wear+rng.randf_range(-0.13,0.18),0.015,0.98)*255.0)/255.0
    delay = roundf(rng.randf_range(0.033,0.367)*510.0)/510.0
    rims = rng.randf_range(0.004,0.013) + 0.011*age
    var upper := _end(false)
    var lower: Array[PackedVector3Array] = []
    if double_tip:
        lower = _end(true)
    else:
        _face(PackedVector3Array(CORNERS),Vector3.DOWN)
        for i in 6:
            lower.append(PackedVector3Array([CORNERS[i],CORNERS[(i+1)%6]]))
    for i in 6:
        var wall := lower[i]
        upper[i].reverse()
        wall.append_array(upper[i])
        _face(wall,SIDES[i])
    first_chip = polygons.size()
    if radius >= 0.093:
        var count := clampi(floori(3.2*age+rng.randf_range(-0.20,0.91)),0,3)
        for i in count:
            _strike(rng)

func _face(poly: PackedVector3Array, outward: Vector3) -> void:
    polygons.append(poly)
    normals.append(outward.normalized())

# Cut each primary termination where it meets the smaller face to either
# side. This construction also supplies the stepped tops of the prism faces.
func _end(bottom: bool) -> Array[PackedVector3Array]:
    var sign_y := -1.0 if bottom else 1.0
    var up := Vector3.UP*sign_y
    var peak := Vector3.ZERO if bottom else up*high
    var shoulder := peak-up*RIM
    var minor := 0 if bottom else 1
    var edges: Array[PackedVector3Array] = []
    var spurs := PackedVector3Array()
    for i in 6:
        var side: Vector3 = SIDES[i]
        var start: Vector3 = shoulder+CORNERS[i]
        var finish: Vector3 = shoulder+CORNERS[(i+1)%6]
        var spur := peak+(side*(2.0/K)-up)*delay
        spurs.append(spur)
        if i%2 == minor:
            var rise := up*delay
            var offset := (finish-start)*(delay/RIM)
            var left := start+offset+rise
            var right := finish-offset+rise
            edges.append(PackedVector3Array([start,left,right,finish]))
            _face(PackedVector3Array([spur,left,right]),side*K+up)
        else:
            edges.append(PackedVector3Array([start,finish]))
    for i in range(1-minor,6,2):
        var j := (i+1)%6
        _face(PackedVector3Array([peak,spurs[i-1],edges[i-1][2],edges[i][0],
            edges[i][1],edges[j][1],spurs[j]]),SIDES[i]*K+up)
    return edges

func _strike(rng: RandomNumberGenerator) -> void:
    var corner: Vector3 = CORNERS[rng.randi_range(0,5)]
    var steep := rng.randf() < 0.27
    var rake := rng.randf_range(1.02,2.4) if steep else rng.randf_range(0.09,0.88)
    if double_tip and rng.randf()<0.42:
        rake = -rake
    var axis := (corner.rotated(Vector3.UP,rng.randf_range(-0.32,0.32))+Vector3.UP*rake).normalized()
    var depth := rng.randf_range(0.021,0.15)*(0.31+age)
    _clip(axis,_support(axis)-depth)

func _support(axis: Vector3) -> float:
    var far := -INF
    for polygon in polygons:
        for p in polygon:
            far = maxf(far,p.dot(axis))
    return far

# Aim at the visible shoulder, then truncate the termination obliquely.
# The same planes close the physical mesh and bound both optical paths.
func impact(stage: int, direction: Vector3, bridge := false) -> void:
    var face := axes.transposed()*direction
    var corner: Vector3 = CORNERS[0]
    for v: Vector3 in CORNERS:
        if v.dot(face)>corner.dot(face): corner = v
    var nick := (corner+Vector3.UP*0.46).normalized()
    var loss := 0.145 if stage==1 else (0.50 if stage==2 else 0.57)
    _clip(nick,_support(nick)-loss)
    if stage==1:
        var side := (corner.rotated(Vector3.UP,1.08)+Vector3.UP*0.24).normalized()
        _clip(side,_support(side)-0.098)
    else:
        var tilt := (Vector3.UP+corner.rotated(Vector3.UP,-0.87)*0.36).normalized()
        var level := high-minf(0.62,0.23*high) if stage==2 else high*(0.82 if bridge else 0.64)
        _clip(tilt,tilt.y*level)

func _clip(axis: Vector3, limit: float) -> void:
    var split := Plane(axis,limit)
    var cut := PackedVector3Array()
    for i in polygons.size():
        var poly := polygons[i]
        if poly.is_empty(): continue
        var prev := poly[-1]
        var before := split.distance_to(prev)
        var kept := PackedVector3Array()
        for p in poly:
            var now := split.distance_to(p)
            if (now>0.0) != (before>0.0):
                var point := prev.lerp(p,before/(before-now))
                cut.append(point)
                kept.append(point)
            if now<=0.0:
                kept.append(p)
            prev = p
            before = now
        polygons[i] = kept
    if cut.size() < 3: return
    var u := axis.cross(Vector3.UP).normalized()
    var v := axis.cross(u)
    var coords := PackedVector2Array()
    for p in cut:
        coords.append(Vector2(u.dot(p),v.dot(p)))
    var face := PackedVector3Array()
    var hull := Geometry2D.convex_hull(coords)
    for i in hull.size()-1:
        face.append(u*hull[i].x+v*hull[i].y+axis*split.d)
    _face(face,axis)
    chips.append(Vector4(axis.x,axis.y,axis.z,split.d))

func world(p: Vector3) -> Vector3:
    return foot+axes*p*radius

func tip() -> Vector3:
    return foot+axes.y*(radius*high)

func _draw_face(batch: Batch, poly: PackedVector3Array, n: Vector3,
        tint: Color, uv: Vector2, bevel: bool) -> void:
    if poly.size()<3: return
    if not bevel and uv.x<0:
        for j in range(2,poly.size()):
            batch.local_tri(poly[0],poly[j-1],poly[j],n,tint,uv)
        return
    # Roll just the last sliver of a facet toward the neighbouring face.
    # Shared edge positions stay welded, including the three-way corners.
    var center := Vector3.ZERO
    for p in poly:
        center += p
    center /= poly.size()
    if not bevel:
        for i in poly.size(): batch.local_tri(center,poly[i-1],poly[i],n,tint,uv)
        return
    var inner := PackedVector3Array()
    for i in poly.size():
        var a := (poly[i-1]-poly[i]).normalized()
        var b := (poly[(i+1)%poly.size()]-poly[i]).normalized()
        var inward := (a+b).normalized()
        if inward.dot(center-poly[i])<=0.0:
            inward = (center-poly[i]).normalized()
        var move := minf(0.22*center.distance_to(poly[i]),rims/maxf(0.26,inward.cross(a).length()))
        inner.append(poly[i]+inward*move)
    for i in inner.size():
        batch.local_tri(center,inner[i-1],inner[i],n,tint,uv)
    var lip := tint
    lip.a = maxf(0.38,lip.a)
    var mid := Vector3.UP*high*0.50
    var recess := rims*0.32
    for i in poly.size():
        var a := poly[i-1].lerp(mid,recess)
        var b := poly[i].lerp(mid,recess)
        batch.local_tri(a,b,inner[i],n,lip,uv)
        batch.local_tri(inner[i],inner[i-1],a,n,lip,uv)

func draw(batch: Batch, index: int) -> void:
    batch.origin = foot
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.scale = radius
    batch.height = -high if double_tip else high
    first_vertex = batch.positions.size()
    var uv := Vector2(index,radius)
    var tint := Color(phase,age,delay*2.0,0)
    for i in polygons.size():
        tint.a = 1.0 if i>=first_chip else 0.0
        _draw_face(batch,polygons[i],normals[i],tint,uv,radius>=0.094)
    last_vertex = batch.positions.size()

# Find a real front triangle near the visible part of a trait, including chips.
func marker(batch: Batch, target: Vector3, eye: Vector3) -> Array:
    var start := target+eye*radius*(high+2.0)
    var nearest := INF
    var best := []
    for i in range(first_vertex,last_vertex,3):
        var normal := batch.normals[i]
        if normal.dot(eye)<0.001: continue
        var hit: Variant = Geometry3D.ray_intersects_triangle(start,-eye,
                batch.positions[i],batch.positions[i+1],batch.positions[i+2])
        if hit != null and start.distance_squared_to(hit)<nearest:
            nearest = start.distance_squared_to(hit)
            best = [hit,normal]
    return best
