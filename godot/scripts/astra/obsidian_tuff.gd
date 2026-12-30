## A dry, blocky fragment of welded ash. Planes in host coordinates also
## give the height of the ledge where a glass nodule breaks the surface.
extends RefCounted

const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const ASH := "res://assets/textures/rock_04/rock_04_"
const BREAK := "res://assets/textures/marble_cliff_05/marble_cliff_05_"
const TINT := [Color("c3b9ab"),Color("ac8065"),Color("7d9295")]

var mesh := Shell.new()
var _rng := RandomNumberGenerator.new()
var kind := 0
var _phase := Vector3.ZERO
var _planes := PackedVector4Array()
var _spurs := PackedVector4Array()
var _radii := PackedVector4Array()
var _spins := PackedVector4Array()
var _host: Dictionary
var _seam := PackedVector3Array()
var _erosion := FastNoiseLite.new()

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func build(seed_v: int, bed: Dictionary) -> void:
    _host=bed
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
    mesh.chip(_rng,_rng.randi_range(37,54),_f(0.044,0.081))
    mesh.shell(0,bed.at,bed.pose,bed.size,44)
    _planes=mesh.cuts.duplicate()
    # A few ledges left by the same joint run into the central block.
    # Adjacent slabs share the strata, not their planes of fracture.
    var angle := _f(0.69,2.52)
    var count := _rng.randi_range(3,6)
    var dip := _f(-0.19,0.17)
    for i in count:
        var a := angle+TAU*(i+_f(-0.2,0.2))/count
        var level := _f(-0.41,0.46)
        if i==1: level=-_f(0.74,1.48)
        if i==2: level=_f(0.66,1.13)
        var radius := _f(0.32,0.59)
        var shape := Vector3(radius,_f(0.35,0.7)*bed.size.y,_f(0.17,0.35))
        var turn := Basis.from_euler(Vector3(_f(-0.25,0.31),_f(-0.41,0.44),dip+_f(-0.17,0.14)))
        var local := Vector3(cos(a),level,sin(a))
        var height := _support(local)
        local*=(_f(0.71,0.88)/height)
        shape.x=minf(radius,(1.13-absf(local.x))*bed.size.x)
        shape.z=minf(shape.z,(1.14-absf(local.z))*bed.size.z)
        shape.x=maxf(0.18,shape.x)
        shape.z=maxf(0.13,shape.z)
        _spur(local*bed.size,turn,shape)

func _support(u: Vector3) -> float:
    var d := 0.0
    for p in _planes:
        d=maxf(d,p.x*u.x+p.y*u.y+p.z*u.z)
    return d

func _spur(pos: Vector3, turn: Basis, size: Vector3) -> void:
    var at: Vector3=_host.at+_host.pose*pos
    var pose: Basis=_host.pose*turn
    var q := pose.get_rotation_quaternion()
    _spurs.append(Vector4(at.x,at.y,at.z,0))
    _spins.append(Vector4(q.x,q.y,q.z,q.w))
    _radii.append(Vector4(size.x,size.y,size.z,0))
    mesh.cut(Vector3(_f(-0.31,0.28),1,_f(-0.35,0.26)),_f(0.61,0.99),0)
    mesh.cut(Vector3(_f(-0.21,0.32),-1,_f(-0.39,0.37)),0.85,0)
    var phase := _f(0,TAU)
    for i in 7:
        var a := phase+TAU*(i+_f(-0.24,0.24))/7
        mesh.cut(Vector3(cos(a),_f(-0.71,0.77),sin(a)),_f(0.69,1.07),0)
    for i in 4:
        var a := phase+TAU*(i+0.36)/4.0
        mesh.cut(Vector3(cos(a),_f(-1.28,-0.65),sin(a)),_f(0.67,1.06),0)
    mesh.chip(_rng,21,_f(0.09,0.14))
    mesh.shell(_spurs.size(),at,pose,size,14)

func _seat(pos: Vector3) -> Vector3:
    var pose: Basis=_host.pose
    var local: Vector3=pose.transposed()*(pos-_host.at)/_host.size
    var upper := 1.0
    for attempt in 5:
        upper=1.5
        var valid := true
        for plane in _planes:
            var h := 1.0-plane.x*local.x-plane.z*local.z
            if plane.y>0.04: upper=minf(upper,h/plane.y)
            if h<0.035: valid=false
        if valid and upper>0.52: break
        local.x*=0.91
        local.z*=0.91
    local.y=upper+(pose.y.dot(pos)-0.07)/_host.size.y
    return _host.at+pose*(local*_host.size)

# The remnant perlite stands proud in irregular patches around the glass.
# Use the same height field across all rock joints so ridges stay closed.
func enclose(nodules: Array[Dictionary]) -> void:
    _erosion.seed=_rng.randi()
    _erosion.fractal_octaves=4
    _erosion.frequency=2.4
    _erosion.fractal_gain=0.36
    for part in nodules:
        part.at=_seat(part.at)
        var local: Vector3=_host.pose.transposed()*(part.at-_host.at)
        var r: float=(part.size.x+part.size.y+part.size.z)/3.0
        _seam.append(Vector3(local.x,local.z,r))
    mesh.displace(_rind)
    # For pea-sized remnants the difference between the support plane
    # and the final eroded surface can exceed a whole diameter.
    var query := mesh.surface()
    var up: Vector3=_host.pose.y
    for i in range(2,nodules.size()):
        var part: Dictionary=nodules[i]
        var hit := query.intersect_ray(part.at+up*2.0,-up)
        if not hit.is_empty():
            part.at=hit.position+up*_seam[i].z*_f(-0.25,0.12)

func _rind(pos: Vector3) -> Vector3:
    var pose: Basis=_host.pose
    var p: Vector3=pose.transposed()*(pos-_host.at)
    if p.y<=0: return Vector3.ZERO
    var grain := _erosion.get_noise_2d(p.x,p.z)
    var height := 0.0
    for seam in _seam:
        var dx := p.x-seam.x
        var dz := p.z-seam.y
        var dist := sqrt(dx*dx+dz*dz)/seam.z
        var ridge := 1.0-smoothstep(0.65,1.43,dist-0.19*grain)
        height=maxf(height,seam.z*ridge)
    var depth: float=_host.size.y
    return pose.y*height*clampf(0.16+0.25*grain,0.01,0.31)*smoothstep(0.0,depth*0.74,p.y)
func contact(mat: ShaderMaterial) -> void:
    var q: Quaternion=_host.pose.get_rotation_quaternion()
    mat.set_shader_parameter("bed_spin",Vector4(q.x,q.y,q.z,q.w))
    mat.set_shader_parameter("bed_origin",_host.at)
    mat.set_shader_parameter("bed_axes",_host.size)
    mat.set_shader_parameter("bed_planes",_planes)
    mat.set_shader_parameter("spur_count",_spurs.size())
    mat.set_shader_parameter("ledges",_spurs)
    mat.set_shader_parameter("ledges_size",_radii)
    mat.set_shader_parameter("ledges_spin",_spins)
    var tint: Color=TINT[kind].srgb_to_linear()
    mat.set_shader_parameter("bed_tint",Vector4(tint.r,tint.g,tint.b,1))
    mat.set_shader_parameter("ash",load(ASH+"diff_1k.jpg"))

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/obsidian_tuff.gdshader")
    mat.set_shader_parameter("phase",_phase)
    mat.set_shader_parameter("crust",load(BREAK+"diff_1k.jpg"))
    mat.set_shader_parameter("relief",load(ASH+"nor_gl_1k.jpg"))
    mat.set_shader_parameter("pore",load("res://assets/astra/obsidian_melt.png"))
    return mat
