## The glass is pulled upwards. Each stem starts in the inner hull of
## a grain. A flared foot narrows into a thread, then a heavy, rounded head.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const Habit := preload("res://scripts/astra/hauyne_habit.gd")

var drops := Batch.new()
var roots := PackedVector4Array()
var bends := PackedVector4Array()
var profiles := PackedVector4Array()
var pin := []
var rng := RandomNumberGenerator.new()
var hand: float

func _init(sd: int, group: Group) -> void:
    rng.seed = sd ^ 0x7d1fd49
    hand = group.hand
    var lead := group.stones[0]
    var sister := group.stones[1]
    var top := rng.randf_range(0.89,1.14)
    var wind := rng.randf_range(-0.18,0.28)
    # One oblique current pulls the tips. The incipient drops lower down
    # still cling to the front of the crystal or run up a lateral facet.
    _stem(lead,Vector3(-0.31,1,0.11),top,rng.randf_range(0.142,0.197),
        Vector4(wind,0.043,-0.51,-0.17))
    _stem(lead,Vector3(-0.94,0.51,0.28),top*rng.randf_range(0.32,0.67),rng.randf_range(0.139,0.202),
        Vector4(-0.33+0.71*wind,-0.04,-0.49,0.25))
    _stem(lead,Vector3(0.48,0.82,0.49),top*rng.randf_range(0.35,0.81),rng.randf_range(0.083,0.171),
        Vector4(0.17+wind,0.16,0.47,0.12))
    if rng.randf()<0.57:
        _stem(sister,Vector3(0.29,0.85,0.24),top*rng.randf_range(0.16,0.36),0.201,
            Vector4(0.23+wind,0.06,0.48,0.19))
    if rng.randf()<0.63:
        _stem(lead,Vector3(-0.12,0.52,0.97),top*rng.randf_range(0.28,0.57),0.108,
            Vector4(0.08+wind,0.28,0.41,0.24))

func _stem(body: Habit, anchor: Vector3, height: float, width: float, curve: Vector4) -> void:
    var j := roots.size()
    anchor.x *= hand
    var root := body.socket(anchor.normalized())
    var lean := Vector2(hand*(curve.x+rng.randf_range(-0.066,0.066)),curve.y+rng.randf_range(-0.14,0.17))
    var bend := Vector2(hand*curve.z,curve.w)*rng.randf_range(0.75,1.27)
    roots.append(Vector4(root.x,root.y,root.z,height))
    bends.append(Vector4(lean.x,lean.y,bend.x,bend.y))
    var shape := rng.randf_range(0.91,1.0) if j==0 else rng.randf_range(0.42,0.98)
    var thread := rng.randf_range(0.005,0.013)
    var phase := rng.randf_range(0.0,12.0)
    profiles.append(Vector4(shape,thread,phase,width))
    var count := 64 if j==0 else 40
    var rows := 68 if j==0 else 46
    var foot := drops.point(root,Vector3.DOWN,Vector2.ZERO,Vector2(j,width),Color.WHITE)
    var last := -1
    for ring in rows:
        var t := 0.5-0.5*cos(PI*ring/rows)
        var bulb := lerpf(12.2*pow(t,4),23.09*pow(t,8),shape)
        var gradient := lerpf(12.2*pow(t,3)*(4.0-5.0*t),23.09*pow(t,7)*(8.0-9.0*t),shape)
        var r2 := (bulb+thread)*(1.0-t)+6.0*t*pow(1.0-t,15)
        var dr2 := gradient+6.0*(1.0-16.0*t)*pow(1.0-t,14)-thread
        # A smaller droplet travels along a thread. Compact polynomial
        # support joins the neck with zero slope at both ends.
        var pulse := smoothstep(0.006,0.0105,thread)*0.114
        var s := (t-0.29-4.3*thread)*9.4
        var bump := maxf(0.0,1.0-s*s)
        r2 += pulse*bump*bump*bump
        dr2 -= 56.4*pulse*s*bump*bump
        var center := lean*t*(2.0-t)+bend*(1.65*t*(1.0-t)*(1.0-t))
        var dv := (2.0*lean+1.65*bend*(1.0-3.0*t))*(1.0-t)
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
    profiles.resize(5)
    mat.set_shader_parameter("wells",roots)
    mat.set_shader_parameter("curve",bends)
    mat.set_shader_parameter("profiles",profiles)
    mat.set_shader_parameter("field",load("res://assets/astra/hauyne_growth.png"))
    mat.set_shader_parameter("tone",group.plan.opacity)
    group.bed.bind(mat)
    drops.finish(parent,"Upward rain",mat)
