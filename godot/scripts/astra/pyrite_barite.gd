## An opaque, powder-blue fan of tabular barite. The base is a point on
## the actual upper surface. Never use a decorative plane over the metal.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Bed := preload("res://scripts/astra/pyrite_bed.gd")

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var home: Vector3
var axis: Vector3
var span: float
var width: Vector3
var bearing: Vector3
var shade: float
var hue: float
var ice: float
var pin := []
var best_pin := -INF
var eye := Vector3(0,0.19,1).normalized()

func _init(seed_v: int, bed: Bed, gems: Array) -> void:
    rng.seed = seed_v ^ 0x7ad281f
    hue = rng.randf()
    ice = rng.randf()
    _find(bed,gems)
    _fan()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _find(bed: Bed, gems: Array) -> void:
    var best := -INF
    var candidates := bed.rock.positions
    var hand := -1.0 if rng.randf()<0.5 else 1.0
    var side := Vector3.RIGHT*hand
    var max_span := _f(0.34,0.478)
    for i in 235:
        var k := 3*rng.randi_range(0,floori(bed.top_count/3.0)-1)
        var p := (candidates[k]+candidates[k+1]+candidates[k+2])/3.0
        var n := bed.rock.normals[k]
        if n.dot(bed.frame.y)<0.48:
            continue
        var facing := (bed.frame.y*0.52+n*0.26+eye*0.42).normalized()
        var gap := INF
        var height := INF
        var sight := INF
        for gem: Crystal in gems:
            gap = minf(gap,gem.distance_to(p))
            height = minf(height,gem.distance_to(p+0.23*facing))
            sight = minf(sight,gem.distance_to(p+0.26*eye))
        var local := bed.frame.transposed()*p
        var radial := Vector2(local.x/bed.width,local.z/bed.depth).length()
        var score := p.dot(eye)*0.46+0.29*p.dot(side)+0.23*n.dot(eye)
        score -= 2.61*absf(0.16-gap)+1.62*maxf(0.0,radial-0.8)
        score -= 3.2*maxf(0.0,0.154-height)+2.5*maxf(0.0,0.13-sight)
        if score>best:
            home = p
            axis = facing
            best = score
            span = max_span*clampf(0.71+minf(height,gap)*1.69,0.71,1.08)
    width = eye.cross(axis).normalized()
    if width.length_squared()<0.5:
        width = Vector3.RIGHT.slide(axis).normalized()
    bearing = width.cross(axis).normalized()
    if bearing.dot(eye)<0.0:
        bearing *= -1.0

func _vertex(p: Vector3, n: Vector3, uv: Vector2, edge: float) -> void:
    mesh.vertex(p,n,Color(shade,clampf(uv.y,0.0,1.0),edge,hue),uv)

func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, edge: float,
        origin: Vector3, u: Vector3, v: Vector3) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-14:
        return
    n = n.normalized()
    var flip := n.dot(out)<0.0
    if flip: n = -n
    for p: Vector3 in ([a,b,c] if flip else [a,c,b]):
        var uv := Vector2((p-origin).dot(u),(p-origin).dot(v))
        _vertex(p,n,uv,edge)
    var center := (a+b+c)/3.0
    var score := (center-home).dot(eye)+0.42*(center-home).dot(axis)+0.074*n.dot(eye)
    if score>best_pin and n.dot(eye)>0.25:
        best_pin = score
        pin = [center,n]

# Eight-sided table with a displaced chisel termination, two bevels and
# a very slightly raised centre. Shorter tables can share a longer stem.
func _tablet(origin: Vector3, dir: Vector3, face: Vector3, height: float, half: float) -> void:
    var x := dir.cross(face).normalized()
    var z := x.cross(dir).normalized()
    var depth := half*_f(0.16,0.34)
    var cap := _f(0.67,0.89)
    var notch := _f(-0.15,0.14)
    var outline := PackedVector2Array([Vector2(-0.36,-0.17),Vector2(0.34,-0.17),
        Vector2(0.74,0.14),Vector2(1.0,cap),Vector2(0.46+notch,1.0),
        Vector2(-0.57+notch,_f(0.94,1.03)),Vector2(-1.0,cap+notch*0.56),Vector2(-0.83,0.13)])
    shade = rng.randf()
    var u := x/half
    var v := dir/height
    var mid := origin+dir*height*0.53
    var rim := PackedVector3Array()
    for q in outline:
        rim.append(origin+x*q.x*half+dir*q.y*height)
    for s: float in [-1.0,1.0]:
        var normal := z*s
        var top := mid+normal*(depth*1.14)
        var inner := PackedVector3Array()
        for p in rim:
            inner.append(mid.lerp(p,0.919)+normal*depth)
        for i in rim.size():
            _tri(top,inner[i-1],inner[i],normal,0.0,origin,u,v)
            _tri(rim[i-1],inner[i-1],inner[i],normal,1.0,origin,u,v)
            _tri(rim[i-1],inner[i],rim[i],normal,1.0,origin,u,v)

func _fan() -> void:
    var lean := _f(-0.39,0.36)
    var spread := _f(0.82,1.22)
    var count := rng.randi_range(7,11)
    for i in count:
        var t := 2.0*i/float(count-1)-1.0
        var angle := spread*t+lean+_f(-0.14,0.14)
        var dir := (axis*cos(angle)+width*sin(angle)+bearing*_f(-0.47,0.36)).normalized()
        var face := bearing.rotated(dir,_f(-1.01,0.91))
        var length := span*(1.0-0.41*absf(t))*_f(0.77,1.12)
        var half := length*_f(0.141,0.26)
        var origin := home+width*t*span*0.094-axis*0.014
        _tablet(origin,dir,face,length,half)
        if rng.randf()<0.54:
            _tablet(origin+face*half*0.24,dir.rotated(face,0.13),face,length*0.78,half*0.77)
    for i in rng.randi_range(6,11):
        var a := _f(-1.11,1.11)
        var dir := (axis*cos(a)+width*sin(a)+bearing*_f(0.52,1.04)).normalized()
        _tablet(home,dir,bearing.rotated(dir,_f(-1.21,1.21)),span*_f(0.27,0.60),span*_f(0.058,0.121))

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/pyrite_barite.gdshader")
    mat.set_shader_parameter("etch",load("res://assets/astra/pyrite_etch.png"))
    mat.set_shader_parameter("ice",ice)
    mesh.finish(parent,"Barite",mat,"barite")
