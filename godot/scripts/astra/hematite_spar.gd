## Iron carbonate at the edge of the ore pocket. Choose the exposed
## shoulder before growing the honey-coloured rhombohedra.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")

var cut: Cut
var bed: Host
var rng := RandomNumberGenerator.new()
var centre := Vector3.ZERO

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func _init(sd: int, shape: Cut, block: Host) -> void:
    rng.seed = sd ^ 0x7d34407
    cut = shape
    bed = block

const COLUMNS := 96
const ROWS := 56
const EYE := Vector3(0,0.216,0.976)
const VERTICAL := Vector3(0,0.976,-0.216)

func _project(p: Vector3) -> Vector3:
    var depth := p.dot(EYE)
    var scale := 34.0/(1.0-depth*0.15)
    return Vector3(48.0+p.x*scale,40.0+p.dot(VERTICAL)*scale,depth)

# Rasterise just the lower half of the find. Even a polished plate
# without any vertices over a candidate site can hide it completely.
func _cover(depth: PackedFloat32Array, vertices: PackedVector3Array) -> void:
    for i in range(0,vertices.size(),3):
        var a := _project(vertices[i])
        var b := _project(vertices[i+1])
        var c := _project(vertices[i+2])
        var ab := b-a
        var ac := c-a
        var area := ab.x*ac.y-ab.y*ac.x
        if area>=-0.00001: continue
        var y0 := maxi(ceili(minf(a.y,minf(b.y,c.y))),0)
        var y1 := mini(floori(maxf(a.y,maxf(b.y,c.y))),ROWS-1)
        if y1<y0: continue
        var x0 := maxi(ceili(minf(a.x,minf(b.x,c.x))),0)
        var x1 := mini(floori(maxf(a.x,maxf(b.x,c.x))),COLUMNS-1)
        if x1<x0: continue
        var du := ac.y/area
        var dv := -ab.y/area
        for y in range(y0,y1+1):
            var u := du*(x0-a.x)-ac.x*(y-a.y)/area
            var v := dv*(x0-a.x)+ab.x*(y-a.y)/area
            var row := COLUMNS*y
            for x in range(x0,x1+1):
                if u>=0.0 and v>=0.0 and u+v<=1.0:
                    depth[row+x] = maxf(depth[row+x],a.z+ab.z*u+ac.z*v)
                u += du
                v += dv

func _ledge() -> Array:
    var depth := PackedFloat32Array()
    depth.resize(COLUMNS*ROWS)
    depth.fill(-2.0)
    _cover(depth,cut.body.positions)
    _cover(depth,bed.rock.positions)
    var best := INF
    var found := []
    for i in 17:
        var x := (i/16.0-0.5)*bed.width*1.77
        var hint := Vector3(x,bed.level+0.048,bed.depth*1.1)
        var place := bed.seat(hint)
        var n: Vector3 = place[1]
        var p: Vector3 = place[0]
        var view := _project(p+n*0.045)
        var ex := clampi(roundi(view.x),5,COLUMNS-6)
        var ey := clampi(roundi(view.y),4,ROWS-6)
        var covered := 0.0
        for u in range(-4,5):
            for v in range(-3,6):
                if depth[ex+u+COLUMNS*(ey+v)]>view.z+0.024:
                    covered += 0.19 if u*u+v*v<=4 else 0.027
        var score := covered+absf(absf(p.x)-0.38)-p.z*0.29-0.37*n.y-0.07*n.z+f(-0.15,0.15)
        if score < best:
            best = score
            found = place
    return found

func grow(seat_twins := false) -> void:
    var place := _ledge()
    var p: Vector3 = place[0]
    var n: Vector3 = place[1]
    var axis := n.lerp(Vector3(0,0.33,1.0).normalized(),0.53).normalized()
    var x := axis.cross(bed.axes.y).normalized()
    if x.length_squared() < 0.5: x = Vector3.RIGHT
    var radius := f(0.089,0.127)
    centre = p+n*radius*f(0.04,0.21)
    var direction := x.rotated(axis,f(-0.91,0.73))
    _rhomb(centre,axis.rotated(x,f(0.07,0.56)),direction,radius)
    var count := rng.randi_range(6,11)
    var line := bed.axes.x.rotated(bed.axes.y,f(-0.41,0.39))
    var tip := 1.0 if p.x<0.0 else -1.0
    var end := 1.0
    for i in count:
        var k := i/float(count)
        var reach := (k-0.27)*3.94+f(-0.24,0.24)
        var aim := p+line*tip*radius*reach+bed.axes.z*radius*f(-0.68,0.73)
        var site := bed.seat(aim)
        var drift: Vector3 = site[1]
        var r := radius*f(0.36,0.88)*(1.0-0.49*k)
        var q: Vector3 = site[0]+drift*r*f(-0.13,0.43)
        end = -end
        var first := cut.body.positions.size()
        _rhomb(q,(axis+drift*f(0.14,0.88)+x*end*f(0.06,0.62)).normalized(),direction,r)
        var last := cut.body.positions.size()
        if i%2==0:
            for j in rng.randi_range(2,4):
                var outward := (drift+axis*f(-0.9,0.94)+x*f(-1.5,1.43)).normalized()
                var at := cut.surface_point(first,last,q,outward) if seat_twins else q+r*outward*0.79
                _rhomb(at,axis,direction,r*f(0.29,0.53))

func _rhomb(p: Vector3, n: Vector3, direction: Vector3, r: float) -> void:
    var x := (direction-n*direction.dot(n)).normalized().rotated(n,f(-0.38,0.27))
    var v := PackedVector3Array()
    var lift := f(0.33,0.52)
    for i in 3:
        var a := x.rotated(n,TAU*i/3.0)
        v.append((a+n*lift)*r*f(0.41,0.69))
    cut.centre = p
    cut.mica = 0.0
    cut.iris = 0.0
    cut.oxide = 0.0
    cut.finish = Color(f(0.08,0.95),f(0.26,0.91),rng.randf(),f(0.64,0.95))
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
            var tip := a+out*r*0.061
            for scale: float in [0.942,0.785,0.763]:
                var next := PackedVector3Array()
                for j in 4:
                    var q := a.lerp(corners[j],scale)
                    var rise := r*(0.067 if scale<0.77 else 0.038)
                    next.append(q+out*(rise+heights[j]*scale*0.37))
                for j in 4:
                    var k := (j+1)%4
                    cut.tri(ring[j],next[j],ring[k],out,Cut.Face.SPAR,last,scale,last)
                    cut.tri(ring[k],next[j],next[k],out,Cut.Face.SPAR,last,scale,scale)
                ring = next
                last = scale
            for j in 4:
                cut.tri(ring[j],ring[(j+1)%4],tip,out,Cut.Face.SPAR,last,last,0.0)
