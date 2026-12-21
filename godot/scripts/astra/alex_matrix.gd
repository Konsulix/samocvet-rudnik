## A chunk separated by a handful of intersecting faults. There is no
## flat mounting surface. The two sides of the break share a folded seam.
extends RefCounted

const Poly := preload("res://scripts/astra/alex_poly.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const RES := 112
const SETS := ["Gneiss","Albite","Bronzite"]

var frame: Basis
var size: Vector3
var phase: float
var slope: float
var skew: Vector3
var palette: int
var rng := RandomNumberGenerator.new()
var grain := FastNoiseLite.new()
var shell := Poly.new()
var rock := Batch.new()
var heights := PackedByteArray()
var high_faces := PackedInt32Array()
var chips := Batch.new()
var cleavage: Vector3
var host: ShaderMaterial

func _init(seed_v: int, rotation: Basis, spans: Vector3) -> void:
    frame = rotation
    size = spans
    size.y *= 1.23
    rng.seed = seed_v ^ 0x710e8c35
    var style := rng.randf()
    palette = 0 if style<0.39 else (1 if style<0.72 else 2)
    phase = _f(0.0,6.283)
    slope = _f(-0.31,0.31)
    skew = Vector3(_f(-0.32,0.32),0,_f(-0.21,0.21))
    grain.seed = rng.randi_range(-10000000,10000000)
    grain.frequency = _f(2.6,3.8)
    grain.fractal_octaves = 5
    grain.fractal_gain = 0.60
    _break()
    _raster()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _break() -> void:
    var count := rng.randi_range(7,11)
    for i in count:
        var a := TAU*(i+_f(-0.225,0.225))/count+phase
        var n := Vector3(cos(a),_f(-0.21,0.14),sin(a))
        shell.cut(n,_f(0.83,1.05)+n.y)
    # Large diagonal shears take bites from the sole. A separate set
    # clips the top edges into irregular weathered shoulders.
    for i in 6:
        var a := phase*1.72+(i+_f(-0.34,0.29))*TAU/6.0
        shell.cut(Vector3(cos(a),_f(-1.12,-0.42),sin(a)).normalized(),_f(0.824,1.047))
    for i in 5:
        var a := phase*0.68+(i+_f(-0.28,0.31))*TAU/5.0
        shell.cut(Vector3(cos(a),_f(0.26,0.71),sin(a)).normalized(),_f(1.042,1.215))
    var bottom := Vector3(_f(-0.62,0.63),-1.0,_f(-0.42,0.49))
    shell.cut(bottom,_f(0.69,0.93))
    shell.cut(Vector3(-bottom.x,-1.0,_f(-0.72,0.19)),_f(0.64,1.04))
    for i in shell.faces.size():
        var poly := shell.faces[i]
        if poly.size()<3:
            continue
        var n := shell.planes[i].normal
        var bias := 0.0 if n.y>0.88 else (_f(0.46,1.0) if n.y<0.05 else _f(0.09,0.84))
        cleavage = frame*Vector3(n.x/size.x,2.0*n.y/size.y,n.z/size.z).normalized()
        var mid := Poly.mean(poly)
        for j in poly.size():
            _triangle(mid,poly[j-1],poly[j],bias,n.y>0.84)

func _warp(q: Vector3) -> Vector3:
    var depth := (1.0-q.y)*0.5
    var p := Vector3(q.x,-depth,q.z)*size
    # Keep the displacement continuous and shallow relative to the width
    # of each band. Otherwise folds turn the top inside out along the rim.
    var coarse := grain.get_noise_3dv(p*Vector3(0.58,1.0,0.69))
    var fleck := grain.get_noise_3dv(p*2.35)
    var fold := p.y+slope*p.x+0.12*p.z+0.059*sin(4.5*p.x+2.6*p.z+phase)
    var lip := sin(35.0*fold+coarse*2.0)+0.41*sin(fold*19.0+phase)
    var split := smoothstep(-0.51,-0.15,coarse)
    var relief := 0.036*coarse+0.023*fleck+0.018*tanh(1.7*lip)
    relief += (split-1.0)*(0.018+0.046*depth)
    p += Vector3(q.x,0,q.z)*relief
    p += depth*skew
    p.y += 0.069*grain.get_noise_2d(p.x,p.z)+0.025*fleck+0.047*sin(p.x*3.1-p.z*2.4+phase)
    p.y -= 0.052*(q.x*q.x+0.68*q.z*q.z)
    p.y -= depth*(0.059*coarse+0.018*absf(lip)+0.025*fleck)
    return frame*p

func _triangle(a: Vector3,b: Vector3,c: Vector3,bias: float,top: bool) -> void:
    const STEPS := 13
    var prev := PackedVector3Array([_warp(a)])
    for i in range(1,STEPS+1):
        var ring := PackedVector3Array()
        for j in range(i+1):
            ring.append(_warp((a*(STEPS-i)+b*(i-j)+c*j)/float(STEPS)))
            if j>0:
                _face(prev[j-1],ring[j-1],ring[j],bias,top)
                if j<i:
                    _face(prev[j-1],ring[j],prev[j],bias,top)
        prev = ring

func _face(a: Vector3,b: Vector3,c: Vector3,bias: float,top: bool) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-17:
        return
    if top and n.dot(frame.y)>0.0:
        high_faces.append(rock.positions.size())
    var face := n.normalized().lerp(cleavage,0.42+0.20*bias).normalized()
    var color := Color(bias,rng.randf_range(0.33,0.67),0.0)
    rock.vertex(a,face,color)
    rock.vertex(c,face,color)
    rock.vertex(b,face,color)

# Highest surface along every bed normal. Zero marks empty space. Worker
# code and the refracted view use the same height data, without readback.
func _raster() -> void:
    heights.resize(RES*RES)
    var inv := frame.transposed()
    var to_pixel := Vector3(RES/(2.52*size.x),255.0,RES/(2.52*size.z))
    var shift := Vector3(0.5*(RES-1),184.0,0.5*(RES-1))
    var v := rock.positions
    for i in range(0,v.size(),3):
        if rock.normals[i].dot(frame.y)<=0.005:
            continue
        var a := (inv*v[i])*to_pixel+shift
        var b := (inv*v[i+1])*to_pixel+shift
        var c := (inv*v[i+2])*to_pixel+shift
        var start := a.min(b).min(c).ceil()
        var stop := a.max(b).max(c).floor()
        b -= a
        c -= a
        var det := b.x*c.z-b.z*c.x
        if absf(det)<0.00001:
            continue
        for z in range(maxi(int(start.z),0),mini(int(stop.z)+1,RES)):
            for x in range(maxi(int(start.x),0),mini(int(stop.x)+1,RES)):
                var u := ((x-a.x)*c.z-(z-a.z)*c.x)/det
                var w := ((z-a.z)*b.x-(x-a.x)*b.z)/det
                if u>=-0.0001 and w>=-0.0001 and u+w<=1.0001:
                    var index := z*RES+x
                    heights[index] = clampi(roundi(a.y+b.y*u+c.y*w),maxi(1,heights[index]),255)

func elevation(x: float,z: float) -> float:
    var i := clampi(floori(RES*(0.5+x/(size.x*2.52))),0,RES-1)
    var j := clampi(floori(RES*(0.5+z/(size.z*2.52))),0,RES-1)
    return (heights[j*RES+i]-184.0)/255.0

func point(x: float,z: float) -> Vector3:
    return frame*Vector3(x,elevation(x,z),z)

# A flake is thinner than a texel. Seat it at the exact XZ used by the
# rasterizer, half a height step down to include the rounding interval.
func contact(x: float,z: float) -> Vector3:
    var i := clampi(floori(RES*(0.5+x/(size.x*2.52))),0,RES-1)
    var j := clampi(floori(RES*(0.5+z/(size.z*2.52))),0,RES-1)
    var ground := (heights[j*RES+i]-184.5)/255.0
    return frame*Vector3(((i+0.5)/RES-0.5)*2.52*size.x,ground,((j+0.5)/RES-0.5)*2.52*size.z)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("crop",Vector4(size.x,size.z,phase,slope))
    mat.set_shader_parameter("palette",palette)
    mat.set_shader_parameter("ore",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("vein",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))

func finish(root: Node3D, glass: ShaderMaterial, centres: PackedVector4Array,
        spins: PackedVector4Array, sizes: PackedVector4Array) -> void:
    bind(glass)
    var img := Image.create_from_data(RES,RES,false,Image.FORMAT_R8,heights)
    glass.set_shader_parameter("topography",ImageTexture.create_from_image(img))
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/alex_matrix.gdshader")
    host = mat
    bind(mat)
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("centres",centres)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("sizes",sizes)
    rock.finish(root,"Wallrock",mat,"base")
    chips.finish(root,"Cleavage",mat,"mica")
    root.set_meta("matrix",SETS[palette])
    root.set_meta("rock_mineral",SETS[palette].to_lower())
