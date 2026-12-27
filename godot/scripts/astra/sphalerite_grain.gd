## Zinc blende. Two tetrahedra grow at different rates on the same cubic
## lattice. A short or long threefold axis also permits tabular twins.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const AXIS := Vector3(0.577350269, 0.577350269, 0.577350269)
const SIDE := Vector3(-0.816496581, 0.40824829, 0.40824829)
const FACE := [Vector3(1,1,1), Vector3(1,-1,-1), Vector3(-1,1,-1), Vector3(-1,-1,1)]
const PAIR := [Vector3(1,1,0), Vector3(0,1,1), Vector3(1,0,1),
        Vector3(1,-1,0), Vector3(0,1,-1), Vector3(-1,0,1)]
const EYE := Vector3(0,0.205,1)

var center: Vector3
var frame: Basis
var scale: float
var stretch: float
var salt: float
var wear: float
var tone: float
var positive := Vector4.ZERO
var negative := Vector4.ZERO
var bevel: float
var limit: float
var cut := Vector4(0,1,0,8)
var second := Vector4(0,1,0,8)
var fracture := Vector4(0,1,0,8)
var flake := Vector4(0,1,0,8)
var intact: int
var joints := PackedVector3Array()
var crystal := Poly.new()
var original: int
var rng := RandomNumberGenerator.new()
var source: int
var habit: float
var age: float

static func orient(axis: Vector3, roll: float) -> Basis:
    var canonical := Basis(AXIS.cross(SIDE), AXIS, SIDE).transposed()
    return Basis(Quaternion(Vector3.UP,axis.normalized())) * Basis(Vector3.UP,roll) * canonical

func _init(seed_v: int, origin: Vector3, attitude: Basis, size: float, aspect: float,
        polarity: float, weather: float, shade: float, small := false) -> void:
    source = seed_v
    habit = polarity
    age = weather
    rng.seed = seed_v
    center = origin
    frame = attitude
    scale = size / 1.48
    stretch = aspect
    wear = clampf(weather + rng.randf_range(-0.096,0.107),0.015,1.0)
    salt = rng.randf()
    tone = shade
    bevel = rng.randf_range(0.008,0.019) * (0.81 + 0.55*wear)
    # The four inequalities on each side are not reciprocal. Leaving
    # their offsets independent displaces the point away from the centre.
    limit = rng.randf_range(1.48,1.75) + 0.17*polarity
    for i in 4:
        # Tiny crystals use the same compact shape law in the fragment
        # shader. No extra per-bud tables or image fetches are needed.
        var plus := Vector4(.118,-.093,.079,-.061)[i]*(2.*salt-1.) if small else rng.randf_range(-.123,.118)
        var minus := Vector4(-.083,.114,-.106,.037)[i]*(3.*tone-2.) if small else rng.randf_range(-.105,.115)
        positive[i] = lerpf(1.86,2.77,polarity)+plus
        negative[i] = lerpf(1.71,1.018,polarity)+minus
        crystal.cut(FACE[i], positive[i])
        crystal.cut(-FACE[i], negative[i])
    if not small:
        for n in PAIR:
            crystal.cut(n,limit)
            crystal.cut(-n,limit)
    original = crystal.faces.size()
    if not small and rng.randf()<0.45+0.69*wear:
        var eye := frame.transposed()*EYE
        var apex := AXIS if eye.dot(AXIS)>-0.1 else -AXIS
        var direction := eye.rotated(AXIS,rng.randf_range(-1.75,1.75))
        cut = _cleave(direction + apex*rng.randf_range(0.16,1.52),
                       rng.randf_range(0.053,0.244)*(0.49+wear))
        if rng.randf()<wear*0.91:
            second = _cleave(eye.rotated(AXIS,rng.randf_range(-1.38,1.38))-apex*0.55,
                              rng.randf_range(0.049,0.225))
    intact=crystal.faces.size()

# Successive losses use the same two planes and do not advance the
# growth stream. Barely bruise a corner, chip it, then break the crown.
# Leave a bridge of material around load-bearing twin contacts.
func damage(integ: int, strength: float) -> void:
    if integ>=88 or strength<=0.: return
    var side := -1. if salt<.5 else 1.
    var normal := Vector3((salt-.5)*.81,1.,.22+.37*tone)
    var cleat := Vector3(-side*.91,.15+.47*salt,.63)
    var depth := .083 if integ>=70 else .334 if integ>=50 else .762
    var n := deform(frame.transposed()*normal).normalized()
    var m := deform(frame.transposed()*cleat).normalized()
    var d := crystal.support(n)*(1.-depth*strength)
    var h := crystal.support(m)*(1.-.73*depth*strength)
    for p in joints:
        d=maxf(d,n.dot(p)+.059)
        h=maxf(h,m.dot(p)+.048)
    fracture=Vector4(n.x,n.y,n.z,d)
    flake=Vector4(m.x,m.y,m.z,h)
    crystal.cut(n,d)
    crystal.cut(m,h)
    wear=minf(1.,wear+depth*strength*.39)

func _cleave(direction: Vector3, depth: float) -> Vector4:
    var n := direction.normalized()
    var d := maxf(0.57,crystal.support(n)-depth)
    crystal.cut(n,d)
    return Vector4(n.x,n.y,n.z,d)

func deform(p: Vector3) -> Vector3:
    return p + AXIS*((stretch-1.0)*p.dot(AXIS))

func inverse(p: Vector3) -> Vector3:
    return p + AXIS*((1.0/stretch-1.0)*p.dot(AXIS))

func world(p: Vector3) -> Vector3:
    return center + frame*deform(p)*scale

func local(p: Vector3) -> Vector3:
    return inverse(frame.transposed()*(p-center))/scale

func support(d: Vector3) -> float:
    return crystal.support(deform(frame.transposed()*d))*scale

func reach(d: Vector3) -> float:
    return crystal.reach(inverse(frame.transposed()*d))*scale

func gap(p: Vector3) -> float:
    var q := local(p)
    var distance := -INF
    for plane in crystal.planes:
        distance=maxf(distance,plane.distance_to(q))
    return distance*scale*minf(1.,stretch)

# A convex ray interval in the neighbouring crystal's lattice.
func occludes(p: Vector3,sight: Vector3) -> bool:
    var r := 1.8*maxf(1.,stretch)*scale
    var d := center-p
    if d.dot(sight)<-r or d.cross(sight).length_squared()>r*r: return false
    var start := local(p)
    var direction := inverse(frame.transposed()*sight)/scale
    var lo := .002
    var hi := INF
    for plane in crystal.planes:
        var slope := plane.normal.dot(direction)
        var gap := -plane.distance_to(start)
        if slope>.00001: hi=minf(hi,gap/slope)
        elif slope<-.00001: lo=maxf(lo,gap/slope)
        elif gap<0.: return false
        if lo>hi: return false
    return true

func pin(direction := EYE) -> Array:
    var axis := inverse(frame.transposed()*direction)
    var hit := axis*crystal.reach(axis)
    var best := -INF
    var normal := direction
    for plane in crystal.planes:
        var dist := plane.distance_to(hit)
        if dist>best:
            best=dist
            normal=(frame*inverse(plane.normal)).normalized()
    return [world(hit),normal]

func _push(batch: Batch, point: Vector3, n: Vector3, paint: Color, uv: Vector2, edge: float) -> void:
    batch.local_vertex(point,frame*n,paint,uv)
    batch.film.push_back(Vector2(edge,tone))

func emit(batch: Batch, index: int, small := false) -> void:
    batch.origin = center
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.height = stretch
    batch.scale = scale
    var uv := Vector2(index,salt)
    var blends := {}
    # Clip polygons share the same endpoints. Accumulate their face normals
    # once, then interpolate only over the thin roll at each physical edge.
    if not small:
        for i in crystal.faces.size():
            var n := inverse(crystal.planes[i].normal).normalized()
            for a in crystal.faces[i]:
                var key := Vector3i((a*32768.0).round())
                blends[key] = blends.get(key,Vector3.ZERO) + n
    for i in crystal.faces.size():
        var poly := crystal.faces[i]
        if poly.size()<3: continue
        var n := inverse(crystal.planes[i].normal).normalized()
        var mid := deform(Poly.mean(poly))
        var kind := 0.0 if i<6 else 0.27 if i<14 else 0.53
        if i>=original: kind=1.0 if i>=intact else .85
        var color := Color(rng.randf(),wear,kind,1.0)
        var rim := Color(color.r,wear,kind,0.0)
        # Store a single rolled corner per vertex. A per-edge inset makes
        # two different points on the same spoke, which can crack on zoom.
        var verts := PackedVector3Array()
        var depth := PackedFloat32Array()
        var ring := PackedVector3Array()
        var margin := PackedFloat32Array()
        for v in poly: verts.append(deform(v))
        for j in poly.size():
            var a := verts[j]
            var b := verts[j-1]
            depth.append((b-a).cross(mid-a).length()/maxf(a.distance_to(b),0.00001))
        if not small:
            for j in poly.size():
                var width := .5*(depth[j]+depth[(j+1)%poly.size()])
                var inset := clampf(bevel/maxf(width,.001),.012,.43)
                ring.append(verts[j].lerp(mid,inset))
                margin.append(width*inset)
        # Clipping walks every face outwards. Reverse every edge together
        # for Godot's clockwise fronts, including the very short cuts.
        for j in poly.size():
            var a := verts[j]
            var b := verts[j-1]
            if small:
                _push(batch,a,n,color,uv,habit)
                _push(batch,b,n,color,uv,habit)
                _push(batch,mid,n,color,uv,habit)
                continue
            var aa := ring[j]
            var bb := ring[j-1]
            var na: Vector3 = blends[Vector3i((poly[j]*32768.0).round())]
            var nb: Vector3 = blends[Vector3i((poly[j-1]*32768.0).round())]
            na=n.lerp(na.normalized(),0.87).normalized()
            nb=n.lerp(nb.normalized(),0.87).normalized()
            _push(batch,a,na,rim,uv,0.0)
            _push(batch,b,nb,rim,uv,0.0)
            _push(batch,bb,n,color,uv,margin[j-1])
            _push(batch,a,na,rim,uv,0.0)
            _push(batch,bb,n,color,uv,margin[j-1])
            _push(batch,aa,n,color,uv,margin[j])
            _push(batch,mid,n,color,uv,depth[j])
            _push(batch,aa,n,color,uv,margin[j])
            _push(batch,bb,n,color,uv,margin[j-1])
