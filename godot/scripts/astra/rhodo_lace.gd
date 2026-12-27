## A transverse polish through coalescing stalactites. A continuous
## broken column survives behind the cut, with a rounded lip and heel.
extends RefCounted

const Batch = preload("res://scripts/astra/batch.gd")
const N := 192
const FRONT := 0.29
var rock := Batch.new()
var rng := RandomNumberGenerator.new()
var grit := FastNoiseLite.new()
var buds := PackedVector4Array()
var profile := PackedFloat32Array()
var anchor := Vector3.ZERO
var normal := Vector3.BACK
var tilt := Vector2.ZERO
var thickness := 0.0
var offset := Vector2.ZERO

func build(number: int, hand: float, bed: RefCounted) -> void:
    rng.seed = number
    grit.seed = rng.randi()
    grit.frequency = 12.0
    grit.fractal_octaves = 3
    thickness = rng.randf_range(0.65,0.94)
    offset = Vector2(rng.randf(),rng.randf())
    tilt = Vector2(rng.randf_range(-0.27,0.27),rng.randf_range(-0.17,0.28))
    # XY: axes on the section. Z: how long the column has grown.
    # W: relative phase of the flutes in that particular branch.
    buds.append(Vector4(rng.randf_range(-0.19,0.08),rng.randf_range(0.06,0.18),rng.randf_range(0.71,0.84),rng.randf()*TAU))
    buds.append(Vector4(rng.randf_range(0.32,0.52),rng.randf_range(-0.41,-0.17),rng.randf_range(0.44,0.63),rng.randf()*TAU))
    buds.append(Vector4(rng.randf_range(-0.53,-0.31),rng.randf_range(-0.46,-0.26),rng.randf_range(0.42,0.59),rng.randf()*TAU))
    buds.append(Vector4(rng.randf_range(0.27,0.51),rng.randf_range(0.27,0.47),rng.randf_range(0.29,0.48),rng.randf()*TAU))
    var spin := Basis.from_euler(Vector3(rng.randf_range(-0.32,-0.044),
            hand*rng.randf_range(0.18,0.49),rng.randf_range(-0.69,0.69)))
    var radius := rng.randf_range(0.803,0.941)
    var base := Vector3(-0.123*hand,0,-0.03)
    var min_y := INF
    for i in N:
        var a := TAU*i/N
        var dir := Vector2.from_angle(a)
        var r := 0.0
        for bud in buds:
            var c := Vector2(bud.x,bud.y)
            var half_c := dir.dot(c)
            var disc := bud.z*bud.z-c.length_squared()+half_c*half_c
            if disc<=0.0: continue
            r = maxf(r,half_c+sqrt(disc))
        r += 0.043*sin(5*a+offset.x*TAU)+0.029*sin(11*a+offset.y*TAU)+0.014*sin(21*a+offset.x*24)
        r += 0.015*grit.get_noise_2dv(dir)+0.005*sin(46*a)
        profile.append(r)
        var point := Vector3(dir.x*r,dir.y*r,FRONT)
        min_y = minf(min_y,(spin*point).y)
    base.y = (-min_y-0.234)*radius+bed.bed_at(base.x,base.z)
    rock.origin = base
    rock.frame = spin
    rock.rotation = spin.get_rotation_quaternion()
    rock.scale = radius
    rock.height = thickness
    normal = spin*Vector3.BACK
    anchor = base+spin*Vector3(buds[0].x,buds[0].y+0.189,FRONT)*radius
    var lip := ring(0.0,0.931,0.0)
    var top := Vector3(0,0,FRONT)
    for i in N:
        rock.local_tri(top,lip[i-1],lip[i],Vector3.BACK,Color(0,0,0,1),Vector2.ZERO)
    for j in 4:
        var a := 0.5*PI*(j+1)/4.0
        var line := ring(0.049*(1.0-cos(a)),0.931+0.049*sin(a),0.0)
        join(lip,line,0.025+0.039*j)
        lip = line
    for j in 18:
        var t := (j+1.0)/18.0
        var depth := lerpf(0.049,thickness*0.91,t)
        var line := ring(depth,0.98+0.038*sin(PI*t)-0.074*t*t,smoothstep(0.0,0.18,t))
        join(lip,line,0.14+0.72*smoothstep(0.0,0.26,t))
        lip = line
    break_back(lip)
    bed.chart.stamp(rock,3)

func ring(depth: float, shrink: float, drusy: float) -> PackedVector3Array:
    var pts := PackedVector3Array()
    for i in N:
        var a := TAU*i/N
        var d := Vector2.from_angle(a)
        var xy := d*profile[i]*shrink
        var noise := grit.get_noise_3d(xy.x,xy.y,depth*0.58)
        var fine := grit.get_noise_3d(2.8*xy.x,2.8*xy.y,depth*2.9)
        var raised := (0.037*noise+0.017*fine)*drusy
        var rear := smoothstep(0.77,0.96,depth/thickness)
        xy += tilt*depth + d*(raised*shrink+0.018*drusy*sin(7*a+4*depth)*shrink)
        var z := FRONT-depth-rear*(raised*2.1+0.039*sin(3*a)*shrink)
        pts.append(Vector3(xy.x,xy.y,z))
    return pts

func join(a: PackedVector3Array,b: PackedVector3Array,wear: float) -> void:
    var patina := Color(wear,0,0,1)
    for i in N:
        var up := a[i]-b[i]
        var tangent := a[i]-a[i-1]
        var n := tangent.cross(up)
        rock.local_tri(a[i-1],a[i],b[i],n,patina,Vector2.ZERO)
        var other := (b[i]-b[i-1]).cross(a[i-1]-b[i-1])
        rock.local_tri(a[i-1],b[i-1],b[i],other,patina,Vector2.ZERO)

# Triangulate an intact disc before displacing it. Winding comes from the
# parameter domain, including the receding sides of steep fracture lips.
func break_back(lip: PackedVector3Array) -> void:
    var uv := PackedVector2Array()
    for i in N:
        uv.append(Vector2.from_angle(TAU*i/N))
    for j in range(-23,24):
        for i in range(-21,22):
            var q := Vector2((i+0.5*(j%2)+rng.randf_range(-0.31,0.31))*0.048,
                    (j+rng.randf_range(-0.32,0.32))*0.041)
            var r := q.length()
            if r>0.972: continue
            uv.append(q)
            var a := fposmod(q.angle()*N/TAU,N)
            var index := int(a)%N
            var xy := q*lerpf(profile[index],profile[(index+1)%N],a-floorf(a))*0.906
            var noise := grit.get_noise_2dv(xy)
            var fine := grit.get_noise_2dv(2.6*xy)
            var step := smoothstep(-0.015,0.064,xy.x+0.5*xy.y+0.18*noise)
            var depth := thickness*(0.953+0.079*(1.0-r*r)+0.085*step)+0.091*noise+0.039*fine
            xy += tilt*depth
            lip.append(Vector3(xy.x,xy.y,FRONT-depth))
    var ids := Geometry2D.triangulate_delaunay(uv)
    for k in range(0,ids.size(),3):
        var a := ids[k]
        var b := ids[k+1]
        var c := ids[k+2]
        var outward := (lip[c]-lip[a]).cross(lip[b]-lip[a])
        if (uv[b]-uv[a]).cross(uv[c]-uv[a])<0.0: outward = -outward
        rock.local_tri(lip[a],lip[b],lip[c],outward,Color(0.94,0,0,1),Vector2.ZERO)

# Smooth time of deposition in the transverse plane. Bake it once to
# avoid recomputing polar flutes and unions at each depth of each ray.
func ages() -> ImageTexture:
    const SIDE := 160
    var field := PackedFloat32Array()
    field.resize(SIDE*SIDE)
    for j in SIDE:
        for i in SIDE:
            var at := (Vector2(i+0.5,j+0.5)/SIDE-Vector2(0.5,0.5))*2.6
            var closest := 2.0
            for bud in buds:
                var v := at-Vector2(bud.x,bud.y)
                var a := v.angle()
                var s := 1.0+0.033*sin(a*7.0+bud.w)+0.034*sin(a*3.0-1.6*bud.w)+0.014*sin(a*16.0+bud.w)
                var distance := v.length()*s-bud.z
                var h := maxf(0.0,0.086-absf(closest-distance))
                closest = minf(closest,distance)-h*h*(0.25/0.086)
            field[j*SIDE+i] = -closest
    var image := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,field.to_byte_array())
    image.convert(Image.FORMAT_RH)
    return ImageTexture.create_from_image(image)

func finish(root: Node3D, atlas: Texture2D, grade: float) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/rhodo_lace.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("ages",ages())
    mat.set_shader_parameter("mist",load("res://assets/astra/rhodo_mist.png"))
    mat.set_shader_parameter("skin",load("res://assets/astra/rhodo_skin.png"))
    mat.set_shader_parameter("buds",buds)
    mat.set_shader_parameter("lean",tilt)
    mat.set_shader_parameter("shift",offset)
    mat.set_shader_parameter("grade",grade)
    rock.finish(root,"Stalactite",mat,"crystal")
