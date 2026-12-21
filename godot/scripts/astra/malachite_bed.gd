## A broken, tilted block, cut by joint planes of different ages. The
## contact bed and the closed underside are two ends of the same mesh.
extends RefCounted

const Surface := preload("res://scripts/astra/malachite_surface.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const STONE := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const RIND := preload("res://assets/astra/malachite_rind.png")
const KINDS := ["dolomite","slate","quartzite"]
const IRON := {tint=Vector3(1.14,0.84,0.57),density=0.88,height=1.3}
const N := 88
const SCALE := 32.0

static var surface_shader: Shader = load("res://shaders/astra/malachite_bed.gdshader")

var shell := Surface.new()
var rock := TriangleMesh.new()
var rim := PackedVector2Array()
var rng := RandomNumberGenerator.new()
var fracture := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var strata := Vector4()
var width: float
var depth: float
var thickness: float
var slope: float
var pitch: float
var phase: float
var kind: int
var breaks := PackedVector4Array()
var _overhang := 0.0
var _apron: float
var _style: int
var _heel: float
var _split: Vector2
var _spur := Vector2.ZERO
var rust_at := Vector3.ZERO

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int, share: String, apron := 0.0) -> void:
    _apron=apron
    rng.seed=sd ^ 0x561ceb3
    kind=rng.randi_range(0,2)
    var scale_v: float = {"compact":1.02,"medium":1.22,"wide":1.43}[share]
    width=scale_v*_f(0.98,1.06)
    depth=scale_v*_f(0.70,0.85)
    thickness=_f(0.43,0.69)
    phase=_f(-5.0,5.0)
    slope=_f(-0.175,0.175)
    pitch=_f(0.17,0.32)
    _overhang=_f(-0.18,0.10)
    strata=Vector4(_f(-0.29,0.28)-slope,1.0,_f(-0.27,0.28)+pitch,_f(0.19,0.74)*thickness)
    fracture.seed=rng.randi()
    fracture.frequency=_f(2.2,3.8)
    fracture.fractal_octaves=3
    grit.seed=rng.randi()
    grit.frequency=_f(9.0,14.0)
    grit.fractal_octaves=3
    var sides := rng.randi_range(7,11)
    for i in sides:
        var angle := phase+(i+_f(-0.18,0.18))*TAU/sides
        breaks.append(Vector4(cos(angle),sin(angle),_f(0.84,1.025),_f(-0.25,0.07)))
    # Newer strikes cut across two old faces at once, deep under the heel.
    for i in 6:
        var angle := phase+(i+_f(-0.31,0.31))*TAU/6.0
        breaks.append(Vector4(cos(angle),sin(angle),_f(1.32,1.82),_f(-1.07,-0.88)))
    # The weak bedding and the later fault are independent of the
    # surface pattern. Some seams break as plates, others as wedges.
    var fault := RandomNumberGenerator.new()
    fault.seed=sd ^ 0x34df99f
    _style=fault.randi_range(0,2)
    _heel=fault.randf_range(0.74,1.14)
    _split=Vector2.from_angle(fault.randf_range(-PI,PI))
    if share=="compact":
        var side := -1.0 if fault.randf()<0.5 else 1.0
        _spur=Vector2.from_angle(PI*0.5+side*fault.randf_range(0.47,0.89))
    if _style==0:
        thickness*=0.81
        _overhang*=1.24
    elif _style==1:
        thickness*=1.16
    else:
        _overhang+=0.15*_split.x
    _grow()
    rock.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*shell.faces)

func level(x: float,z: float) -> float:
    var top := slope*x-pitch*z+0.052*sin(2.84*x+phase-1.85*z)+0.029*cos(4.16*z+phase)
    var seam := _split.dot(Vector2(x,z))
    if _style==1: top+=0.165*smoothstep(0.24,0.93,seam)
    if _style==2: top-=0.11*smoothstep(0.18,0.67,seam)
    return top

func hit(q: Vector2) -> Dictionary:
    return rock.intersect_segment(Vector3(q.x,3.0,q.y)*SCALE,Vector3(q.x,-2.5,q.y)*SCALE)

func pin(q: Vector2) -> Vector3:
    var contact := hit(q)
    return Vector3.INF if contact.is_empty() else contact.position/SCALE

func _grow() -> void:
    var previous := PackedInt32Array()
    for j in range(-7,29):
        var ring := PackedInt32Array()
        var reach := clampf(1.0+minf(j,0)/7.0-maxf(j-15,0)/13.0,0.0,1.0)
        var side := clampf(1.0-j/15.0,0.0,1.0)
        for i in (1 if reach<0.0001 else N):
            var a := TAU*(i+_f(-0.29,0.29))/N
            var ray := Vector2.from_angle(a)
            var k := clampf(side+_f(-0.018,0.018),0,1) if side>0.0 and side<1.0 else side
            var r := 1.21
            for cut in breaks:
                var d := ray.x*cut.x+ray.y*cut.y
                if d>0.0: r=minf(r,(cut.z+k*cut.w)/d)
            # A broad missing wedge, occasional narrow bites and a bevel.
            var edge := 0.12*pow(maxf(0.0,cos(a-phase)*2.8-1.8),2.0)
            edge+=0.044*maxf(0.0,cos(5*a+phase)-0.25)+0.076*maxf(0.0,1.0-6.0*k)
            var radial := reach*(r-edge+0.024*sin(7*a+phase))
            var cross_v := ray.dot(_split)
            if _style==0:
                radial*=1.0+0.062*sin(14.0*k+0.96*cross_v)*k
            elif _style==1:
                radial*=1.0-0.31*maxf(0.0,cross_v)*k
            else:
                radial*=1.0+0.12*cross_v-0.085*cos(3.0*a+phase)
            # Preserve a corner of the original fault on narrow slabs.
            # Its shoulder leaves somewhere to grow a companion even
            # when the sawn face spans almost the entire piece.
            var shoulder := ray.dot(_spur)
            if shoulder>0.72:
                var rib := 1.18-2.67*(1.0-shoulder)-0.37*k+0.021*sin(a*7.0+phase)
                radial=maxf(radial,rib*reach)
            var q := ray*Vector2(width,depth)*radial
            q.y+=_apron*maxf(0.0,ray.y)*radial
            q.x+=_overhang*k
            q.y-=0.061*k
            var split := q.dot(_split)
            var end := thickness
            if _style==1:
                end*=clampf(1.0-0.39*split*_heel,0.48,1.46)
            elif _style==2:
                end*=0.78+0.41*smoothstep(-0.41,0.25,split)
            var p := Vector3(q.x,level(q.x,q.y)-end*k,q.y)
            var lump := fracture.get_noise_3dv(p)
            var flint := grit.get_noise_3dv(p)
            var z := strata.dot(Vector4(p.x,p.y,p.z,1.0))+0.029*lump+0.016*flint
            var joint := 1.0-smoothstep(0.001,0.053,absf(z))
            var scar := 1.0-smoothstep(0.013,0.094,absf(p.x-p.y*0.49+p.z*0.28+0.12*phase+0.04*lump))
            var wear := smoothstep(-0.51,0.46,lump+0.22*sin(phase+p.x*4.22))
            var rough := (0.068*lump+0.046*flint)*(0.29+wear)
            var lip := smoothstep(0.63,0.98,reach)
            var notch := (0.066*joint+0.091*scar)*wear
            var v := z+split*0.26+0.12*thickness+0.043*lump
            var shelf := smoothstep(-0.063,0.0,v)*(1.0-smoothstep(0.0,0.023,v))
            if _style==0: notch+=0.079*shelf
            if _style==2: notch+=0.055*maxf(0.0,flint+0.5)*smoothstep(0.021,0.108,k)
            var dr := lip*(rough-notch-0.034*smoothstep(0.0,0.045,z))
            p.x+=ray.x*dr
            p.z+=ray.y*dr
            p.y+=rough*(0.73+0.72*k)-0.43*notch
            p.y+=k*(0.14*lump+0.08*reach-0.07*maxf(0.0,-p.z))
            var crust := clampf(1.0-1.38*k+0.32*flint+0.24*lump,0,1)
            ring.append(shell.vertex(p,Color(crust,wear,1.0-0.74*joint-0.48*scar,0.5+0.44*lump)))
            if j==15: rim.append(Vector2(p.x,p.z))
        shell.bridge(previous,ring)
        previous=ring
    shell.seal(false)

func material(field: RefCounted, rust: bool, shadows: Array) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=surface_shader
    mat.set_shader_parameter("stone",STONE)
    mat.set_shader_parameter("relief",RELIEF)
    mat.set_shader_parameter("rind",RIND)
    mat.set_shader_parameter("strata",strata)
    mat.set_shader_parameter("rock",kind)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("rust_at",rust_at)
    mat.set_shader_parameter("quartz",smoothstep(-0.82,0.72,_split.x))
    var dots := PackedVector4Array()
    for row: Array in shadows:
        var p: Vector3 = row[0]
        dots.append(Vector4(p.x,p.y,p.z,row[1]))
    dots.resize(3)
    mat.set_shader_parameter("dots",dots)
    Inclusions.iron(mat,IRON if rust else {})
    field.bind(mat)
    return mat
