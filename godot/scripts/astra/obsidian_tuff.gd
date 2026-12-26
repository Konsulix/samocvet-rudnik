## A dry, blocky fragment of welded ash. Planes in host coordinates also
## give the height of the ledge where a glass nodule breaks the surface.
extends RefCounted

const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const ASH := "res://assets/textures/rock_04/rock_04_"
const BREAK := "res://assets/textures/marble_cliff_05/marble_cliff_05_"
const TINT := [Color("c4b8a5"),Color("b67c5c"),Color("739498")]

var mesh := Shell.new()
var _rng := RandomNumberGenerator.new()
var kind := 0
var _phase := Vector3.ZERO

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func build(seed_v: int, bed: Dictionary) -> void:
    _rng.seed=seed_v ^ 0x321CA5
    kind=_rng.randi_range(0,TINT.size()-1)
    _phase=Vector3(_f(0,20),_f(0,20),_f(0,20))
    mesh.cut(Vector3(_f(-0.15,0.12),1,_f(-0.21,0.11)),0.96,0)
    mesh.cut(Vector3(_f(-0.38,0.44),-1,_f(-0.49,0.41)),_f(0.76,1.04),0)
    var start := _f(0,TAU)
    for i in 7:
        var a := start+TAU*(i+_f(-0.27,0.27))/7
        mesh.cut(Vector3(cos(a),_f(-0.37,0.21),sin(a)),_f(0.77,1.09),0)
    # Pitched foot and roof, with fresh diagonal splits through the crust.
    for i in 9:
        var a := start+float(i)*2.39996+_f(-0.28,0.23)
        var dip := _f(-1.26,-0.61) if i<5 else _f(0.26,1.18)
        var dist := _f(0.71,1.04) if dip<0 else _f(0.95,1.21)
        mesh.cut(Vector3(cos(a),dip,sin(a)),dist,0)
    mesh.chip(_rng,_rng.randi_range(36,61),_f(0.125,0.21))
    mesh.shell(0,bed.at,bed.pose,bed.size,39)

func seat(pos: Vector3) -> Vector3:
    var local := mesh.frame.transposed()*(pos-mesh.center)/mesh.axes
    var upper := 1.0
    for attempt in 5:
        upper=1.5
        var valid := true
        for plane in mesh.cuts:
            var h := 1.0-plane.x*local.x-plane.z*local.z
            if plane.y>0.04: upper=minf(upper,h/plane.y)
            if h<0.035: valid=false
        if valid and upper>0.52: break
        local.x*=0.91
        local.z*=0.91
    local.y=upper+(mesh.frame.y.dot(pos)-0.07)/mesh.axes.y
    return mesh.center+mesh.frame*(local*mesh.axes)

func contact(mat: ShaderMaterial) -> void:
    var q := mesh.frame.get_rotation_quaternion()
    mat.set_shader_parameter("bed_spin",Vector4(q.x,q.y,q.z,q.w))
    mat.set_shader_parameter("bed_origin",mesh.center)
    mat.set_shader_parameter("bed_axes",mesh.axes)
    mat.set_shader_parameter("bed_planes",mesh.cuts)
    mat.set_shader_parameter("bed_tint",TINT[kind].srgb_to_linear())
    mat.set_shader_parameter("ash",load(ASH+"diff_1k.jpg"))

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/obsidian_tuff.gdshader")
    mat.set_shader_parameter("phase",_phase)
    mat.set_shader_parameter("crust",load(BREAK+"diff_1k.jpg"))
    mat.set_shader_parameter("relief",load(ASH+"nor_gl_1k.jpg"))
    return mat
