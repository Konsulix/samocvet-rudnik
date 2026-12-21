## A mineral-bearing lens between two faults. The fold in the broken
## silhouette continues into the schist shader and into the view through beryl.
extends RefCounted

const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const RES := 80
const MAG := 32.0
const UP := Vector3.UP*4.0*MAG
const STEPS := 9

var slab := Batch.new()
var frame: Basis
var span: Vector3
var phase: float
var slope: float
var drift: Vector3
var shear: Vector3
var wafer: float
var stone: int
var rng: RandomNumberGenerator
var grit := FastNoiseLite.new()
var ground := TriangleMesh.new()
var relief := PackedByteArray()
var rect := Rect2()
var sites := []
var shadows := PackedVector4Array()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(plan: Recipe) -> void:
    rng=Recipe.stream(plan.sd,0x775fa14)
    stone=plan.matrix
    phase=_f(0,TAU)
    slope=_f(-0.41,0.42)
    var breadth := 1.0 if plan.share.kind=="compact" else (1.20 if plan.share.kind=="medium" else 1.43)
    var bank := plan.hand*_f(-0.35,0.34)
    var pitch := _f(0.018,0.285)
    if plan.form in [Recipe.Form.SLANT,Recipe.Form.REEF]:
        bank=-plan.hand*_f(0.105,0.365)
        pitch=_f(0.12,0.32)
    if plan.form==Recipe.Form.SECTION: pitch=_f(0.25,0.47)
    frame=Basis(Vector3.BACK,bank)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.31,0.31))
    span=Vector3(_f(1.075,1.22)*breadth,_f(0.54,0.91),_f(0.80,0.97)*breadth)
    if plan.form in [Recipe.Form.SHEAF,Recipe.Form.REEF,Recipe.Form.CROSS]: span.x*=1.11
    if plan.form==Recipe.Form.SECTION: span.y*=1.19
    drift=Vector3(_f(-0.27,0.28),0,_f(-0.27,0.18))
    shear=Vector3(_f(-0.071,0.071),0,_f(-0.054,0.054))
    wafer=_f(0.055,0.125)
    grit.seed=rng.randi_range(-10000000,10000000)
    grit.frequency=_f(2.0,3.8)
    grit.fractal_octaves=4
    grit.fractal_gain=0.56
    _cleave()
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*slab.positions)
    _survey()

func _cleave() -> void:
    var rock := Poly.new()
    var cuts := rng.randi_range(7,11)
    for i in cuts:
        var a := phase+(i+_f(-0.23,0.23))*TAU/cuts
        var n := Vector3(cos(a),_f(-0.19,0.19),sin(a))
        rock.cut(n,_f(0.83,1.08)+n.y)
    # Irregular underside. The low point sits under a different corner
    # on every hand sample. Striking from below leaves fresh oblique faces.
    var heel := Vector3(_f(-0.73,0.73),-1,_f(-0.58,0.61))
    rock.cut(heel,_f(0.64,1.12))
    rock.cut(Vector3(-heel.x,-1,-heel.z),_f(0.78,1.14))
    for j in 7:
        var a := (j+_f(-0.30,0.30))*TAU/7+phase*2.7
        rock.cut(Vector3(cos(a),_f(-1.25,-0.36),sin(a)).normalized(),_f(0.765,0.964))
    for j in 4:
        var a := (j+_f(-0.33,0.33))*TAU/4+phase*3.1
        rock.cut(Vector3(cos(a),_f(0.32,0.92),sin(a)).normalized(),_f(1.014,1.20))
    for i in rock.faces.size():
        var poly := rock.faces[i]
        if poly.size()<3: continue
        var n := rock.planes[i].normal
        var fresh := _f(0.04,0.32) if n.y>0.72 else _f(0.58,1.0)
        if n.y<0.7 and rng.randf()<0.22: fresh*=0.26
        var normal := frame*((n*Vector3(1,2,1))/span).normalized()
        var center := Poly.mean(poly)
        for j in poly.size():
            _patch(center,poly[j-1],poly[j],normal,fresh)

func _fold(q: Vector3) -> Vector3:
    var depth := (1.0-q.y)*0.5
    var p := Vector3(q.x,-depth,q.z)*span
    var broad := grit.get_noise_3dv(p*Vector3(0.64,0.83,0.57))
    var grain := grit.get_noise_3dv(p*2.8)
    var field := p.y+slope*p.x-0.09*p.z+0.058*sin(3.21*p.x+2.7*p.z+phase)
    var plate := tanh(sin(29.0*field+phase+1.6*broad)*2.1)
    var fissure := smoothstep(-0.29,-0.14,broad)-1.0
    var lip := broad*0.058+grain*0.027+0.023*plate
    lip+=fissure*(0.012+0.049*depth)
    p+=drift*depth+Vector3(q.x,0,q.z)*lip
    p+=shear*tanh(field*7+1.8)
    p.y+=0.069*broad+0.037*grain+0.031*plate+0.028*fissure
    p.y-=wafer*(q.x*q.x+0.62*q.z*q.z)
    p.y+=0.037*sin(3.3*p.x-2.0*p.z+phase)-depth*0.056*absf(broad)
    return frame*p

func _patch(a: Vector3,b: Vector3,c: Vector3,normal: Vector3,fresh: float) -> void:
    var prev := PackedVector3Array([_fold(a)])
    for i in range(1,STEPS+1):
        var ring := PackedVector3Array()
        for j in range(i+1):
            ring.append(_fold((a*(STEPS-i)+b*(i-j)+c*j)/float(STEPS)))
            if j:
                _face(prev[j-1],ring[j-1],ring[j],normal,fresh)
                if j<i: _face(prev[j-1],ring[j],prev[j],normal,fresh)
        prev=ring

func _face(a: Vector3,b: Vector3,c: Vector3,normal: Vector3,fresh: float) -> void:
    var cross := (b-a).cross(c-a)
    if cross.length_squared()<1e-18: return
    var n := cross.normalized().lerp(normal,0.24+0.38*fresh).normalized()
    var shade := Color(fresh,_f(0.26,0.73),0.0)
    slab.vertex(a,n,shade)
    slab.vertex(c,n,shade)
    slab.vertex(b,n,shade)
    rect=rect.expand(Vector2(a.x,a.z))
    rect=rect.expand(Vector2(b.x,b.z))
    rect=rect.expand(Vector2(c.x,c.z))

func hit(q: Vector2) -> Dictionary:
    var ray := Vector3(q.x,0,q.y)*MAG
    return ground.intersect_segment(ray+UP,ray-UP)

func pin(q: Vector2) -> Vector3:
    var h := hit(q)
    return Vector3.INF if h.is_empty() else h.position/MAG

func seat(x: float,z: float) -> Vector3:
    var a := frame*Vector3(x,0,z)
    var q := Vector2(a.x,a.z)
    for j in 5:
        var p := pin(q)
        if p.is_finite(): return p
        q*=0.79
    return pin(Vector2.ZERO)

# Each texel records the highest real triangle, not a smoothed analytic
# substitute. Keep the unquantised intersections for roots and satellites.
func _survey() -> void:
    rect=rect.grow(0.062)
    relief.resize(RES*RES)
    for z in RES:
        for x in RES:
            var q := rect.position+rect.size*Vector2(x+0.5,z+0.5)/RES
            var h := hit(q)
            if h.is_empty(): continue
            var p: Vector3=h.position/MAG
            relief[z*RES+x]=clampi(roundi(p.y*94.0+144.0),1,255)
            if x%3==1 and z%2==1 and h.normal.y>0.38: sites.append([p,h.normal,x,z])

func shadow(p: Vector3, radius: float, _gain := 1.0) -> void:
    if shadows.size()<20: shadows.append(Vector4(p.x,p.y,p.z,radius))

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("bed_frame",frame.transposed())
    mat.set_shader_parameter("matrix_kind",stone)
    mat.set_shader_parameter("strata",Vector2(phase,slope))
    mat.set_shader_parameter("grit_map",preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("slip_map",preload("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))

func finish(root: Node3D, glass: ShaderMaterial, host: ShaderMaterial) -> void:
    bind(glass)
    bind(host)
    var height := Image.create_from_data(RES,RES,false,Image.FORMAT_R8,relief)
    glass.set_shader_parameter("bed_map",ImageTexture.create_from_image(height))
    glass.set_shader_parameter("bed_rect",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
    host.set_shader_parameter("rough_map",preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    shadows.resize(20)
    host.set_shader_parameter("seats",shadows)
    slab.finish(root,"Schist" if stone<2 else "Marble",host,"base")
    root.set_meta("rock_mineral",Recipe.MATRIX[stone])
    root.set_meta("matrix",Recipe.MATRIX[stone])
    if Survey.ground: root.set_meta("life_top",[ground,MAG])
