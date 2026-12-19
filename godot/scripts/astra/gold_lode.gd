## A cut through an ore body. All planting coordinates are in the original
## bed, so changing the outline never walks the deposit across the stone.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const RAYS := 112
const TOP := 20
const WALL := 17
const TOE := 14
const RES := 160
const SCALE := 24.0

var rock := Batch.new()
var rng := RandomNumberGenerator.new()
var folds := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var frame: Basis
var width: float
var depth: float
var height: float
var kind: int
var phase: float
var fault: float
var drift: Vector2
var joint: Vector2
var planes := PackedVector4Array()
var offset := Vector2.ZERO
var rim := PackedVector3Array()
var top_end := 0
var skin := TriangleMesh.new()
var footmarks := PackedVector4Array()
var reef: bool

func _init(seed_v: int, attitude: Basis, size: Vector3, palette: int, is_reef: bool) -> void:
    rng.seed = seed_v ^ 0x7dca1781
    frame = attitude
    width = size.x
    height = size.y
    depth = size.z
    kind = palette
    reef = is_reef
    phase = _f(0.0,TAU)
    fault = _f(-0.26,0.26)
    folds.seed = rng.randi()
    folds.frequency = _f(2.4,3.8)
    folds.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.frequency = _f(10.0,16.0)
    grit.fractal_octaves = 3
    var count := rng.randi_range(7,12)
    var bearing := _f(0.0,TAU)
    joint = Vector2.from_angle(bearing)
    drift = Vector2(_f(-0.32,0.32),_f(-0.18,0.18))
    offset = Vector2(_f(-0.13,0.13),_f(-0.10,0.10))
    for i in count:
        var angle := bearing + (i+_f(-0.26,0.26))*TAU/count
        var n := Vector2.from_angle(angle)
        planes.append(Vector4(n.x,n.y,_f(0.81,1.01),_f(-0.22,0.48)))
    _break_block()
    skin.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock.positions)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

# Intersection of a sheaf of inclined fractures with the ray from the
# middle of the block. The toe is independently sheared and split.
func _radius(d: Vector2,t: float) -> float:
    var r := 1.12
    for plane in planes:
        var dot_n := d.x*plane.x+d.y*plane.y
        var edge := plane.z-t*plane.w
        if dot_n*r>edge:
            r = edge/dot_n
    var toe := maxf(0.0,t-0.64)
    return r-0.39*toe-0.65*toe*toe

func _h(x: float,z: float) -> float:
    var vein := z-fault*x
    var ledge := 0.051*sin(3.21*x+1.80*z+phase) - 0.049*absf(vein)
    ledge += 0.077*maxf(0.0,1.0-absf(vein)*3.9)
    return ledge+0.125*folds.get_noise_2d(x,z)+0.032*grit.get_noise_2d(x,z)

func _base(p: Vector2) -> float:
    var q := (p-offset-drift)/Vector2(width,depth)
    var face := q.dot(joint)
    var cross_cut := q.dot(joint.orthogonal())
    var h := -height*(1.09+0.22*face)
    h += 0.32*maxf(0.0,absf(face)-0.30) + 0.21*maxf(0.0,cross_cut-0.22)
    h -= 0.106*maxf(0.0,1.0-absf(5.4*face+1.7*cross_cut+0.9))
    return minf(-0.23,h+0.099*folds.get_noise_2d(p.x-1.36,p.y)+0.051*grit.get_noise_2d(p.x,p.y))

func _point(j: int, row: int) -> Vector3:
    var wall := row>TOP and row<TOP+WALL
    var turn := (j+_f(-0.28,0.28))*TAU/RAYS
    var d := Vector2.from_angle(turn)
    var t := clampf((row-TOP+(_f(-0.23,0.23) if wall else 0.0))/WALL,0,1)
    var r := 1.0
    if row<TOP:
        r = (row+_f(-0.27,0.27))/TOP
    elif row>TOP+WALL:
        r = (TOP+WALL+TOE-row+_f(-0.31,0.31))/TOE
    var edge := d*_radius(d,t)
    var q := (edge*Vector2(width,depth)+offset)*r + drift*t
    var lip := smoothstep(0.66,1.0,r)
    var noisy := folds.get_noise_3d(q.x,q.y,t*height)
    var chips := grit.get_noise_3d(q.x,q.y,t*height)
    var undercut := t-0.48+0.18*joint.dot(q)+0.13*noisy
    var notch := maxf(0.0,1.0-absf(undercut)*10.0)
    var side := 0.068*noisy+0.024*chips+0.039*sin(PI*t)
    side -= (0.057+0.052*chips)*notch
    side -= 0.17*pow(maxf(0.0,d.dot(joint)),8.0)*sin(2.8*t+0.4)
    q += d*lip*side
    var h := lerpf(_h(q.x,q.y)-lip*lip*(0.092+0.083*noisy),_base(q),t)
    h += _f(-0.005,0.005) + 0.021*chips*lip
    return frame*Vector3(q.x,h,q.y)

func _tri(a: Vector3,b: Vector3,c: Vector3,tone: Color) -> void:
    rock.triangle(a,b,c,(b-a).cross(c-a),tone)

func _break_block() -> void:
    var prev := PackedVector3Array()
    prev.resize(RAYS)
    prev.fill(frame*Vector3(0,_h(0,0),0))
    var center := frame*Vector3(drift.x,_base(drift),drift.y)
    for row in range(1,TOP+WALL+TOE+1):
        var ring := PackedVector3Array()
        for j in RAYS:
            ring.append(center if row==TOP+WALL+TOE else _point(j,row))
        var ex := smoothstep(TOP-3,TOP+4,row)*(1.0-smoothstep(TOP+WALL-2,TOP+WALL+3,row))
        for j in RAYS:
            var tone := Color(_f(0.38,0.64),ex,_f(0.0,1.0))
            if rng.randf()<0.5:
                _tri(prev[j-1],prev[j],ring[j],tone)
                _tri(ring[j],ring[j-1],prev[j-1],tone)
            else:
                _tri(prev[j-1],prev[j],ring[j-1],tone)
                _tri(ring[j],ring[j-1],prev[j],tone)
        prev = ring
        if row==TOP:
            rim = ring
            top_end = rock.positions.size()

# Project the actual triangles, including chipped edges. The outermost
# splashes sometimes overshoot the broken outline. Walk them back in.
func point(x: float,z: float) -> Vector3:
    var p := Vector3(x,0,z)
    for i in 12:
        var ray := frame*p*SCALE
        var hit := skin.intersect_segment(ray+frame.y*32.0,ray-frame.y*32.0)
        if not hit.is_empty():
            return hit.position/SCALE
        p *= 0.88
    return frame*Vector3(0,_h(0,0),0)

func shade(pos: Vector3, radius: float, opacity := 1.0) -> void:
    var p := frame.transposed()*pos
    var d := maxf(0.0,p.y-_h(p.x,p.z)-radius)
    if d>radius*3.1+0.13:
        return
    var strength := opacity*radius/(radius+1.71*d)
    footmarks.append(Vector4(p.x+0.17*d,p.z-0.08*d,maxf(0.014,radius)+0.47*d,strength))

# A worker-side contact map. Keeping it in bed coordinates makes the
# shadows follow the piece in the hand, even on steep quartz reefs.
func _shadows() -> ImageTexture:
    var data := PackedByteArray()
    data.resize(RES*RES)
    var k := RES/(2.65*width)
    for disk in footmarks:
        var x0 := disk.x*k+(RES-1)*0.5
        var z0 := disk.y*k+(RES-1)*0.5
        var rad := maxf(1.34,disk.z*k*1.72)
        var s := 1.0/(rad*rad)
        for z in range(maxi(0,ceili(z0-rad)),mini(RES,floori(z0+rad)+1)):
            for x in range(maxi(0,ceili(x0-rad)),mini(RES,floori(x0+rad)+1)):
                var r2 := ((x-x0)*(x-x0)+(z-z0)*(z-z0))*s
                var shade_v := 1.0-smoothstep(0.12,1.0,r2)
                var idx := z*RES+x
                data[idx] = clampi(roundi(255.0*disk.w*shade_v),data[idx],255)
    var pic := Image.create_from_data(RES,RES,false,Image.FORMAT_R8,data)
    pic.generate_mipmaps()
    return ImageTexture.create_from_image(pic)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/gold_lode.gdshader")
    mat.set_shader_parameter("stone",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("joints",load("res://assets/textures/marble_rock_03/marble_rock_03_diff_1k.jpg"))
    mat.set_shader_parameter("fields",load("res://assets/astra/gold_etch.png"))
    mat.set_shader_parameter("contact",_shadows())
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("rock",kind)
    mat.set_shader_parameter("bed",Vector4(width,height,fault,1.0 if reef else 0.0))
    rock.finish(parent,"Lode",mat,"base")
