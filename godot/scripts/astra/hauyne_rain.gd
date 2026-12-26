## The glass is pulled upwards. Each stem starts in the inner hull of
## a grain. A flared foot narrows into a thread, then a heavy, rounded head.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const Habit := preload("res://scripts/astra/hauyne_habit.gd")

var drops := Batch.new()
var roots := PackedVector4Array()
var bends := PackedVector4Array()
var pin := []
var rng := RandomNumberGenerator.new()
var hand: float

func _init(sd: int, group: Group) -> void:
    rng.seed = sd ^ 0x7d1fd49
    hand = group.hand
    var lead := group.stones[0]
    var sister := group.stones[1]
    var top := rng.randf_range(0.89,1.13)
    _stem(lead,Vector3(-0.15,1,-0.05),top,rng.randf_range(0.179,0.225),
        Vector4(-0.096,0.047,-0.28,-0.17))
    _stem(lead,Vector3(-1,0.53,0.21),top*rng.randf_range(0.49,0.71),0.182,
        Vector4(-0.38,0.06,-0.27,0.22))
    _stem(sister,Vector3(0.18,1,0),top*rng.randf_range(0.54,0.79),0.203,
        Vector4(0.24,-0.04,0.21,0.13))
    if rng.randf()<0.73:
        _stem(lead,Vector3(0.67,0.81,0.53),top*rng.randf_range(0.32,0.51),0.166,
            Vector4(0.27,0.13,0.18,0.16))
    if rng.randf()<0.41:
        _stem(sister,Vector3(0.82,0.52,0.19),top*rng.randf_range(0.26,0.40),0.162,
            Vector4(0.43,0.12,0.26,-0.10))

func _stem(body: Habit, anchor: Vector3, height: float, width: float, curve: Vector4) -> void:
    var j := roots.size()
    anchor.x *= hand
    var root := body.socket(anchor.normalized())
    var lean := Vector2(hand*(curve.x+rng.randf_range(-0.066,0.066)),curve.y+rng.randf_range(-0.14,0.17))
    var bend := Vector2(hand*curve.z,curve.w)*rng.randf_range(0.75,1.27)
    roots.append(Vector4(root.x,root.y,root.z,height))
    bends.append(Vector4(lean.x,lean.y,bend.x,bend.y))
    var count := 64 if j==0 else 40
    var rows := 54 if j==0 else 40
    var foot := drops.point(root,Vector3.DOWN,Vector2.ZERO,Vector2(j,width),Color.WHITE)
    var last := -1
    for ring in rows:
        var t := 0.5-0.5*cos(PI*ring/rows)
        var r2 := 12.2*pow(t,4)*(1.0-t)+0.56*pow(1.0-t,16)+0.011*(1.0-t)
        var dr2 := 12.2*pow(t,3)*(4.0-5.0*t)-8.96*pow(1.0-t,15)-0.011
        var center := lean*t + bend*(t*(1.0-t))
        var dv := lean+bend*(1.0-2.0*t)
        var row := drops.positions.size()
        for k in count:
            var a := TAU*k/count
            var spoke := Vector2(cos(a),sin(a))*width*sqrt(r2)
            var xy := center+spoke
            var p := root+height*Vector3(xy.x,t,xy.y)
            var n := Vector3(spoke.x,-spoke.dot(dv)-0.5*width*width*dr2,spoke.y).normalized()
            var st := Vector2(spoke.x+spoke.y*0.46,t)
            drops.point(p,n,st,Vector2(j,width),Color.WHITE)
            if j==0 and ring==int(0.702*rows) and k==16:
                pin = [p,n]
        for k in count:
            var nxt := (k+1)%count
            if last<0:
                drops.tri(foot,row+k,row+nxt)
            else:
                drops.quad(last+k,row+k,row+nxt,last+nxt)
        last = row
    var peak := root+Vector3(lean.x,1.0,lean.y)*height
    var tip := drops.point(peak,Vector3.UP,Vector2.UP,Vector2(j,width),Color.WHITE)
    for k in count:
        drops.tri(last+k,tip,last+(k+1)%count)

func finish(parent: Node3D, group: Group) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_rain.gdshader")
    roots.resize(5)
    bends.resize(5)
    mat.set_shader_parameter("wells",roots)
    mat.set_shader_parameter("curve",bends)
    mat.set_shader_parameter("field",load("res://assets/astra/hauyne_growth.png"))
    mat.set_shader_parameter("tone",group.plan.opacity)
    group.bed.bind(mat)
    drops.finish(parent,"Upward rain",mat)
