## Broken books of mica occur in short groups near the contacts and the
## weathered lip. Their broad surfaces follow the local strike of the bed.
extends RefCounted

const Matrix := preload("res://scripts/astra/alex_matrix.gd")
const Prism := preload("res://scripts/astra/alex_prism.gd")
const Batch := preload("res://scripts/astra/batch.gd")

var rng := RandomNumberGenerator.new()
var bed: Matrix
var gems: Array[Prism]
var chips: Batch
var copper: float
var occupied: Callable

func _init(seed_v: int, base: Matrix, crystals: Array[Prism], reserve: Callable) -> void:
    rng.seed = seed_v ^ 0x71313934
    bed = base
    gems = crystals
    chips = bed.chips
    occupied = reserve
    copper = _f(0.01,0.59) if bed.palette==0 else _f(0.25,0.83)
    var quantity := rng.randi_range(10,21)
    # Distribute local groups over real triangles. Bias some toward the
    # roots while leaving parts of the broken surface completely bare.
    for i in quantity:
        var anchor := _choose(i%3!=0)
        if anchor>=0:
            _nest(anchor)
    for i in rng.randi_range(7,16):
        var face := rng.randi_range(0,floori(bed.rock.positions.size()/3.0)-1)*3
        var n := bed.rock.normals[face]
        if absf(n.dot(bed.frame.y))<0.63:
            var p := _point(face)
            var across := n.cross(bed.frame.y).normalized()
            var r := _f(0.024,0.056)
            var flat := (bed.frame.y-bed.frame.x*0.18+0.12*n).normalized()
            var depth := flat.cross(across).normalized()
            if depth.dot(n)<0.0:
                depth = -depth
            _plate(p-depth*r*0.194,across,flat,r,_f(0.31,0.61),_f(0.083,0.166),copper)

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _point(i: int) -> Vector3:
    var v := bed.rock.positions
    return (v[i]+v[i+1]+v[i+2])/3.0

func _buried(p: Vector3) -> bool:
    for gem in gems:
        if gem.contains(p,-0.009):
            return true
    return false

func _choose(root: bool) -> int:
    if bed.high_faces.is_empty():
        return -1
    var best := INF
    var index := -1
    for attempt in 14:
        var i := bed.high_faces[rng.randi_range(0,bed.high_faces.size()-1)]
        var p := _point(i)
        if _buried(p):
            continue
        if not root:
            return i
        for gem in gems:
            var d := (gem.axes.transposed()*(p-gem.centre)).abs()
            var gap := (d-0.91*gem.abc).max(Vector3.ZERO).length()+_f(0.0,0.069)
            if gap<best:
                best = gap
                index = i
    return index

func _nest(i: int) -> void:
    var anchor := _point(i)
    var local := bed.frame.transposed()*anchor
    var radius := _f(0.035,0.072)
    var length := _f(0.93,2.88)
    var direction := Vector2.from_angle(_f(-0.88,0.88))
    var tint := clampf(copper+_f(-0.27,0.27),0.02,0.97)
    var lean := _f(-0.78,0.79)
    var tilt := _f(-0.72,0.72)
    var count := rng.randi_range(4,13)
    for k in count:
        var delta := direction*_f(-length,length)+direction.orthogonal()*_f(-1.25,1.25)
        var x := local.x+delta.x*radius
        var z := local.z+delta.y*radius
        var elev := bed.elevation(x,z)
        if absf(elev-local.y)>0.073:
            continue
        var pos := bed.contact(x,z)
        if _buried(pos):
            continue
        var size := radius*_f(0.34,1.07)
        var cut := bed.frame*Basis(Vector3.BACK,lean+_f(-0.33,0.33))*Basis(Vector3.RIGHT,tilt+_f(-0.36,0.36))
        var basis := cut*Basis(Vector3.UP,direction.angle()+_f(-0.94,0.94))
        var axis := basis.x
        var normal := basis.y
        var aspect := _f(0.40,0.81)
        var thick := _f(0.069,0.16)
        var stack := rng.randi_range(1,3)
        if rng.randf()<0.27:
            thick = _f(0.29,0.52)
            stack = 1
        for sheet in stack:
            var tone := clampf(tint+_f(-0.17,0.17),0.0,1.0)
            _plate(pos,axis,normal,size,aspect,thick,tone)
            pos += normal*size*thick*1.52+axis*_f(-0.11,0.11)*size
            size *= _f(0.79,1.029)

func _plate(p: Vector3,x: Vector3,n: Vector3,r: float,aspect: float,thick: float,tint: float) -> void:
    var z := x.cross(n).normalized()
    var count := rng.randi_range(5,7)
    var top := PackedVector3Array()
    var bottom := PackedVector3Array()
    var t := _f(0,6.28)
    var upper := p+n*thick*r
    var lo := p-n*thick*r
    var shade := Color(tint,_f(0.31,0.79),_f(0.67,1.0))
    var side := Color(tint,shade.g*0.32,0.62)
    for j in count:
        var angle := t+TAU*(j+_f(-0.19,0.19))/count
        var edge := (x*cos(angle)+z*sin(angle)*aspect)*_f(0.78,1.13)*r
        top.append(upper+edge+n*r*_f(-0.026,0.026))
        bottom.append(lo+edge*_f(0.85,1.04))
    # Draw every random value even for a plate inside the reserved pocket.
    if occupied.call(p,1.34*r): return
    for j in count:
        var a := top[j-1]
        var b := top[j]
        var c := bottom[j]
        var d := bottom[j-1]
        var outward := a+b-2.0*upper
        chips.triangle(upper,a,b,n,shade)
        chips.triangle(lo,c,d,-n,side)
        chips.triangle(a,b,c,outward,side)
        chips.triangle(a,c,d,outward,side)
