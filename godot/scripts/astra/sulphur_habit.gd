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
var aperture := Vector4.ZERO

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
static func clip(poly: PackedVector3Array, q: Vector3, limit := 1.0) -> PackedVector3Array:
    var result := PackedVector3Array()
    if poly.is_empty(): return result
    var a := poly[-1]
    var da := a.dot(q)-limit
    for b in poly:
        var db := b.dot(q)-limit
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

# A negative stepped pyramid in the broad +Z face. Fit the opening
# to all of the actual cuts, including any accidental damage.
func open_hopper() -> void:
    var origin := Vector3((phase-0.5)*0.061,(phase-0.36)*0.13,1.0/stops.z)
    var rx := 4.0
    var ry := 4.0
    for q in cuts:
        var gap := 1.0-origin.dot(q)
        if absf(q.x)>0.001: rx = minf(rx,gap/absf(q.x))
        if absf(q.y)>0.001: ry = minf(ry,gap/absf(q.y))
    aperture = Vector4(origin.x,origin.y,rx*0.88,ry*0.89)

func hopper_lip() -> Array:
    var p := Vector3(aperture.x+0.745*aperture.z,aperture.y-0.28*aperture.w,1.0/stops.z)
    return [point(p),frame.z]

func _terraces(mesh: Batch, poly: PackedVector3Array, shade: Color, key: Vector2) -> void:
    var origin := Vector3(aperture.x,aperture.y,0)
    var z := Vector3.BACK/stops.z
    var start := [1.0,0.741,0.475,0.294,0.0]
    var depth_z := [1.0,0.74,0.39,0.15,-0.12]
    for sx: float in [-1.0,1.0]:
        for sy: float in [-1.0,1.0]:
            var x := Vector3.RIGHT*sx
            var y := Vector3.UP*sy
            var edge := x/aperture.z + y/aperture.w
            var ledge := clip(poly,-x,-x.dot(origin))
            ledge = clip(ledge,-y,-y.dot(origin))
            ledge = clip(ledge,-edge,-1.0-edge.dot(origin))
            for i in range(2,ledge.size()):
                mesh.local_tri(ledge[0],ledge[i-1],ledge[i],Vector3.BACK,shade,key)
            for j in 4:
                # The shallow batter of each riser is also part of the
                # optical hull. See recess() in sulphur_ray.gdshaderinc.
                var high: float = depth_z[j]
                var low: float = depth_z[j+1]
                var r: float = start[j]
                var small: float = start[j+1]
                var lower := r-0.22*(high-low)
                var u := origin+z*high
                var v := origin+z*low
                var a := u+x*aperture.z*r
                var b := u+y*aperture.w*r
                var c := v+x*aperture.z*lower
                var d := v+y*aperture.w*lower
                var e := v+x*aperture.z*small
                var f := v+y*aperture.w*small
                var wall := Color(fposmod(shade.r+j*0.29,1.0),0.34+0.37*wear,0.51,phase)
                mesh.local_tri(a,b,c,-edge,wall,key)
                mesh.local_tri(c,d,b,-edge,wall,key)
                mesh.local_tri(c,d,e,Vector3.BACK,shade,key)
                if small>0.0: mesh.local_tri(e,f,d,Vector3.BACK,shade,key)

func surface(towards: Vector3) -> Array:
    var u := towards * frame
    var closest := -1.0
    var normal := Vector3.ZERO
    for q in cuts:
        var k := q.dot(u)
        if k>closest:
            normal = q
            closest = k
    return [point(u/closest),frame*normal.normalized()]

# Used only during placement. Intersect the convex interval in world
# units, including any fractures which removed part of a broad face.
func blocks(origin: Vector3, direction: Vector3) -> bool:
    var delta := origin-at
    var along := maxf(-delta.dot(direction),0.0)
    if (delta+direction*along).length_squared()>radius*radius*(pole*pole+1.23): return false
    var p := delta*frame
    var d := direction*frame
    var entry := 0.0
    var exit := 8.0
    for q in cuts:
        var denom := d.dot(q)
        var dist := radius-p.dot(q)
        if denom>0.00001: exit = minf(exit,dist/denom)
        elif denom< -0.00001: entry = maxf(entry,dist/denom)
        elif dist<0: return false
        if exit<entry: return false
    return true

# How far above the current centre can a horizontal slice of the rock
# touch the lower envelope? Include the poles and the centroid of each
# face. Seating continues past that first contact by part of one radius.
func first_touch(bed: RefCounted) -> float:
    var seat := -5.0
    for i in faces.size():
        var poly := faces[i]
        if poly.size()<3 or (frame*cuts[i]).y>0.0: continue
        var mid := Vector3.ZERO
        for p in poly:
            var delta := frame*(p*radius)
            mid += delta
            var y: float = bed.height(Vector2(at.x+delta.x,at.z+delta.z))
            if y> -2.0: seat = maxf(seat,y-delta.y)
        mid /= float(poly.size())
        var h: float = bed.height(Vector2(at.x+mid.x,at.z+mid.z))
        if h> -2.0: seat = maxf(seat,h-mid.y)
    return seat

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
        if aperture.z>0.0 and n.dot(Vector3.BACK)>0.99999:
            _terraces(mesh,poly,color,key)
            continue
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
