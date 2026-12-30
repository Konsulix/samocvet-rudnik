## A transverse polish through coalescing stalactites. A continuous
## broken column survives behind the cut, with a rounded lip and heel.
extends RefCounted

const Batch = preload("res://scripts/astra/batch.gd")
const N := 160
const FRONT := 0.29
var rock := Batch.new()
var rings: Array[PackedVector3Array] = []
var ages_on_wall := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var grit := FastNoiseLite.new()
var buds := PackedVector4Array()
var profile := PackedFloat32Array()
var anchor := Vector3.ZERO
var normal := Vector3.BACK
var tilt := Vector2.ZERO
var thickness := 0.0
var damage := 0
var offset := Vector2.ZERO

func build(number: int, hand: float, bed: RefCounted) -> void:
    rng.seed = number
    grit.seed = rng.randi()
    grit.frequency = 4.1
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
        r += 0.009*grit.get_noise_2dv(dir)+0.002*sin(38*a)
        # A chipped arc cuts across all growth rings without moving the
        # undamaged disk. Centre height is tied to the original foot.
        var dent: float = [0.0,0.042,0.189,0.405][damage]
        var bite := absf(wrapf(a-1.09-0.62*offset.x,-PI,PI))
        var broken := 1.0-smoothstep(0.03,0.115+0.132*damage,bite)
        profile.append(r-dent*broken*(1.0+0.124*sin(23.0*a)))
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
    rings.append(lip)
    ages_on_wall.append(0.0)
    for j in 5:
        var a := 0.5*PI*(j+1)/5.0
        rings.append(ring(0.049*(1.0-cos(a)),0.931+0.049*sin(a),0.0))
        ages_on_wall.append(0.22*(j+1)/5.0)
    for j in 12:
        var t := (j+1.0)/12.0
        var depth := lerpf(0.049,thickness*0.76,t)
        rings.append(ring(depth,0.98+0.031*sin(PI*t)-0.055*t*t,smoothstep(0.0,0.36,t)))
        ages_on_wall.append(0.22+0.72*smoothstep(0.0,0.39,t))
    break_back(rings[-1])
    var near_normals := PackedVector3Array()
    for i in N: near_normals.append(Vector3.BACK)
    for j in range(1,rings.size()):
        var far_normals := PackedVector3Array()
        var line := rings[j]
        for i in N:
            if j==rings.size()-1:
                far_normals.append(Vector3.FORWARD)
            else:
                var tangent := line[(i+1)%N]-line[i-1]
                var slope := rings[j-1][i]-rings[j+1][i]
                far_normals.append(tangent.cross(slope).normalized())
        join(rings[j-1],line,near_normals,far_normals,ages_on_wall[j-1],ages_on_wall[j])
        near_normals = far_normals
    bed.chart.stamp(rock,3)

func ring(depth: float, shrink: float, drusy: float) -> PackedVector3Array:
    var pts := PackedVector3Array()
    for i in N:
        var a := TAU*i/N
        var d := Vector2.from_angle(a)
        var xy := d*profile[i]*shrink
        var noise := grit.get_noise_3d(xy.x,xy.y,depth*0.58)
        xy += tilt*depth + d*drusy*shrink*(0.012*noise+0.021*sin(7*a+4*depth))
        pts.append(Vector3(xy.x,xy.y,FRONT-depth))
    return pts

# Reuse derivatives on both sides of each ring. Wind directly in
# parameter space so that the cap stays closed at rounded shoulders.
func join(a: PackedVector3Array, b: PackedVector3Array,
        na: PackedVector3Array, nb: PackedVector3Array, wa: float, wb: float) -> void:
    var ca := Color(wa,0,0,1)
    var cb := Color(wb,0,0,1)
    for i in N:
        rock.local_vertex(a[i-1],rock.frame*na[i-1],ca,Vector2.ZERO)
        rock.local_vertex(a[i],rock.frame*na[i],ca,Vector2.ZERO)
        rock.local_vertex(b[i],rock.frame*nb[i],cb,Vector2.ZERO)
        if b[i]==b[i-1]: continue
        rock.local_vertex(a[i-1],rock.frame*na[i-1],ca,Vector2.ZERO)
        rock.local_vertex(b[i],rock.frame*nb[i],cb,Vector2.ZERO)
        rock.local_vertex(b[i-1],rock.frame*nb[i-1],cb,Vector2.ZERO)

# Each of the four original ducts grows a broad nodule. A carbonate
# mantle joins them before the heel turns towards the cut.
func break_back(lip: PackedVector3Array) -> void:
    for j in range(1,23):
        var t := float(j)/22.0
        var radius := 1.0-t*t
        var line := PackedVector3Array()
        for i in N:
            var foot := Vector2(lip[i].x,lip[i].y)-tilt*(FRONT-lip[i].z)
            var xy := foot*radius
            var crown := 0.0
            for bud in buds:
                var q := (xy-Vector2(bud.x,bud.y))/bud.z
                var h := bud.z*maxf(0.0,1.0-1.6*q.length_squared())
                var k := maxf(0.0,0.12-absf(crown-h))
                crown = maxf(h,crown)+k*k/0.48
            var ripples := 0.023*grit.get_noise_2dv(xy)+0.041*xy.dot(Vector2(-1,0.52))
            var depth := thickness*(0.76+0.226*sqrt(1.0-radius*radius))
            depth += smoothstep(0.0,0.42,t)*(0.23*crown+ripples)
            xy += tilt*depth
            line.append(Vector3(xy.x,xy.y,FRONT-depth))
        rings.append(line)
        ages_on_wall.append(0.94+0.06*t)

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
    mat.shader = preload("res://shaders/astra/rhodo_lace.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("rind_scan",preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("ages",ages())
    mat.set_shader_parameter("mist",preload("res://assets/astra/rhodo_mist.png"))
    mat.set_shader_parameter("skin",preload("res://assets/astra/rhodo_skin.png"))
    mat.set_shader_parameter("buds",buds)
    mat.set_shader_parameter("lean",tilt)
    mat.set_shader_parameter("shift",offset)
    mat.set_shader_parameter("grade",grade)
    rock.finish(root,"Stalactite",mat,"crystal")
