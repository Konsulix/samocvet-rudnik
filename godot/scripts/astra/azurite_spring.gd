## A fissure carries light uphill. R is the local cross-section, G is
## distance weighted by R for filtering at the banks. No UV animation
## of the rock itself. The vein follows the same steps on every turn.
extends RefCounted

const Sites := preload("res://scripts/astra/azurite_sites.gd")
const SIDE := 320
var rng := RandomNumberGenerator.new()
var chart := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RG8)
var span: float
var pin := []

func _init(sd: int, sites: Sites) -> void:
    rng.seed=sd ^ 0x4709c56
    var bed := sites.bed
    span=bed.span
    var target := Vector2(_f(-0.49,0.49)*bed.width,bed.depth*0.68)
    var center := Vector2.ZERO
    var score := -INF
    # Keep one known bend in the light on a visible upward face.
    for i in range(0,bed.top_count,3):
        var n := bed.mesh.normals[i]
        if n.dot(Sites.VIEW)<0.14: continue
        var p := (bed.mesh.positions[i]+bed.mesh.positions[i+1]+bed.mesh.positions[i+2])/3.0
        var q := bed.frame.transposed()*p
        var u := Vector2(q.x,q.z)+Vector2(0.23,-0.41)*q.y
        var merit := 0.22*n.dot(Sites.VIEW)-u.distance_to(target)
        if merit>score and sites.visible(p+n*0.00055):
            center=u
            score=merit
            pin=[p,n]
    if pin.is_empty(): return
    var along := center.normalized()
    var side := along.orthogonal()
    # Keep a pool at the exposed bend, even on a wide shelf. The deep
    # branches follow the same fractures, with hairlines at their tips.
    var river := span*_f(0.030,0.039)
    var start := along*_f(-0.24,0.04)+side*_f(-0.24,0.22)
    var travel := _grow(start,center,river,0.0,2)
    _print(center-side*river*0.33,center+side*river*0.48,river*1.17,travel,river*0.81)
    _grow(center,center+(along+side*_f(-0.65,0.64))*span*0.31,river*0.78,travel,1)
    for sign_v: float in [-1,1]:
        var v := side*sign_v*_f(0.24,0.36)-along*_f(0.03,0.22)
        _grow(center,center+v*span,river*_f(0.73,1.08),travel,2)
        _grow(center,center+(v*0.87+along*0.04)*span,river*0.27,travel,1)
    chart.generate_mipmaps()

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _split(path: PackedVector2Array, a: Vector2, b: Vector2, depth: int) -> void:
    if depth<=0:
        path.append(b)
        return
    var m := a.lerp(b,_f(0.39,0.61))+(b-a).orthogonal()*_f(-0.23,0.23)
    _split(path,a,m,depth-1)
    _split(path,m,b,depth-1)

func _grow(a: Vector2, b: Vector2, width: float, start: float, order: int) -> float:
    var path := PackedVector2Array([a])
    _split(path,a,b,3+order)
    var distance := start
    var twig := rng.randi_range(path.size()/4,int(path.size()*0.76))
    for j in range(1,path.size()):
        var t := float(j)/path.size()
        var thick := width*(1.0-(0.55 if order==2 else 0.79)*t)*_f(0.68,1.28)
        var size := path[j-1].distance_to(path[j])
        _print(path[j-1],path[j],thick,distance,size)
        distance+=size
        if order>0 and (j==twig or (order==2 and j==twig/2)):
            var delta := (b-a).rotated(_f(0.59,1.24)*(-1 if rng.randf()<0.5 else 1))
            _grow(path[j],path[j]+delta*_f(0.27,0.61),thick*_f(0.33,0.64),distance,order-1)
    return distance

func _print(a: Vector2, b: Vector2, radius: float, distance: float, size: float) -> void:
    var scale_v := SIDE/span
    a=a*scale_v+Vector2.ONE*SIDE*0.5
    b=b*scale_v+Vector2.ONE*SIDE*0.5
    var v := b-a
    var steps := maxf(v.length_squared(),0.00001)
    var r := maxf(1.13,radius*scale_v)
    var lo := (a.min(b)-Vector2.ONE*r).floor().max(Vector2.ZERO)
    var hi := (a.max(b)+Vector2.ONE*r).ceil().min(Vector2.ONE*SIDE)
    for y in range(int(lo.y),int(hi.y)):
        for x in range(int(lo.x),int(hi.x)):
            var q := Vector2(x+0.5,y+0.5)-a
            var t := clampf(q.dot(v)/steps,0.0,1.0)
            var k := 1.0-(q-t*v).length()/r
            if k>chart.get_pixel(x,y).r:
                chart.set_pixel(x,y,Color(k,k*(distance+t*size)/4.0,0))
