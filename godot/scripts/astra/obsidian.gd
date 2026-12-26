## Broken volcanic glass. All dimensions below are in specimen space.
extends RefCounted

const TITLE := "Obsidian"
const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const Layout := preload("res://scripts/astra/obsidian_layout.gd")
const Tuff := preload("res://scripts/astra/obsidian_tuff.gd")
const N_CUTS := 21

var _rng := RandomNumberGenerator.new()
var _glass := Shell.new()
var _centers := PackedVector4Array()
var _sizes := PackedVector4Array()
var _turns := PackedVector4Array()
var _patina: float
var _bed := Tuff.new()

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func _flake(at: Vector3, pose: Basis, size: Vector3, steps: int, shape: int) -> void:
    var id := _centers.size()
    var q := pose.get_rotation_quaternion()
    _centers.append(Vector4(at.x,at.y,at.z,_f(0,80)))
    _turns.append(Vector4(q.x,q.y,q.z,q.w))
    var density := _f(0.86,1.3)*clampf(pow(0.36/size.z,0.65),0.84,2.7)
    if shape==Layout.Shape.NODULE: density*=-1.24
    _sizes.append(Vector4(size.x,size.y,size.z,density))
    var wear := 0.016+0.031*_patina
    var scars := roundi(steps*(0.62+0.87*_patina))
    if shape==Layout.Shape.NODULE:
        # A rounded residual skin with a few new scars where perlite spalled.
        _glass.cut(Vector3.BACK,1.0,1.0)
        var spot := _f(0,TAU)
        for i in N_CUTS-1:
            var a := spot+2.39996*i
            var axis := Vector3(cos(a),sin(a),_f(-1.3,1.18))
            var reach := _f(0.76,0.94) if i<2 else _f(0.93,1.095)
            _glass.cut(axis,reach,_f(-1.2,0.41))
        wear=0.073
        scars=roundi(0.2*steps)
    else:
        _break(shape)
        if shape==Layout.Shape.PETAL:
            scars=roundi(steps*0.37)
    _glass.chip(_rng,scars,wear)
    _glass.shell(id,at,pose,size,steps)
    assert(_glass.cuts.size()==N_CUTS*(id+1))

func _break(shape: int) -> void:
    var tilt := Vector3(_f(-0.18,0.18),_f(-0.22,0.18),1)
    _glass.cut(tilt,_f(0.61,0.82),_f(-0.92,-0.27))
    _glass.cut(Vector3(_f(-0.33,0.23),_f(-0.26,0.21),-1),_f(0.66,0.9),_f(-0.56,0.41))
    # An uneven girdle left by the parent block. Cuts at the edge have
    # their own rake, so the two faces need not have the same silhouette.
    var start := _f(0,TAU)
    var waist := _rng.randi_range(6,8)
    if shape==Layout.Shape.KNIFE:
        # Two unequal flanks meeting at the high end of a long flake.
        for sign_x in [-1.0,1.0]:
            var slope := _f(0.51,1.21)
            _glass.cut(Vector3(sign_x,slope,_f(-0.23,0.18)),_f(0.61,0.79),_f(-0.55,-0.11))
            _glass.cut(Vector3(sign_x,-0.41,_f(-0.4,0.32)),_f(0.81,1.06),_f(-0.1,0.31))
        _glass.cut(Vector3(_f(-0.4,0.4),-1,0),0.91,0.22)
        _glass.cut(Vector3(_f(-0.62,0.63),1,_f(-0.61,0.71)),_f(0.91,1.32),-0.18)
        waist=6
    else:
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

func _contacts(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("neighbors",_centers.size())
    mat.set_shader_parameter("cores",_centers)
    mat.set_shader_parameter("spans",_sizes)
    mat.set_shader_parameter("spins",_turns)
    if not _bed.mesh.cuts.is_empty(): _bed.contact(mat)

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/obsidian.gdshader")
    mat.set_shader_parameter("cuts",_glass.cuts)
    _contacts(mat)
    mat.set_shader_parameter("melt",load("res://assets/astra/obsidian_melt.png"))
    mat.set_shader_parameter("patina",_patina)
    return mat

func _make(seed_v: int) -> Node3D:
    _rng.seed=seed_v ^ 0x5EBC7A5
    var root := Node3D.new()
    root.name=TITLE
    var layout := Layout.new(seed_v)
    if not layout.bed.is_empty():
        _bed.build(seed_v,layout.bed)
    _patina=pow(_rng.randf(),0.55)
    for spec in layout.glass:
        var center: Vector3=spec.at
        if spec.shape==Layout.Shape.NODULE:
            center=_bed.seat(center)
        _flake(center,spec.pose,spec.size,spec.steps,spec.shape)
    if not layout.bed.is_empty():
        var rock := _bed.material()
        _contacts(rock)
        _bed.mesh.finish(root,"Matrix",rock,"base")
    _glass.finish(root,"Glass",_material(),"crystal")
    root.set_meta("composition",Layout.FORMS[layout.form])
    root.set_meta("astra_genes",{})
    root.set_meta("grown",{})
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.4)
    root.set_meta("glow",Color("405064"))
    return root
