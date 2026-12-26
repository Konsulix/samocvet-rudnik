## Broken volcanic glass. All dimensions below are in specimen space.
extends RefCounted

const TITLE := "Obsidian"
const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const N_CUTS := 21

var _rng := RandomNumberGenerator.new()
var _glass := Shell.new()
var _centers := PackedVector4Array()
var _sizes := PackedVector4Array()
var _turns := PackedVector4Array()
var _patina: float

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func _flake(at: Vector3, pose: Basis, size: Vector3, steps: int) -> void:
    var id := _centers.size()
    var q := pose.get_rotation_quaternion()
    _centers.append(Vector4(at.x,at.y,at.z,_f(0,80)))
    _turns.append(Vector4(q.x,q.y,q.z,q.w))
    _sizes.append(Vector4(size.x,size.y,size.z,_f(0.86,1.3)))
    var tilt := Vector3(_f(-0.18,0.18),_f(-0.22,0.18),1)
    _glass.cut(tilt,_f(0.61,0.82),_f(-0.92,-0.27))
    _glass.cut(Vector3(_f(-0.33,0.23),_f(-0.26,0.21),-1),_f(0.66,0.9),_f(-0.56,0.41))
    # An uneven girdle left by the parent block. Cuts at the edge have
    # their own rake, so the two faces need not have the same silhouette.
    var start := _f(0,TAU)
    var waist := _rng.randi_range(6,8)
    for i in waist:
        var a := start+TAU*(i+_f(-0.23,0.23))/waist
        _glass.cut(Vector3(cos(a),sin(a),_f(-0.38,0.38)),_f(0.77,1.08),_f(-0.36,0.32))
    # Successive percussion scars eat into the rim from both sides.
    var total := N_CUTS-waist-2
    for i in total:
        var a := start+i*2.39996+_f(-0.48,0.48)
        var side := -1.0 if i%3==2 else 1.0
        var dip := _f(0.39,1.42)
        var axis := Vector3(cos(a),sin(a),side*dip)
        var radius := _f(0.76,1.065)
        _glass.cut(axis,radius,_f(-2.44,-0.44))
    _glass.chip(_rng,roundi(steps*(0.62+0.87*_patina)),0.016+0.031*_patina)
    _glass.shell(id,at,pose,size,steps)

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/obsidian.gdshader")
    mat.set_shader_parameter("cuts",_glass.cuts)
    mat.set_shader_parameter("cores",_centers)
    mat.set_shader_parameter("spans",_sizes)
    mat.set_shader_parameter("spins",_turns)
    mat.set_shader_parameter("melt",load("res://assets/astra/obsidian_melt.png"))
    mat.set_shader_parameter("patina",_patina)
    return mat

func _make(seed_v: int) -> Node3D:
    _rng.seed=seed_v ^ 0x5EBC7A5
    var root := Node3D.new()
    root.name=TITLE
    var pose := Basis.from_euler(Vector3(_f(-0.16,0.04),_f(-0.36,0.41),_f(-0.62,0.52)))
    _patina=pow(_rng.randf(),0.55)
    _flake(Vector3.ZERO,pose,Vector3(_f(0.67,1.02),1.0,_f(0.38,0.58)),48)
    _glass.finish(root,"Glass",_material(),"crystal")
    root.set_meta("astra_genes",{})
    root.set_meta("grown",{})
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.4)
    root.set_meta("glow",Color("405064"))
    return root
