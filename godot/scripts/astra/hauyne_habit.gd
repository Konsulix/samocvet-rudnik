## A {110} growth form, modified by {100}, {111} and a late, oblique break.
## The visible shell is the parallel body at distance 'wear' from the hull.
## The same shifted planes travel to the shader for refraction.
extends RefCounted

const Hull := preload("res://scripts/astra/alex_poly.gd")
const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const DIAG := [Vector3(1,1,0),Vector3(0,1,1),Vector3(1,0,1)]
const OTHER := [Vector3(1,-1,0),Vector3(0,1,-1),Vector3(-1,0,1)]
const CORNERS := [Vector3(1,1,1),Vector3(-1,1,1),Vector3(1,-1,1),Vector3(1,1,-1)]
const SQRT2 := 1.41421356
const SQRT3 := 1.7320508

var center: Vector3
var frame: Basis
var size: float
var aspect: Vector3
var wear: float
var plus: Vector3
var minus: Vector3
var oct: float
var cleavage: Vector4
var growth := Hull.new()
var original: int
var breaks: Array[Vector4] = []
var attachment: Vector3
var quality: float
var key: float
var strength: float
var index: int
var high: bool

func _init(id: int, rng: RandomNumberGenerator, location: Vector3, axes: Basis,
        radius: float, stretch: Vector3, polish: float, washed: float, habit: float) -> void:
    index = id
    high = radius>0.25
    center = location
    attachment = location
    frame = axes
    size = radius
    aspect = stretch
    wear = washed
    key = rng.randf_range(0.0,12.0)
    quality = polish
    strength = rng.randf_range(0.83,1.15)
    var scatter := 0.045 + 0.079*(1.0-quality)
    for k in 3:
        plus[k] = habit + rng.randf_range(-scatter,scatter)
        minus[k] = habit + rng.randf_range(-scatter,scatter)
        for side: float in [-1.0,1.0]:
            growth.cut(DIAG[k]*side,plus[k])
            growth.cut(OTHER[k]*side,minus[k])
    oct = habit*rng.randf_range(1.34,1.65)
    for corner: Vector3 in CORNERS:
        growth.cut(corner,oct)
        growth.cut(-corner,oct)
    var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
    var plane := growth.support(n)-rng.randf_range(0.04,0.25)*(1.12-quality)
    growth.cut(n,plane)
    cleavage = Vector4(n.x,n.y,n.z,plane*(1.0-wear)+wear)
    plus = plus*(1.0-wear)+Vector3.ONE*SQRT2*wear
    minus = minus*(1.0-wear)+Vector3.ONE*SQRT2*wear
    oct = oct*(1.0-wear)+SQRT3*wear
    original = growth.planes.size()

## Three adjacent cleavage planes bite progressively into one shoulder.
## Always leave the original attachment inside the inner hull. Changes in
## condition consume none of the layout, growth or optical random streams.
func damage(sd: int, level: int, severity: float) -> void:
    if level==0: return
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ (0x4e12a6+index*7159)
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var horizontal := rng.randf_range(0.39,1.18)*side
    var slope := Vector3(horizontal,rng.randf_range(0.66,1.32),rng.randf_range(0.47,1.12))
    var pivot := ((attachment-center)*frame)/(aspect*size)
    var depth := [0.0,0.115,0.336,0.707][level] as float
    for j in 3:
        var axis := slope
        if j==1: axis += Vector3(-side*0.68,0.41,-0.27)
        if j==2: axis += Vector3(side*0.48,-0.84,0.39)
        var n := ((axis*frame)*aspect).normalized()
        var reach := growth.support(n)
        var distance := reach*(1.0-depth*severity*(1.0 if j==0 else rng.randf_range(0.18,0.40)))
        distance = maxf(distance,pivot.dot(n)+0.014)
        growth.cut(n,distance)
        var plane := Vector4(n.x,n.y,n.z,distance*(1.0-wear)+wear)
        breaks.append(plane)

func world(p: Vector3) -> Vector3:
    return center + frame*(aspect*p)*size

func normal(n: Vector3) -> Vector3:
    return frame*(n/aspect).normalized()

func shoulder(direction: Vector3) -> Vector3:
    # The parallel body contains a ball of radius wear around every point
    # of the old hull, even on a heavily resorbed edge.
    var axis := (direction*frame)/aspect
    var distance := growth.reach(axis)*(1.0-wear)+wear/axis.length()
    return center+direction*(distance*size)

func support(n: Vector3) -> float:
    var axis := (n*frame)*aspect
    return size*(growth.support(axis)*(1.0-wear)+wear*axis.length())

## Conservative plane clearance for siting younger growths near the shell.
func clearance(at: Vector3) -> float:
    var p := ((at-center)*frame)/(size*aspect)
    var a := p.abs()
    var side := Vector3(p.y,p.z,p.x)
    var u := (p+side).abs()-plus
    var v := (p-side).abs()-minus
    var h := maxf(a[a.max_axis_index()]-1.0,(a.x+a.y+a.z-oct)/SQRT3)
    h = maxf(h,maxf(u[u.max_axis_index()],v[v.max_axis_index()])/SQRT2)
    for plane in breaks:
        h = maxf(h,Vector3(plane.x,plane.y,plane.z).dot(p)-plane.w)
    return maxf(h,Vector3(cleavage.x,cleavage.y,cleavage.z).dot(p)-cleavage.w)*size

func pin(towards: Vector3) -> Array:
    var axis := towards.normalized()
    var score := -INF
    var point := center
    var outward := axis
    for i in growth.faces.size():
        var poly := growth.faces[i]
        if poly.is_empty(): continue
        var n := growth.planes[i].normal
        var mid := world(Hull.mean(poly)*(1.0-wear)+n*wear)
        var weight := normal(n).dot(axis)+(mid-center).dot(axis)/size
        if weight>score:
            score = weight
            point = mid
            outward = normal(n)
    return [point,outward]

func _vertex(batch: Batch, p: Vector3, n: Vector3, u: Vector3, v: Vector3,
        face: float, distance: float, rim: float) -> int:
    var st := Vector2(u.dot(p),v.dot(p)) + Vector2(face,key)
    var data := Vector2(index,distance)
    return batch.point(world(p+n*wear),normal(n),st,data,Color(face,rim,quality,key/12.0))

func emit(batch: Batch) -> void:
    # Each edge is traversed twice, so the second visit can join the two
    # translated faces with a curved strip and close both spherical corners.
    var sums := {}
    var edges := {}
    for j in growth.faces.size():
        var poly := growth.faces[j]
        if poly.is_empty():
            continue
        var n := growth.planes[j].normal
        for p in poly:
            sums[p] = sums.get(p,Vector3.ZERO)+n
    var steps := (5 if wear>0.12 else 3) if high else 2
    for j in growth.faces.size():
        var poly := growth.faces[j]
        if poly.is_empty():
            continue
        var n := growth.planes[j].normal
        var mark := 0.5 if j>=original else 0.0
        var pivot := Hull.mean(poly)*(1.0-wear)
        var face := fposmod(float(j)*0.618+key,1.0)
        var u := (poly[1]-poly[0]).normalized()
        var v := n.cross(u)
        var last := poly[-1]
        for point in poly:
            var a := last*(1.0-wear)
            var b := point*(1.0-wear)
            var span := (pivot-a).cross((b-a).normalized()).length()
            var i := _vertex(batch,pivot,n,u,v,face,span,mark)
            _vertex(batch,a,n,u,v,face,0.0,mark)
            _vertex(batch,b,n,u,v,face,0.0,mark)
            batch.tri(i,i+1,i+2)
            # A sharp grain has a shared edge already, no fillet to span.
            if wear==0.0:
                last = point
                continue
            if edges.has([point,last]):
                var other: Vector3 = edges[[point,last]]
                var cap_a: Vector3 = sums[last].normalized()
                var cap_b: Vector3 = sums[point].normalized()
                var ia := _vertex(batch,a,cap_a,u,v,face,0.0,1.0)
                var ib := _vertex(batch,b,cap_b,u,v,face,0.0,1.0)
                for k in steps+1:
                    # Preserve the exact plane normal at either end of the strip.
                    var mid := n if k==0 else (other if k==steps else n.lerp(other,float(k)/steps).normalized())
                    var step_a := _vertex(batch,a,mid,u,v,face,0.0,1.0)
                    var step_b := _vertex(batch,b,mid,u,v,face,0.0,1.0)
                    if k>0:
                        batch.quad(step_a-2,step_a,step_b,step_b-2)
                        batch.tri(ia,step_a,step_a-2)
                        batch.tri(ib,step_b-2,step_b)
            else:
                edges[[last,point]] = n
            last = point
