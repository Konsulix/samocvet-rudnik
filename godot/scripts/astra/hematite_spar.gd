## Iron carbonate at the edge of the ore pocket. Choose the exposed
## shoulder before growing the honey-coloured rhombohedra.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")

var cut: Cut
var bed: Host
var rng := RandomNumberGenerator.new()
var centre := Vector3.ZERO
var normal := Vector3.ZERO

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func _init(sd: int, shape: Cut, block: Host) -> void:
    rng.seed = sd ^ 0x7d34407
    cut = shape
    bed = block

func _ledge() -> Array:
    var projections := PackedFloat32Array()
    projections.resize(80*80)
    projections.fill(-2.0)
    for p in cut.body.positions:
        var x := clampi(roundi(40.0+34*p.x),0,79)
        var y := clampi(roundi(40.0+34*(p.y-0.27*p.z)),0,79)
        projections[x+80*y] = maxf(projections[x+80*y],p.z)
    var best := INF
    var found := []
    for i in 11:
        var x := (i/10.0-0.5)*bed.width*1.55
        var hint := Vector3(x,bed.level-0.067,bed.depth*1.29)
        var place := bed.seat(hint)
        var n: Vector3 = place[1]
        var p: Vector3 = place[0]
        var ex := clampi(roundi(40.0+34*p.x),6,73)
        var ey := clampi(roundi(40.0+34*(p.y-0.27*p.z)),6,73)
        var covered := 0.0
        for u in range(ex-5,ex+6):
            for v in range(ey-2,ey+6):
                if projections[u+80*v]>p.z-0.04: covered += 0.027
        var score := covered+absf(absf(p.x)-0.427)-p.z*0.18-0.12*n.y-0.113*n.z+f(-0.15,0.15)
        if score < best:
            best = score
            found = place
    return found

func grow() -> void:
    var place := _ledge()
    var p: Vector3 = place[0]
    var n: Vector3 = place[1]
    normal = n
    var axis := n.lerp(Vector3(0,0.33,1.0).normalized(),0.53).normalized()
    var x := axis.cross(bed.axes.y).normalized()
    if x.length_squared() < 0.5: x = Vector3.RIGHT
    var y := x.cross(axis).normalized()
    var radius := f(0.115,0.171)
    centre = p+n*radius*f(0.14,0.33)
    var direction := x.rotated(axis,f(-0.91,0.73))
    _rhomb(centre,axis.rotated(x,f(0.07,0.56)),direction,radius)
    var count := rng.randi_range(4,7)
    for i in count:
        var a := TAU*(i+f(-0.22,0.22))/count
        var drift := (cos(a)*x+sin(a)*y)
        var r := radius*f(0.32,0.78)
        var q := centre+drift*radius*f(0.72,1.09)+axis*radius*f(-0.22,0.19)
        _rhomb(q,(axis+drift*f(0.1,0.83)).normalized(),direction,r)
        if i%2==0:
            for j in rng.randi_range(1,3):
                var outward := (drift+axis*f(-0.9,0.94)+x*f(-0.21,0.49)).normalized()
                _rhomb(q+r*outward*0.73,axis,direction,r*f(0.33,0.57))

func _rhomb(p: Vector3, n: Vector3, direction: Vector3, r: float) -> void:
    var x := (direction-n*direction.dot(n)).normalized().rotated(n,f(-0.38,0.27))
    var v := PackedVector3Array()
    var lift := f(0.38,0.59)
    for i in 3:
        var a := x.rotated(n,TAU*i/3.0)
        v.append((a+n*lift)*r*f(0.48,0.65))
    cut.centre = p
    cut.mica = 0.0
    cut.iris = 0.0
    cut.oxide = 0.0
    cut.finish = Color(f(0.08,0.95),f(0.26,0.91),rng.randf(),f(0.72,0.97))
    var saddle := f(0.046,0.146)*r
    for i in 3:
        for side in [-1.0,1.0]:
            var a: Vector3 = p+v[i]*side
            var b := v[(i+1)%3]
            var c := v[(i+2)%3]
            var out := b.cross(c).normalized()
            if out.dot(a-p)<0.0: out = -out
            var corners := PackedVector3Array([a-b-c,a+b-c,a+b+c,a-b+c])
            var frame_x := b.normalized()
            cut.frame = Basis(frame_x,out.cross(frame_x),out)
            var heights := PackedFloat32Array([saddle,-saddle,saddle,-saddle])
            var ring := corners
            var last := 1.0
            var tip := a+out*r*0.066
            for scale: float in [0.915,0.76,0.73]:
                var next := PackedVector3Array()
                for j in 4:
                    var q := a.lerp(corners[j],scale)
                    var rise := r*(0.092 if scale<0.745 else 0.056)
                    next.append(q+out*(rise+heights[j]*scale*0.37))
                for j in 4:
                    var k := (j+1)%4
                    cut.tri(ring[j],next[j],ring[k],out,Cut.Face.SPAR,last,scale,last)
                    cut.tri(ring[k],next[j],next[k],out,Cut.Face.SPAR,last,scale,scale)
                ring = next
                last = scale
            for j in 4:
                cut.tri(ring[j],ring[(j+1)%4],tip,out,Cut.Face.SPAR,last,last,0.0)
