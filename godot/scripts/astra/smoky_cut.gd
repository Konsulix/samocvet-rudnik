## One smoky prism. The growth planes used here are also the optical boundary.
## Coordinates are in radii, +Y along c, the first pair of m faces normal to Z.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const N := [Vector3.BACK, Vector3(0.866025404,0,0.5), Vector3(0.866025404,0,-0.5),
        Vector3.FORWARD, Vector3(-0.866025404,0,-0.5), Vector3(-0.866025404,0,0.5)]
# Up to ten leaders and nine pockets of at most 6 + 10 younger points.
const LIMIT := 160

var origin: Vector3
var frame: Basis
var radius: float
var height: float
var walls := Vector4(0.8660254,0.8660254,0.8660254,1.23)
var crown := Vector4(0,0,0.125,0)
var strike := Vector4(0,0,0,10)
var root_plane := Plane()
var index: int
var polish: float
var phase: float
var young := false
var bevel := 0.0
var tip: Vector3
var planes: Array[Plane] = []
var faces: Array[PackedVector3Array] = []
var impacts: Array[Plane] = []
var intact_faces: Array[PackedVector3Array] = []
var retained := 1.0

func _init(base: Vector3, direction: Vector3, size: float, length: float, turn: float,
        slot: int, rng: RandomNumberGenerator, wear: float, double: bool = false,
        flatness: float = 1.0) -> void:
    origin = base
    radius = size
    height = length / size
    frame = Basis(Quaternion(Vector3.UP,direction.normalized())) * Basis(Vector3.UP,turn)
    index = slot
    phase = rng.randf()
    polish = clampf(wear*rng.randf_range(0.59,1.34),0.015,1.0)
    if index < 15:
        walls = Vector4(rng.randf_range(0.80,0.92)*flatness, rng.randf_range(0.79,0.95),
                rng.randf_range(0.79,0.95),rng.randf_range(1.09,1.40))
        crown = Vector4(rng.randf_range(-0.124,0.124),rng.randf_range(-0.085,0.085),
                rng.randf_range(0.055,0.34),float(double))
        bevel = rng.randf_range(0.009,0.017)*(1.0+0.57*polish)
        if rng.randf() < polish * (0.50 if index==0 else 0.82):
            _chip(rng)
    tip = origin+frame*Vector3(crown.x,height,crown.y)*radius

## Independent overgrowth and damage, without changing the parent habit's
## sequence. Even a very small shard has its own optical exit planes.
func weather_young(rng: RandomNumberGenerator, juvenile: bool) -> void:
    young = true
    var amount := 1.0 if juvenile else 0.53
    height = maxf(2.51,height*(1.0+amount*rng.randf_range(-0.31,0.28)))
    walls.x = rng.randf_range(0.61,0.95)
    walls.y = rng.randf_range(0.76,0.99)
    walls.z = rng.randf_range(0.73,0.98)
    walls.w = rng.randf_range(1.09,1.42)
    crown = Vector4(rng.randf_range(-0.22,0.22),rng.randf_range(-0.16,0.16),
            rng.randf_range(0.04,0.43),0)
    tip = origin+frame*Vector3(crown.x,height,crown.y)*radius
    polish = clampf(0.62*polish+rng.randf_range(-0.06,0.74),0.045,1.0)
    if rng.randf()<0.17+0.52*polish:
        _chip(rng)
        if rng.randf()<0.58:
            var n := Vector3(strike.x,rng.randf_range(1.35,3.8),strike.z).normalized()
            strike = Vector4(n.x,n.y,n.z,rng.randf_range(0.14,0.59))
        else:
            strike.w = rng.randf_range(0.085,0.32)

## Large, inclined crystals can otherwise puncture the underside of a
## shallow ledge. Express its buried seam in this crystal's coordinates.
func root_limit(slope: Vector2,depth: float) -> void:
    var n := Vector3(slope.x,-1,slope.y)
    var limit := (depth-n.dot(origin))/radius
    if limit>1.3*n.length() and n.dot(frame.y)<0.0: return
    root_plane = Plane(frame.transposed()*n,limit).normalized()

func _chip(rng: RandomNumberGenerator) -> void:
    # Oblique percussion on one shoulder or the end of the point.
    var k := rng.randi_range(0,5)
    var normal: Vector3 = (N[k]+N[(k+1)%6]).normalized()
    normal = normal.rotated(Vector3.UP,rng.randf_range(-0.24,0.24))
    var slope := rng.randf_range(0.13,0.62)
    if rng.randf()<0.23: slope = rng.randf_range(1.54,3.8)
    normal = (normal + Vector3.UP*slope).normalized()
    # Distance chosen after the undamaged polyhedron has grown.
    strike = Vector4(normal.x,normal.y,normal.z,rng.randf_range(0.035,0.20)*polish)

func _trim(poly: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var cut := PackedVector3Array()
    if poly.is_empty(): return cut
    var prev := poly[-1]
    var da := limit.distance_to(prev)
    for p in poly:
        var db := limit.distance_to(p)
        if (da<0.0)!=(db<0.0):
            cut.append(prev.lerp(p,da/(da-db)))
        if db<0.0: cut.append(p)
        da = db
        prev = p
    return cut

func _push(poly: PackedVector3Array, normal: Vector3) -> void:
    var clean := PackedVector3Array()
    for i in poly.size():
        if poly[i].distance_squared_to(poly[i-1]) > 1e-9: clean.append(poly[i])
    if clean.size()<3: return
    planes.append(Plane(normal.normalized(),clean[0]))
    faces.append(clean)

func _form() -> void:
    # Solve adjacent face pairs for a slightly uneven six-sided section.
    var rim := PackedVector3Array()
    var roofs: Array[Plane] = []
    var apex := Vector3(crown.x,height,crown.y)
    for k in 6:
        var a: Vector3 = N[k-1]
        var b: Vector3 = N[k]
        var u: float = walls[(k+5)%3]
        var v: float = walls[k%3]
        rim.append((a*(u-0.5*v)+b*(v-0.5*u)) / 0.75)
        var up := Vector3.UP + b*walls.w
        roofs.append(Plane(up,up.dot(apex)+(k%2)*crown.z))
        if crown.w>0.5:
            var down := Vector3.DOWN + b*walls.w
            roofs.append(Plane(down,-down.dot(Vector3(crown.x,0,crown.y))+((k+1)%2)*crown.z))
    for k in 6:
        var a := rim[k]
        var b := rim[(k+1)%6]
        var contour := PackedVector3Array([a,b,b+Vector3.UP*height,a+Vector3.UP*height])
        for roof in roofs: contour = _trim(contour,roof)
        _push(contour,N[k])
    if crown.w<0.5: _push(rim,Vector3.DOWN)
    for i in roofs.size():
        var roof := roofs[i]
        var contour := PackedVector3Array()
        for v in rim:
            contour.append(v-Vector3.UP*roof.distance_to(v)/roof.normal.y)
        for j in roofs.size():
            if j!=i: contour = _trim(contour,roofs[j])
        _push(contour,roof.normal)
    if root_plane.normal!=Vector3.ZERO: _slice(root_plane)
    if strike.w<1.0: _fracture()

func _fracture() -> void:
    var normal := Vector3(strike.x,strike.y,strike.z)
    var far := -INF
    for polygon in faces:
        for v in polygon: far = maxf(far,v.dot(normal))
    strike.w = far-strike.w
    if not _slice(Plane(normal,strike.w)): strike = Vector4(0,0,0,10)

func _slice(cut: Plane) -> bool:
    var normal := cut.normal
    var clipped: Array[PackedVector3Array] = []
    var cap := PackedVector3Array()
    var center := Vector3.ZERO
    var top := -INF
    for polygon in faces:
        var contour := _trim(polygon,cut)
        clipped.append(contour)
        for p in contour:
            if p.y>top:
                top = p.y
                tip = origin+frame*p*radius
            if absf(cut.distance_to(p))>0.00001: continue
            var unique := true
            for other in cap:
                if p.distance_squared_to(other)<1e-9: unique = false
            if unique:
                cap.append(p)
                center += p
    if cap.size()<3: return false
    faces = clipped
    center /= cap.size()
    var u := (cap[0]-center).normalized()
    var v := normal.cross(u)
    var indices: Array[Vector2] = []
    for i in cap.size():
        var p := cap[i]-center
        indices.append(Vector2(atan2(p.dot(v),p.dot(u)),i))
    indices.sort()
    var sorted := PackedVector3Array()
    for item in indices: sorted.append(cap[int(item.y)])
    _push(sorted,normal)
    return true

func _emit_face(batch: Batch, poly: PackedVector3Array, n: Vector3, tint: Color) -> void:
    if poly.size()<3: return
    var uv := Vector2(2*index,radius)
    if bevel<=0.0:
        for k in range(2,poly.size()):
            batch.local_tri(poly[0],poly[k-1],poly[k],n,tint,uv)
        return
    # A thin, real light-catching bevel. The common perimeter stays welded.
    var inner := PackedVector3Array()
    var center := Vector3.ZERO
    for p in poly: center += p
    center /= poly.size()
    var rise := n * bevel * 0.40
    for k in poly.size():
        var a := poly[k-1]-poly[k]
        var b := poly[(k+1)%poly.size()]-poly[k]
        var across := (a.normalized()+b.normalized()).normalized()
        var width := bevel/maxf(0.25,across.cross(b.normalized()).length())
        var inset := minf(0.31*minf(a.length(),b.length()),width)
        inner.append(poly[k]+across*inset+rise)
    for k in poly.size():
        var a := inner[k-1]
        var b := inner[k]
        batch.local_tri(center+rise,a,b,n,tint,uv)
        batch.local_tri(a,poly[k-1],b,n,tint,uv+Vector2.RIGHT)
        batch.local_tri(b,poly[k-1],poly[k],n,tint,uv+Vector2.RIGHT)

## Later impacts cut the already weathered solid. Preserve the old polygons
## for the druzy pass so that fresh fractures never grow new grains.
func _damage(stage: int) -> void:
    intact_faces = faces.duplicate()
    var across := (frame.transposed()*Vector3.BACK).slide(Vector3.UP).normalized()
    var side := 1.0 if phase>0.5 else -1.0
    for j in 2:
        var azimuth := side*(0.74+0.29*phase-1.82*j)
        var rake := 0.81-0.18*j
        var level := height-0.22+0.044*j
        if stage==2:
            rake = 0.91-0.42*j
            level = height-minf(1.02-0.31*j,0.28*height)
        elif stage==3:
            rake = 0.29+0.12*phase
            level = height*(0.61+0.055*phase)+0.085*j
        var n := Vector3.UP+across.rotated(Vector3.UP,azimuth)*rake
        var plane := Plane(n,level).normalized()
        if _slice(plane):
            impacts.append(plane)
            retained = minf(retained,level/height)

func emit(batch: Batch,stage: int = 0) -> void:
    _form()
    var first_break := faces.size()-int(strike.y>0.0)
    if stage>0: _damage(stage)
    batch.origin = origin
    batch.frame = frame
    batch.scale = radius
    batch.rotation = frame.get_rotation_quaternion()
    batch.height = height
    for i in faces.size():
        var broken := i>=first_break
        var shade := Color(phase,polish,float(broken),float(young))
        _emit_face(batch,faces[i],planes[i].normal,shade)

## Frontmost visible boundary near an axial fraction, in root coordinates.
func pin(fraction: float) -> Array:
    var dir := frame.transposed()*Vector3(0,0.17,1).normalized()
    var p := Vector3.UP*(height*minf(fraction,retained*0.94))
    var reach := INF
    var normal := Vector3.BACK
    for plane in planes:
        var slope := plane.normal.dot(dir)
        if slope<=0.0001: continue
        var d := -plane.distance_to(p)/slope
        if d<reach:
            reach = d
            normal = plane.normal
    return [origin+frame*(p+dir*reach)*radius,frame*normal]
