## A faulted piece of limestone or an opened concretion. Parameter q
## runs over the same irregular disk for planting and for tessellation.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const FRESH := [Color("c9bda4"),Color("b09074"),Color("aaa7a4")]
const RIND := [Color("7d6346"),Color("714b37"),Color("575054")]
const STYLE := ["Marl","Ochre","Ash"]
const SCAN := "res://assets/textures/rock_face_03/rock_face_03_"
const N := 104
const ROWS := 30
const WALL := 12

var frame: Basis
var span: Vector2
var roots := 1.0
var lip_scale := 1.0
var deep: float
var hollow: bool
var stone: int
var shift: float
var slope: Vector2
var bite: Vector2
var planes := PackedVector3Array()
var flaws := FastNoiseLite.new()
var joints := FastNoiseLite.new()
var grain := FastNoiseLite.new()
const BUCKET_SCALE := 3.25
var contacts := {}
var faults := PackedVector4Array()
var fault_axis: Vector3
var split_axis: Vector3

func _init(rng: RandomNumberGenerator, shape: Vector3, axes: Basis, geode: bool, palette: int) -> void:
    span = Vector2(shape.x,shape.z)
    deep = shape.y*(1.0 if geode else 1.21)
    frame = axes
    hollow = geode
    stone = palette
    shift = rng.randf_range(0.0,12.0)
    slope = Vector2(rng.randf_range(-0.27,0.27),rng.randf_range(-0.24,0.24))
    bite = Vector2.from_angle(shift)*rng.randf_range(0.18,0.32)
    var count := rng.randi_range(7,11)
    for i in count:
        var a := shift+TAU*(i+rng.randf_range(-0.21,0.21))/count
        planes.append(Vector3(cos(a),sin(a),rng.randf_range(0.74,1.08)))
    flaws.seed = rng.randi()
    flaws.frequency = 1.84
    flaws.fractal_octaves = 3
    flaws.fractal_gain = 0.54
    grain.seed = rng.randi()
    grain.frequency = 7.3
    grain.fractal_octaves = 3
    joints.seed = rng.randi()
    joints.frequency = 2.71
    joints.noise_type = FastNoiseLite.TYPE_CELLULAR
    joints.fractal_type = FastNoiseLite.FRACTAL_NONE
    joints.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
    fault_axis = Vector3(sin(shift),0.38,cos(shift)).normalized()
    split_axis = Vector3(-fault_axis.z,0.71,fault_axis.x).normalized()
    for n in [fault_axis,split_axis]:
        var v: Vector3 = frame*n
        faults.append(Vector4(v.x,v.y,v.z,0.16*n.x+0.22*n.z))

func _radius(axis: Vector2) -> float:
    var r := 1.26
    for plane in planes:
        r = minf(r,plane.z/maxf(0.1,axis.x*plane.x+axis.y*plane.y))
    return r+0.028*flaws.get_noise_2dv(axis*1.45)

func _split(p: Vector3) -> float:
    return 1.0-smoothstep(0.0,0.112,1.0+joints.get_noise_3dv(p))

func _relief(q: Vector2, axis: Vector2, radius: float, wall: float, under: bool) -> Vector3:
    var r := q.length()
    var uv := q*radius
    var u := uv*span
    var seam := uv.dot(bite)
    var floor_noise := flaws.get_noise_2dv(u)
    var top := 0.15*seam+0.061*floor_noise
    var base := deep*(-1.0+uv.dot(slope))
    var drop := 1.0 if under else wall
    var ledge: float
    var shrink: float
    if hollow:
        # The nodule is broken open off axis. Even on the thin side
        # of the bowl leave enough shell behind the roots of the druse.
        top += 0.57*seam+0.084*flaws.get_noise_2dv(u*0.68)
        var lip := lip_scale*(0.875+0.048*floor_noise+0.061*seam)
        top -= 0.69*deep*sqrt(maxf(0,1.0-(r*r)/(lip*lip)))
        base = deep*(-1.10+0.55*r*r)+seam*0.51
        shrink = 0.055*drop
        ledge = 0.089*sin(PI*wall) if not under else 0.0
    else:
        # Separate, oblique breaks in each direction. The rear and bottom
        # cuts continue across the underside, leaving the heel off centre.
        var q1 := uv.x*fault_axis.x+uv.y*fault_axis.z
        var q2 := uv.x*split_axis.x+uv.y*split_axis.z
        top += deep*minf(0.0,minf(0.38-0.65*absf(q1+0.15),0.43-0.66*absf(q2-0.16)))
        base = maxf(base,deep*(-1.03+0.63*q1-seam*0.42))
        base = maxf(base,deep*(-1.23-0.71*q1+0.45*q2))
        base = maxf(base,deep*(-1.19-0.68*q2-0.09*q1))
        base = maxf(base,deep*(-1.24+0.87*q2))
        shrink = (0.17+0.34*seam+q2*0.12)*drop
        var edge := clampf(0.33+0.31*q1-0.23*q2,0.12,0.81)
        ledge = minf(wall/edge,(1.0-wall)/(1.0-edge))*(0.075+0.049*q1) if not under else 0.0
    base = minf(top-0.31*deep,base)
    u = u*(1.0-shrink+ledge)+span*bite*0.29*drop
    var p := Vector3(u.x,lerpf(top,base,drop),u.y)
    var crack := _split(p)
    var rough := flaws.get_noise_3dv(p)
    var fine := grain.get_noise_3dv(p)
    var ridge := p-Vector3(0.16,0,0.22)
    var f1 := fault_axis.dot(ridge)+0.029*rough
    var f2 := split_axis.dot(ridge)+0.037*fine-0.058*rough
    var scar := (1.0-smoothstep(0.0,0.054,absf(f2)))*smoothstep(-0.19,0.37,rough)
    var fault := maxf(1.0-smoothstep(0.0,0.078,absf(f1)),scar)
    var chipped := smoothstep(-0.15,0.51,rough+0.37*fine)
    var offset := 0.047*rough+fine*(0.013+0.024*chipped)
    offset -= (0.009+0.027*chipped)*crack+(0.063+0.021*fine)*fault
    var dr := (offset+0.015*floor_noise)*smoothstep(0.77,1.0,r)
    var dy := offset*(1.0-1.82*drop)
    dy += 0.024*smoothstep(-0.045,0.03,f2)*smoothstep(-0.29,0.31,rough)
    return p+Vector3(axis.x*dr,dy,axis.y*dr)

func _plant_vertex(i: int, j: int) -> Vector3:
    var axis := Vector2.from_angle(TAU*(i%N)/N)
    var wall := maxf(0.0,float(j-ROWS)/WALL)
    return _relief(axis*minf(1.0,float(j)/ROWS),axis,_radius(axis),wall,false)

# Interpolate precisely on one of the shell triangles. On the steep front
# lip a continuous query alone could leave the smallest grains floating.
func surface(q: Vector2) -> Vector3:
    var u := fposmod(q.angle()/TAU,1.0)*N
    var v := minf(1.0,q.length())*ROWS+clampf((q.length()-1.0)*2.6,0.0,1.0)*WALL
    var i := floori(u)
    var j := mini(ROWS+WALL-1,floori(v))
    u -= i
    v -= j
    var a := _plant_vertex(i,j)
    var b := _plant_vertex(i+1,j+1)
    var c := _plant_vertex(i+1,j) if u>v else _plant_vertex(i,j+1)
    return frame*(a*(1.0-maxf(u,v))+b*minf(u,v)+c*absf(u-v))

# A geode may have over a hundred contacts. A vertex only needs those
# whose falloff intersects its bucket. The influence vanishes at sqrt(1.16) r.
func shadow(p: Vector3, radius: float) -> void:
    var half := Vector3.ONE*(radius*1.08)
    var a := Vector3i(((p-half)*BUCKET_SCALE).floor())
    var b := Vector3i(((p+half)*BUCKET_SCALE).floor())
    var contact := Vector4(p.x,p.y,p.z,radius)
    for x in range(a.x,b.x+1):
        for y in range(a.y,b.y+1):
            for z in range(a.z,b.z+1):
                var key := Vector3i(x,y,z)
                if not contacts.has(key): contacts[key] = []
                contacts[key].append(contact)

func _attributes(p: Vector3, pos: Vector3, r: float, drop: float) -> Color:
    var damp := flaws.get_noise_3dv(p*0.7+Vector3(1.3,3.8,0.9))
    var grit := grain.get_noise_3dv(p*0.75)
    var fracture := _split(p)
    var patch := smoothstep(0.03,0.64,drop+r*0.29+damp*0.79+0.14*grit)
    var shade := 1.0
    var bucket := Vector3i((pos*BUCKET_SCALE).floor())
    for c: Vector4 in contacts.get(bucket,[]):
        var dist := pos.distance_squared_to(Vector3(c.x,c.y,c.z))/(c.w*c.w)
        shade = minf(shade,0.19+0.81*smoothstep(0.016,1.16,dist))
    if hollow:
        shade *= lerpf(0.26,1.0,smoothstep(0.13,0.91,r+drop))
        if drop<0.16: patch *= smoothstep(0.71,0.88,r)
    var pit := clampf(0.91-0.36*fracture+0.12*grit,0.25,1.0)
    var lining := 0.0
    if hollow and drop==0.0:
        lining = 0.29+0.71*(1.0-smoothstep(0.023,0.083,absf(r/lip_scale-0.872+0.066*damp+0.024*grit)))
    return Color(patch,shade*pit,0.51+0.45*damp,lining)

# Average normals locally, retaining hard edges along fresh breaks.
func _shell() -> Batch:
    var batch := Batch.new()
    var radii := PackedFloat32Array()
    var axes := PackedVector2Array()
    var points := PackedVector3Array()
    var colors := PackedColorArray()
    var smooth := PackedVector3Array()
    for i in N:
        var axis := Vector2.from_angle(TAU*i/N)
        axes.append(axis)
        radii.append(_radius(axis))
    var last := ROWS*2+WALL
    for j in last+1:
        var under := j>ROWS+WALL
        var drop := clampf(float(j-ROWS)/WALL,0,1)
        var r := minf(1.0,float(mini(j,last-j))/ROWS)
        for i in N:
            var axis := axes[i]
            var local := _relief(axis*r,axis,radii[i],drop,under)
            var p := frame*local
            points.append(p)
            colors.append(_attributes(local,p,r,drop))
    smooth.resize(points.size())
    var indices := PackedInt32Array()
    var faces := PackedVector3Array()
    for j in last:
        for i in N:
            var a := j*N+i
            var b := j*N+(i+1)%N
            for k in 2:
                var u := a+N if not k else b+N
                var v := b+N if not k else b
                var n := (points[v]-points[a]).cross(points[u]-points[a])
                if n.length_squared()<1.0e-14: continue
                n = n.normalized()
                faces.append(n)
                for idx in [a,u,v]:
                    indices.append(idx)
                    smooth[idx] += n
    for i in smooth.size():
        smooth[i] = smooth[i].normalized()
    var corner := 0
    for n in faces:
        for k in 3:
            var idx := indices[corner]
            var ns := smooth[idx]
            var softness := 0.84*smoothstep(0.34,0.927,ns.dot(n))
            batch.vertex(points[idx],n.lerp(ns,softness).normalized(),colors[idx])
            corner += 1
    return batch

# CPU profile for the optical path. Keep a signed margin, so that a ray
# going through the air beyond a broken ledge does not hit an infinite plane.
func footprint() -> ImageTexture:
    const SIZE := 64
    var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBAH)
    for y in SIZE:
        for x in SIZE:
            var u := ((Vector2(x,y)+Vector2(0.5,0.5))/SIZE-Vector2(0.5,0.5))*2.56
            var axis := u.normalized()
            var radius := _radius(axis)
            var q := (u/radius).limit_length()
            var top := _relief(q,axis,radius,0.0,false)
            var low := _relief(q,axis,radius,1.0,true)
            image.set_pixel(x,y,Color(top.y,low.y,radius-u.length(),1.0))
    return ImageTexture.create_from_image(image)

func material(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("flake",FRESH[stone])
    mat.set_shader_parameter("patina",RIND[stone])
    mat.set_shader_parameter("seam_seed",shift)
    mat.set_shader_parameter("calc",load(SCAN+"diff_1k.jpg"))

func emit(root: Node3D) -> Batch:
    var batch := _shell()
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/celestine_bed.gdshader")
    material(mat)
    mat.set_shader_parameter("relief",load(SCAN+"nor_gl_1k.jpg"))
    mat.set_shader_parameter("breccia",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("joints",faults)
    batch.finish(root,"Limestone",mat,"base")
    return batch
