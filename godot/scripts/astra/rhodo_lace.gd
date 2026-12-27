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
    for j in 14:
        var t := (j+1.0)/15.0
        var line := ring(thickness*(0.91+0.105*sin(t*PI*0.86)),0.906*(1.0-t),1.0)
        join(lip,line,0.93)
        lip = line
    var back := Vector3(tilt.x*thickness,tilt.y*thickness,FRONT-thickness)
    for i in N:
        rock.local_tri(back,lip[i-1],lip[i],Vector3.FORWARD,Color(1,0,0,1),Vector2.ZERO)
    bed.chart.stamp(rock,3)

func ring(depth: float, shrink: float, drusy: float) -> PackedVector3Array:
    var pts := PackedVector3Array()
    for i in N:
        var a := TAU*i/N
        var d := Vector2.from_angle(a)
        var xy := d*profile[i]*shrink
        var noise := grit.get_noise_3d(xy.x,xy.y,depth*0.58)
        var fine := grit.get_noise_3d(2.8*xy.x,2.8*xy.y,depth*2.9)
        var raised := (0.044*noise+0.021*fine)*drusy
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
        rock.local_tri(a[i-1],b[i-1],b[i],n,patina,Vector2.ZERO)

func finish(root: Node3D, atlas: Texture2D, grade: float) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/rhodo_lace.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("mist",load("res://assets/astra/rhodo_mist.png"))
    mat.set_shader_parameter("skin",load("res://assets/astra/rhodo_skin.png"))
    mat.set_shader_parameter("buds",buds)
    mat.set_shader_parameter("lean",tilt)
    mat.set_shader_parameter("shift",offset)
    mat.set_shader_parameter("grade",grade)
    rock.finish(root,"Stalactite",mat,"crystal")
