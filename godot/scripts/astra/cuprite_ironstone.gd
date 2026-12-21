## One continuous weathered rind, cut walls and a rough, broken sole.
## Directions and dimensions are given in the tilted bed frame.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SCALE := 32.0
const SAND := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const FAULT := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg")
const GRAIN := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const STONE := ["limonitic_ironstone", "pale_gossan", "blue_ironstone"]
const RIM := [Vector3(0.35,0.173,0.067), Vector3(0.46,0.394,0.295), Vector3(0.142,0.221,0.229)]
const FRESH := [Vector3(0.177,0.113,0.081), Vector3(0.32,0.256,0.205), Vector3(0.101,0.127,0.164)]

var rock := Batch.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var frame: Basis
var size: Vector3
var lip := PackedVector3Array()
var ground := TriangleMesh.new()
var tone: int
var shear: Vector2
var phase: float
var pockets := PackedVector4Array()
var top_count: int
var patina: Vector3
var stone: Vector3

func _init(sd: int, slope: Basis, dims: Vector3) -> void:
    rng.seed = sd ^ 0x4d13b2
    frame = slope
    size = dims
    var u := rng.randf()
    tone = 0 if u<0.44 else (1 if u<0.73 else 2)
    patina = RIM[tone]*rng.randf_range(0.78,1.14)
    stone = FRESH[tone]*rng.randf_range(0.82,1.22)
    noise.seed = rng.randi_range(-10000000,10000000)
    noise.frequency = rng.randf_range(1.7,2.4)
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.54
    phase = rng.randf_range(0.06,5.86)
    shear = Vector2(rng.randf_range(-0.49,0.37),rng.randf_range(-0.28,0.26))
    _split()
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock.positions)

func project(point: Vector3, along: Vector3) -> Vector3:
    var hit := ground.intersect_segment((point+along*4.0)*SCALE,(point-along*4.0)*SCALE)
    return hit.position/SCALE if not hit.is_empty() else Vector3.INF

# Find an actual surface, retreating inward if a broken corner is missing.
func ledge(x: float, z: float) -> Vector3:
    var q := frame*Vector3(x,0,z)
    for k in 8:
        var p := project(q,frame.y)
        if p.is_finite(): return p
        q *= 0.82
    return frame*Vector3(0,-0.05,0)

func shade(p: Vector3, r: float) -> void:
    if pockets.size()<14:
        pockets.append(Vector4(p.x,p.y,p.z,r))

func _relief(q: Vector3, depth: float, edge: float) -> Vector3:
    var p := q*size
    var macro := noise.get_noise_3dv(p)
    var grit := noise.get_noise_3dv(p*3.93+Vector3.ONE*phase)
    var plane := p.y+shear.dot(Vector2(p.x,p.z))+0.071*macro
    var flaw := 1.0-smoothstep(0.014,0.137,absf(sin(plane*7.7+phase)))
    var cleft := (0.03+0.07*edge)*(0.79+0.37*grit)*flaw
    var facet := p.x*0.52+p.z*0.83+0.065*macro
    var shelf := smoothstep(-0.039,0.038,sin(facet*6.37+phase))*0.051-0.025
    p.y += (shelf+0.068*macro)*(1.0-0.53*depth)+0.029*grit-cleft*0.3
    var chip := (0.115*macro+0.044*grit-cleft)*edge
    p.x += q.x*chip+0.015*grit
    p.z += q.z*chip+0.019*macro
    return frame*p

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-18: return
    n = n.normalized()
    rock.vertex(a,n,tint)
    rock.vertex(b,n,tint)
    rock.vertex(c,n,tint)

func _bridge(prev: PackedVector3Array, row: PackedVector3Array, tint: Color) -> void:
    for i in row.size():
        var a := prev[i-1]
        var b := row[i-1]
        var c := row[i]
        var d := prev[i]
        if a.distance_squared_to(c)<b.distance_squared_to(d):
            _tri(a,b,c,tint)
            _tri(a,c,d,tint)
        else:
            _tri(a,b,d,tint)
            _tri(b,c,d,tint)

func _split() -> void:
    var corners := rng.randi_range(10,15)
    var crust := PackedVector3Array()
    var sole := PackedVector3Array()
    var knuckle := PackedVector3Array()
    var drift := Vector3(rng.randf_range(-0.16,0.16),0,rng.randf_range(-0.17,0.17))
    var slope := Vector2(rng.randf_range(-0.43,0.41),rng.randf_range(-0.32,0.38))
    for j in corners:
        var ang := phase+TAU*(j+rng.randf_range(-0.27,0.27))/corners
        var v := Vector3(cos(ang),0,sin(ang))
        var shoulder := v*rng.randf_range(0.81,1.08)
        shoulder.y = rng.randf_range(-0.19,0.047)
        crust.append(shoulder)
        var bend := v*rng.randf_range(0.82,1.16)
        bend.y = rng.randf_range(-0.59,-0.28)
        knuckle.append(bend)
        var foot := drift+v*rng.randf_range(0.49,0.99)
        foot.y = rng.randf_range(-0.96,-0.61)+0.46*slope.dot(Vector2(foot.x,foot.z))
        sole.append(foot)
    var div := 7
    var samples := corners*div
    var rim := PackedVector3Array()
    var bulge := PackedVector3Array()
    var bottom := PackedVector3Array()
    for i in samples:
        var j := floori(float(i)/div)
        var t := float(i%div)/div
        rim.append(crust[j-1].lerp(crust[j],t))
        bulge.append(knuckle[j-1].lerp(knuckle[j],t))
        bottom.append(sole[j-1].lerp(sole[j],t))
    var row := PackedVector3Array()
    row.resize(samples)
    row.fill(_relief(Vector3.ZERO,0,0))
    for k in range(1,16):
        var t := k/15.0
        var next := PackedVector3Array()
        for p in rim:
            var q := Vector3(p.x*t,p.y*t*t*t,p.z*t)
            next.append(_relief(q,0.0,t*t))
        _bridge(row,next,Color(1.0,0.18,t,1))
        row = next
    lip = row
    top_count = rock.positions.size()
    for k in range(1,13):
        var t := k/12.0
        var next := PackedVector3Array()
        for i in samples:
            var p := rim[i].lerp(bulge[i],t*2) if k<=6 else bulge[i].lerp(bottom[i],t*2-1)
            next.append(_relief(p,t,1.0))
        _bridge(row,next,Color(1.0-smoothstep(0.08,0.37,t),0.52,t,1))
        row = next
    # Three broad intersecting planes break the underside off at an angle.
    for k in range(11,-1,-1):
        var t := k/12.0
        var next := PackedVector3Array()
        for b in bottom:
            var p := drift.lerp(b,t)
            var xy := Vector2(p.x,p.z)
            var y := maxf(-1.32+0.78*xy.x,-1.23-0.71*xy.x+0.16*xy.y)
            y = maxf(y,-1.31+0.73*xy.y)
            p.y = lerpf(y+slope.dot(xy)*0.46,b.y,smoothstep(0.71,1,t))
            next.append(_relief(p,1.0,t*t))
        _bridge(row,next,Color(0,0.94,t,1))
        row = next

func finish(root: Node3D, mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("heart",stone)
    mat.set_shader_parameter("crust",patina)
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("shear",shear)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("sand",SAND)
    mat.set_shader_parameter("rift",FAULT)
    mat.set_shader_parameter("grain",GRAIN)
    var pads := pockets.duplicate()
    pads.resize(14)
    mat.set_shader_parameter("pads",pads)
    rock.finish(root,"Ironstone",mat,"base")
    root.set_meta("rock_mineral",STONE[tone])
