## Fractured wall rock. Cut a block with joint sets, then displace the
## shared points, including the bottom. All attachments use the final skin.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const STONE := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const ETCH := preload("res://assets/astra/gold_etch.png")
const ROCKS := ["basalt","felsite","greenstone"]
const K := 48.0
const DIV := 8

var rock := Batch.new()
var skin := TriangleMesh.new()
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var frame: Basis
var width: float
var depth: float
var thickness: float
var phase: float
var strike: float
var tone: int
var shear: Vector2
var split: Vector2
var lean: float
var damage: float
var contacts := PackedVector4Array()

func _init(sd: int,share: Dictionary,palette: int,wide: bool,steep: bool,integ: int,margin: float) -> void:
    rng.seed = sd ^ 0x726febd
    tone=palette
    var radius := 0.69 if share.kind=="compact" else (0.948 if share.kind=="medium" else 1.24)
    width = _f(0.94,1.08)*radius+(0.27 if wide else 0.0)+margin
    depth = radius*_f(0.62,0.84)+margin*0.93
    thickness = _f(0.39,0.69)*lerpf(0.78,1.12,radius-0.42)
    if steep:
        depth+=0.09
        thickness*=1.24
    var tilt := _f(-0.25,0.25)
    if wide: tilt*=0.46
    frame=Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,_f(0.13,0.37))*Basis(Vector3.UP,_f(-0.24,0.21))
    strike=_f(-0.39,0.37)
    shear=Vector2(_f(-0.25,0.27),_f(-0.27,0.25))
    split=Vector2(_f(-0.71,0.71),_f(-0.55,0.55))
    lean=_f(-0.46,0.48)
    phase=_f(0,6.28)
    damage=0.0 if integ>=88 else (0.16 if integ>=70 else (0.5 if integ>=50 else 1.0))
    relief.seed=rng.randi_range(-10000000,10000000)
    relief.frequency=_f(2.84,4.62)
    relief.fractal_octaves=4
    relief.fractal_gain=0.51
    _carve()
    skin.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*rock.positions)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _point(u: Vector3) -> Vector3:
    var height := (u.y-1.0)*0.5
    var p := Vector3((u.x+shear.x*height)*width,height*thickness,(u.z+shear.y*height)*depth)
    var ridge := relief.get_noise_3dv(p)
    var chips := relief.get_noise_3dv(p*3.47+Vector3.ONE*phase)
    var joint := p.x*split.x+p.y+p.z*split.y+0.062*ridge
    var lip := absf(sin(9.7*joint+phase))
    var notch := (1.0-smoothstep(0.013,0.24,lip))*(0.62+0.45*chips)
    var side := smoothstep(0.52,0.99,maxf(absf(u.x),absf(u.z)))
    var peel := (0.084*ridge+0.038*chips-0.094*notch)*side
    var fault := p.z-strike*p.x+0.17*p.y+0.04*sin(8.7*p.x+phase)+0.085*ridge
    var trough := 1.0-smoothstep(0.02,0.14,absf(fault))
    p.y+=0.073*ridge+0.029*chips-0.033*notch
    p.y+=smoothstep(-0.45,0.0,height)*(0.034*sin(p.x*4.3+phase)+lean*p.z*0.31-0.049*trough)
    p.y+=smoothstep(0.35,0.9,-height)*(0.094*absf(u.z-0.41*u.x)+0.07*ridge)
    p.x+=u.x*peel+0.017*chips
    p.z+=u.z*peel+0.027*ridge
    return frame*p

func _carve() -> void:
    var block := Poly.new()
    var skew := _f(0.0,TAU)
    for i in 9:
        var a := skew+TAU*(i+_f(-0.36,0.36))/9
        var n := Vector3(cos(a),_f(-0.18,0.13),sin(a))
        block.cut(n,_f(0.86,1.11))
        if i%2==0:
            n.y=-_f(0.51,1.29)
            block.cut(n,_f(0.31,0.75)-n.y*0.82)
        else:
            n.y=_f(0.34,0.98)
            block.cut(n,_f(0.51,0.88)+n.y)
    block.cut(Vector3(0.4,-1,0.12),1.04)
    block.cut(Vector3(-0.33,-1,-0.36),1.07)
    block.cut(Vector3(0.47,0.23,1),1.15-damage*0.41)
    block.cut(Vector3(-0.83,0.38,0.52),1.18-damage*0.23)
    for j in block.faces.size():
        var ring := block.faces[j]
        if ring.size()<3: continue
        var center := Poly.mean(ring)
        var shade := _f(0.16,0.89)
        if block.planes[j].normal.y>0.67: shade*=0.43
        if block.planes[j].normal.y< -0.61: shade=_f(0.54,0.98)
        var start := rock.positions.size()
        # The same rational subdivision on both sides of each joint.
        for k in ring.size():
            var a := ring[k-1]
            var b := ring[k]
            var prev := PackedVector3Array([_point(center)])
            for y in range(1,DIV+1):
                var row := PackedVector3Array()
                for x in y+1:
                    var f := (center*(DIV-y)+a*(y-x)+b*x)/DIV
                    row.append(_point(f))
                    if x==0: continue
                    _emit(prev[x-1],row[x-1],row[x],shade)
                    if x<y: _emit(prev[x-1],row[x],prev[x],shade)
                prev=row
        _smooth(start)

func _emit(a: Vector3,b: Vector3,c: Vector3,shade: float) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-18: return
    n=n.normalized()
    var tone_v := Color(shade,0.5,0.5,1.0)
    rock.vertex(a,n,tone_v)
    rock.vertex(c,n,tone_v)
    rock.vertex(b,n,tone_v)

func _smooth(start: int) -> void:
    var normals := {}
    for i in range(start,rock.positions.size(),3):
        var a := rock.positions[i]
        var b := rock.positions[i+1]
        var c := rock.positions[i+2]
        var n := (c-a).cross(b-a)
        normals[a]=normals.get(a,Vector3.ZERO)+n
        normals[b]=normals.get(b,Vector3.ZERO)+n
        normals[c]=normals.get(c,Vector3.ZERO)+n
    for i in range(start,rock.positions.size()):
        var n := rock.normals[i]
        var avg: Vector3 = normals[rock.positions[i]]
        if n.dot(avg)>0.0: rock.normals[i]=n.lerp(avg.normalized(),0.63).normalized()

func ray(x: float,z: float) -> Dictionary:
    var p := Vector3(x,0,z)*K
    return skin.intersect_segment(p+Vector3.UP*3*K,p-Vector3.UP*3*K)

func pin(q: Vector2) -> Vector3:
    var hit := ray(q.x,q.y)
    if hit.is_empty(): return Vector3.INF
    return hit.position/K

func foot(x: float,z: float) -> Vector3:
    var q := Vector2(x*width,z*depth)
    for i in 7:
        var p := pin(q)
        if p.is_finite(): return p
        q*=0.72
    return Vector3.ZERO

func shade(p: Vector3,r: float,strength := 1.0) -> void:
    contacts.append(Vector4(p.x,p.y,p.z,r*strength))

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone",STONE)
    mat.set_shader_parameter("relief",RELIEF)
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("phase",phase)

func finish(root: Node3D,field: Field,rust: Dictionary) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/nativecu_bed.gdshader")
    bind(mat)
    field.bind(mat)
    mat.set_shader_parameter("etch",ETCH)
    mat.set_shader_parameter("rock",tone)
    mat.set_shader_parameter("seam",Vector4(strike,split.x,split.y,thickness))
    mat.set_shader_parameter("chipped",damage)
    contacts.resize(12)
    mat.set_shader_parameter("pockets",contacts)
    Inclusions.iron(mat,rust)
    rock.finish(root,"Wall rock",mat,"base")
    root.set_meta("rock_mineral",ROCKS[tone])
