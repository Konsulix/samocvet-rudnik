## A closed, slightly tapered beryl. The mesh, internal ray, wet cavity
## and crystal coating all use these same support planes, in units of r.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const VIEW := Vector3(0,0.215,1)
const AXES := [Vector3.BACK,Vector3(0.8660254,0,0.5),Vector3(-0.8660254,0,0.5)]
const LIMIT := 16

var center: Vector3
var frame: Basis
var radius: float
var half: float
var taper: float
var top: float
var bottom: float
var plus := Vector3.ZERO
var minus := Vector3.ZERO
var salt: float
var wear: float
var age: float
var joint: Vector2
var bevel: float
var body := Poly.new()
var scars := PackedVector4Array()
var coat: Facets
var hull := PackedVector2Array()
var rng := RandomNumberGenerator.new()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(seed_v: int, foot: Vector3, direction: Vector3, length: float, size: float,
        roll: float, weather: float, damage: int, double_end: bool,collar := 0.0,
        socket := Vector2.ZERO,with_coat := false) -> void:
    rng.seed=seed_v
    var axis := direction.normalized()
    frame=Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    center=foot+axis*(length*0.5)
    radius=size
    joint=socket
    half=length/(2.0*radius)
    salt=rng.randf()
    age=rng.randf()
    wear=weather
    bevel=_f(0.008,0.018)*(1.0+wear*0.46)
    taper=_f(-0.064,0.069)/half
    # Six independent growth speeds retain the 120 degree corners.
    # Side apothems are measured at mid-height. k sets the inclination
    # of the low second-order faces just under each flat termination.
    top=minf(_f(0.047,0.219)*(0.86+0.44*wear),half*0.28)
    bottom=minf(_f(0.064,0.22) if double_end else 0.03,half*0.24)
    if collar>0.0: bottom=minf(half*0.59,collar)
    var scale_v := Vector3(1.43,half,1.43)
    for i in body.faces.size():
        var poly := body.faces[i]
        for j in poly.size(): poly[j]*=scale_v
        body.faces[i]=poly
        body.planes[i]=Plane(body.planes[i].normal,poly[0])
    for i in 3:
        plus[i]=_f(0.799,0.934)
        minus[i]=_f(0.798,0.932)
        body.cut(AXES[i]+Vector3.UP*taper,plus[i])
        body.cut(-AXES[i]+Vector3.UP*taper,minus[i])
    var ends := body.planes.size()
    for i in 3:
        for sign_v: float in [1.0,-1.0]:
            var n: Vector3=AXES[i]*sign_v+Vector3.UP*taper
            var apothem := plus[i] if sign_v>0 else minus[i]
            body.cut(Vector3.UP+n*0.74,half+0.74*apothem-top)
            body.cut(Vector3.DOWN+n*0.83,half+0.83*apothem-bottom)
    # The planting field and the dust predate the blow. Start them from
    # these original faces so losing a corner does not replant the ledges.
    var intact := body.planes.size()
    coat=Facets.new(center,frame,radius)
    var outline := PackedVector2Array()
    for i in body.faces.size():
        var face := body.faces[i]
        if face.size()<3: continue
        coat.add(face,body.planes[i].normal)
        for corner in face:
            var site := world(corner)
            outline.append(Vector2(site.x,site.z))
    hull=Geometry2D.convex_hull(outline)
    if with_coat:
        var state := rng.state
        var growth := body
        body=Poly.new()
        body.planes=growth.planes.duplicate()
        body.faces=growth.faces.duplicate()
        _break(3)
        coat.deepest.append_array(body.planes.slice(intact))
        body=growth
        scars.clear()
        rng.state=state
    _break(damage)
    coat.planes.append_array(body.planes.slice(intact))
    # end index, start of the fresh cleavage faces
    cap_index=ends
    break_index=intact

var cap_index: int
var break_index: int

func _strike(n: Vector3, depth: float) -> void:
    var cut := n.normalized()
    var d := maxf(minf(0.19,half*0.38),body.support(cut)-depth)
    # The protected cylinder is inside both intergrown bodies. A strike
    # can tear off the shoulder, but cannot leave a detached upper tier.
    if joint.x>0.0:
        var guard := joint.x*Vector2(cut.x,cut.z).length()+joint.y*half*absf(cut.y)
        d=maxf(d,guard)
    body.cut(cut,d)
    scars.append(Vector4(cut.x,cut.y,cut.z,d))

func _break(stage: int) -> void:
    var eye := frame.transposed()*VIEW
    var turn := -1.0 if _f(0,1)<0.5 else 1.0
    var front := Vector3(eye.x,0,eye.z).normalized()
    if front.length_squared()<0.5: front=Vector3.BACK
    var flank := front.rotated(Vector3.UP,turn*_f(0.51,1.12))
    # A stone can be pristine yet have a rough patch left by growth.
    var young_notch := _f(0,1)<0.42+0.43*wear
    if stage>0 or young_notch:
        var notch := _f(0.025,0.12) if stage==0 else _f(0.286,0.415)
        _strike(flank+Vector3.UP*_f(0.71,1.31),notch*clampf(half*0.70,0.53,1.0))
    if stage>=2:
        var side := front.rotated(Vector3.UP,turn*_f(0.19,0.52))
        var depth := _f(0.49,0.73) if stage==2 else _f(0.67,1.04)
        _strike(side+Vector3.UP*_f(0.87,1.52),depth*clampf(half*0.82,0.56,1.0))
    if stage==3:
        var shoulder := front.rotated(Vector3.UP,-turn*_f(0.75,1.36))
        _strike(Vector3.UP+shoulder*_f(0.39,0.82),0.57*half+minf(0.45,half*0.42))

# Trapiche sectors continue towards the base. Sample the shallowest
# transverse section whose central ring survived the actual damage.
func wheel() -> float:
    var level := half-minf(0.167,0.27*half)
    for cut in scars:
        if cut.y<0.09: continue
        var margin := 0.14+0.38*Vector2(cut.x,cut.z).length()
        level=minf(level,(cut.w-margin)/cut.y)
    return maxf(level,-half*0.21)

func world(p: Vector3) -> Vector3:
    return center+frame*(p*radius)

func specimen_planes() -> Array[Plane]:
    var bounds: Array[Plane]=[]
    for plane in body.planes:
        bounds.append(Plane(frame*plane.normal,plane.d))
    return bounds

# A target on an early growth plane may have been lost to a blow.
# Start the projected ray inside the remaining solid even in that case.
func pin(local := Vector3.ZERO, front := VIEW) -> Array:
    var dir := frame.transposed()*front
    var extent := body.reach(local)
    if extent<1.01: local*=extent*0.94
    var normal := Vector3.ZERO
    var best := INF
    for plane in body.planes:
        var rate := plane.normal.dot(dir)
        if rate<=0.00001: continue
        var distance := -plane.distance_to(local)/rate
        if distance<best:
            best=distance
            normal=plane.normal
    return [world(local+dir*best),frame*normal]

func emit(batch: Batch, id: int) -> void:
    batch.origin=center
    batch.frame=frame
    batch.rotation=frame.get_rotation_quaternion()
    batch.scale=radius
    batch.height=half
    var uv := Vector2(id,radius)
    for i in body.faces.size():
        var poly := body.faces[i]
        if poly.size()<3: continue
        var code := 0.0 if i<cap_index else (0.32 if i<break_index else 0.56+0.087*float(i-break_index))
        var shade := Color(salt,wear,code,age)
        var n := body.planes[i].normal
        var mid := Poly.mean(poly)
        # One triangle fan for the shared film area integral, surrounded
        # by slender real facets. Clamp the lip on tiny slivers.
        var inset := PackedVector3Array()
        var width := bevel*(0.62 if code>0.5 else 1.0)
        for j in poly.size():
            var a := poly[j-1]
            var b := poly[j]
            width=minf(width,0.37*(mid-Geometry3D.get_closest_point_to_segment(mid,a,b)).length())
        var rise := n*width*0.335
        for j in poly.size():
            var a := poly[j-1]-poly[j]
            var b := poly[(j+1)%poly.size()]-poly[j]
            var axis := (a.normalized()+b.normalized()).normalized()
            var push := width/maxf(0.16,axis.cross(a.normalized()).length())
            inset.append(poly[j]+axis*minf(push,0.32*minf(a.length(),b.length()))+rise)
        var edge := Color(salt,wear,1.0,age)
        for j in poly.size():
            batch.local_tri(mid+rise,inset[j-1],inset[j],n,shade,uv)
            batch.local_tri(inset[j-1],poly[j-1],poly[j],n,edge,uv)
            batch.local_tri(inset[j-1],poly[j],inset[j],n,edge,uv)
