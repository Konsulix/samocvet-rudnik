## A broken seam in three kinds of sediment. Every block shares the
## bedding dip and the same continuous displacement field across its cuts.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Blade := preload("res://scripts/astra/selenite_blade.gd")
const NAMES := ["Ferruginous marl","Blue mudstone","Rose limestone"]
# Approximate diffuse reflectances of a new joint, then its oxidised rind.
const CORE := [Color("907359"),Color("5c717a"),Color("97796f")]
const RIND := [Color("493124"),Color("393642"),Color("613b39")]
const STONE := "res://assets/textures/rock_face_03/rock_face_03_"
const SIDE := 112
const FIELD := Vector2(3.2,2.4)
var rock := Batch.new()
var rng := RandomNumberGenerator.new()
var grain := FastNoiseLite.new()
var span: Vector2
var deep: float
var slope: float
var seam: float
var shift: float
var variety: int
var strike: Basis
var fracture: Plane
var slip: Vector3
var heights := PackedFloat32Array()
var surface: ImageTexture
var sulfur := Vector4.ZERO

func _init(sd: int, size: Vector2) -> void:
    rng.seed = sd ^ 0x281EF
    variety = rng.randi_range(0,2)
    span = size*Vector2(roll(0.86,0.99),roll(0.97,1.14))
    deep = roll(0.22,0.309)
    slope = roll(-0.15,0.15)
    seam = roll(-0.25,0.25)
    shift = rng.randf()*7.8
    strike = Basis(Vector3.BACK,slope)*Basis(Vector3.RIGHT,seam)
    grain.seed = int(rng.randi() & 0x7fffffff)
    grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    grain.frequency = 4.9
    grain.fractal_type = FastNoiseLite.FRACTAL_FBM
    grain.fractal_octaves = 4
    grain.fractal_lacunarity = 2.43
    grain.fractal_gain = 0.53
    var joint_rng := RandomNumberGenerator.new()
    joint_rng.seed = sd ^ 0x37A802
    var normal := Vector3(1.0,joint_rng.randf_range(-0.74,0.78),joint_rng.randf_range(-0.74,0.79))
    fracture = Plane(normal.normalized(),joint_rng.randf_range(-0.43,0.41))
    var throw_size := joint_rng.randf_range(0.038,0.092)
    if joint_rng.randf()<0.5: throw_size *= -1.0
    slip = Vector3.UP.slide(fracture.normal)*throw_size

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func build() -> void:
    # Main slab keeps the entire underbelly connected even where two
    # joints open at the upper surface.
    var pivot := Vector3(0.0,0.041-deep,0.0)
    block(pivot,Vector3(span.x,deep,span.y),strike,3,0.04)
    var count := rng.randi_range(3,5)
    var start := -0.91
    for i in count:
        var w := ((0.91-start)/(count-i))*(1.0 if i==count-1 else roll(0.68,1.36))
        var x := start+w*0.5
        var size := Vector3(w*0.65*span.x,deep*roll(0.45,0.90),roll(0.53,0.81)*span.y)
        var p := Vector3(x*span.x,roll(0.049,0.135)-size.y,roll(0.12,0.48)*span.y)
        var rot := strike*Basis(Vector3.UP,roll(-0.43,0.41))*Basis(Vector3.BACK,roll(-0.33,0.33))
        block(strike*p,size,rot,2,0.13)
        start += w
    # Smaller splittings lie along one of the main fracture families.
    var far := 1.0 if rng.randf()<0.5 else -1.0
    var joint := Basis(Vector3.UP,roll(-0.54,0.54))*Basis(Vector3.BACK,roll(-0.54,0.48))
    heights.resize(SIDE*SIDE)
    heights.fill(-1.0)
    scan(0)
    var first := rock.positions.size()
    for i in rng.randi_range(6,11):
        var a := roll(0.0,TAU)
        var r := roll(0.11,0.295)
        var p := seat(cos(a)*0.81,sin(a)*0.84)
        p.y -= r*roll(0.14,0.32)
        var size := Vector3(r*roll(0.71,1.24),r*roll(0.24,0.84),r*roll(0.56,0.91))
        block(p,size,strike*joint*Basis(Vector3.UP,roll(-0.28,0.31)),1,0.08)
    scan(first)
    first = rock.positions.size()
    for i in rng.randi_range(11,24):
        var r := roll(0.017,0.074)
        var p := seat(roll(-0.57,0.74)*far,roll(0.27,0.81))
        p.y -= r*0.26
        var size := Vector3(1.0,roll(0.41,0.93),roll(0.41,0.99))*r
        block(p,size,strike*joint*Basis(Vector3.UP,roll(-0.75,0.74)),0,0.14)
    scan(first)
    var image := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,heights.to_byte_array())
    image.convert(Image.FORMAT_RH)
    surface = ImageTexture.create_from_image(image)

func sample_cell(p: Vector3) -> Vector2:
    return (Vector2(p.x,p.z)/FIELD+Vector2(0.5,0.5))*SIDE-Vector2(0.5,0.5)

# Orthographic z-buffer in stone space. Also used for the contact shadows
# and to stop a ray which enters the rock through a submerged blade.
func scan(first: int) -> void:
    var points := rock.positions
    for i in range(first,points.size(),3):
        if rock.normals[i].y < -0.12: continue
        var a := sample_cell(points[i])
        var b := sample_cell(points[i+1])
        var c := sample_cell(points[i+2])
        var left := maxi(0,ceili(minf(minf(a.x,b.x),c.x)))
        var right := mini(SIDE-1,floori(maxf(maxf(a.x,b.x),c.x)))
        if left>right: continue
        var bottom := maxi(0,ceili(minf(minf(a.y,b.y),c.y)))
        var top := mini(SIDE-1,floori(maxf(maxf(a.y,b.y),c.y)))
        if bottom>top: continue
        var e := b-a
        var f := c-a
        var area := e.cross(f)
        if absf(area)<0.00001: continue
        e /= area
        f /= area
        var y := points[i].y
        var dy := points[i+1].y-y
        var ey := points[i+2].y-y
        for row in range(bottom,top+1):
            var pos := row*SIDE+left
            for col in range(left,right+1):
                var q := Vector2(col,row)-a
                var u := q.cross(f)
                var v := e.cross(q)
                if u>=0.0 and v>=0.0 and u+v<=1.0:
                    heights[pos] = maxf(heights[pos],y+u*dy+v*ey)
                pos += 1

func seat(x: float,z: float) -> Vector3:
    var q := Vector2(x,z)*span
    for step in 8:
        var cell := (q/FIELD+Vector2(0.5,0.5))*SIDE
        var i := clampi(floori(cell.x),0,SIDE-1)
        var j := clampi(floori(cell.y),0,SIDE-1)
        var y := heights[i+j*SIDE]
        if y > -0.24:
            var point := ((Vector2(i,j)+Vector2(0.5,0.5))/SIDE-Vector2(0.5,0.5))*FIELD
            return Vector3(point.x,y,point.y)
        q *= 0.83
    return Vector3.ZERO

# Map each vertex independently of its face. Thus a roughened fresh break
# still meets its adjacent weathered face without a light leak.
func warp(p: Vector3, center: Vector3, amount: float) -> Vector3:
    var g := grain.get_noise_3dv(p*Vector3(1.0,1.68,1.0))
    var point := p+(p-center).normalized()*(g*amount)
    if heights.is_empty():
        # One oblique fault runs through the old rock. The smaller
        # deposited fragments rest on the displaced surfaces already.
        point += slip*(smoothstep(-0.043,0.043,fracture.distance_to(point))-0.5)
    return point

func block(center: Vector3, size: Vector3, rot: Basis, steps: int, fresh: float) -> void:
    var planes: Array[Plane] = []
    var cap := Vector3(roll(-0.14,0.16),1.0,roll(-0.13,0.16)).normalized()
    planes.append(Plane(cap,1.0))
    planes.append(Plane(Vector3(roll(-0.45,0.42),-1.0,roll(-0.39,0.38)).normalized(),1.0))
    for s in [-1.0,1.0]:
        planes.append(Plane(Vector3(s,0,0),1.04))
        planes.append(Plane(Vector3(0,0,s),1.07))
    var sides := rng.randi_range(5,8)
    var phase := roll(0.0,TAU)
    for i in sides:
        var a := phase+TAU*(i+roll(-0.18,0.18))/sides
        var n := Vector3(cos(a),roll(-0.37,0.24),sin(a)).normalized()
        planes.append(Plane(n,roll(0.81,1.03)))
        var break_n := (n+Vector3.DOWN*roll(0.49,1.56)).normalized()
        planes.append(Plane(break_n,roll(0.75,1.09)))
        if rng.randf()<0.63:
            var top := (n+Vector3.UP*roll(0.57,1.65)).normalized()
            planes.append(Plane(top,roll(0.87,1.14)))
    if steps==3:
        var edge := 1.0 if slip.y>0.0 else -1.0
        planes.append(Plane(Vector3(0.79*edge,-1.0,0.53).normalized(),0.74))
        planes.append(Plane(Vector3(-0.39*edge,-0.97,-0.56).normalized(),0.79))
    var drift := minf(0.079,size.y*0.36)
    var level := roll(0.26,0.85)
    for k in planes.size():
        var poly := Blade.facet(planes,k,3.8)
        if poly.size()<3: continue
        var n := (rot*(planes[k].normal/size)).normalized()
        var age := clampf(0.65*level+roll(-0.18,0.37)+0.17*n.y-fresh,0.05,1.0)
        var color := Color(age,roll(0.28,0.73),level)
        var face_center := Vector3.ZERO
        for j in poly.size():
            poly[j] = center+rot*(poly[j]*size)
            face_center += poly[j]
        face_center /= poly.size()
        var m := warp(face_center,center,drift)
        var a := poly[-1]
        var wa := warp(a,center,drift)
        for b in poly:
            var wb := warp(b,center,drift)
            patch(a,b,face_center,wa,wb,m,center,drift,steps,n,color)
            a=b
            wa=wb

func patch(a: Vector3,b: Vector3,c: Vector3,wa: Vector3,wb: Vector3,wc: Vector3,
        center: Vector3, amount: float, steps: int, n: Vector3, color: Color) -> void:
    if steps==0:
        var face := (wb-wa).cross(wc-wa)
        if face.length_squared()<1e-16: return
        face = face.normalized()
        if face.dot(n)<0.0: face = -face
        var normal := (face*0.65+n*0.35).normalized()
        rock.vertex(wa,normal,color)
        rock.vertex(wc,normal,color)
        rock.vertex(wb,normal,color)
        return
    var ab := (a+b)*0.5
    var bc := (b+c)*0.5
    var ca := (c+a)*0.5
    var u := warp(ab,center,amount)
    var v := warp(bc,center,amount)
    var w := warp(ca,center,amount)
    patch(a,ab,ca,wa,u,w,center,amount,steps-1,n,color)
    patch(ab,b,bc,u,wb,v,center,amount,steps-1,n,color)
    patch(ca,bc,c,w,v,wc,center,amount,steps-1,n,color)
    patch(ab,bc,ca,u,v,w,center,amount,steps-1,n,color)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone",load(STONE+"diff_1k.jpg"))
    mat.set_shader_parameter("terrain",surface)
    mat.set_shader_parameter("bed",Vector4(span.x,span.y,slope,seam))
    mat.set_shader_parameter("shift",shift)
    var a: Color = CORE[variety].srgb_to_linear()
    var b: Color = RIND[variety].srgb_to_linear()
    mat.set_shader_parameter("core",Vector3(a.r,a.g,a.b))
    mat.set_shader_parameter("crust",Vector3(b.r,b.g,b.b))

func finish(parent: Node3D, blades: Array[Blade]) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/selenite_bed.gdshader")
    bind(mat)
    mat.set_shader_parameter("sulfur",sulfur)
    var f := fracture.normal
    mat.set_shader_parameter("fault",Vector4(f.x,f.y,f.z,fracture.d))
    mat.set_shader_parameter("throw_size",slip.y)
    mat.set_shader_parameter("relief",load(STONE+"nor_gl_1k.jpg"))
    var shadow := PackedVector4Array()
    var depth := PackedVector2Array()
    var n := mini(12,blades.size())
    for i in 12:
        var b := blades[i] if i<n else blades[0]
        var p := b.foot+b.frame.y*((0.048-b.foot.y)/maxf(0.5,b.frame.y.y))
        var x := Vector2(b.frame.x.x,b.frame.x.z).normalized()
        shadow.append(Vector4(p.x,p.z,x.x,x.y))
        depth.append(Vector2(b.radius,(b.depth+0.12)*b.radius))
    mat.set_shader_parameter("joints",shadow)
    mat.set_shader_parameter("widths",depth)
    mat.set_shader_parameter("number",n)
    rock.finish(parent,"Marl",mat,"base")
    parent.set_meta("rock_mineral",NAMES[variety])
