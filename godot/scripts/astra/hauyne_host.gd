## A radially fractured lava block. Its six connected grids also form a
## small direction -> radius atlas, shared with the optics inside the gems.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Habit := preload("res://scripts/astra/hauyne_habit.gd")
const LAVA := "res://assets/textures/rock_04/rock_04_"
const BLOCK := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const STEPS := 56
const EDGE := STEPS+1
const WIDTH := 3*EDGE
const LAMP := Vector3(-0.45,0.78,0.44)
const TYPES := ["Pumice","Basalt","Red tuff"]

var rock := Batch.new()
var ranges := PackedInt32Array()
var radii: ImageTexture
var frame: Basis
var extent: Vector3
var planes := PackedVector3Array()
var fresh := PackedVector3Array()
var fracture := PackedFloat32Array()
var rock_type: int
var hollow: Vector2
var breakage: Vector3
var bedding: Vector3
var offset: Vector3
var size_factor: float
var rough := FastNoiseLite.new()
var warp := FastNoiseLite.new()
var holes := FastNoiseLite.new()
var block := FastNoiseLite.new()

func _init(seed_v: int, shape: Vector3, axes: Basis, palette: int, cleft: Vector2) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x7d359b36
    extent = shape
    frame = axes
    rock_type = palette
    hollow = cleft
    size_factor = rng.randf_range(0.82,1.28)
    offset = Vector3(rng.randf(),rng.randf(),rng.randf())
    breakage = Vector3(rng.randf_range(-0.78,0.63),rng.randf_range(-0.80,0.63),rng.randf_range(-0.31,0.33))
    bedding = Vector3(rng.randf_range(-0.36,0.36),1,rng.randf_range(-0.29,0.29)).normalized()
    _break_planes(rng)
    for noise: FastNoiseLite in [rough,warp,holes,block]:
        noise.seed = rng.randi_range(0,0x7ffffffe)
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    rough.frequency = 6.7
    rough.fractal_octaves = 4
    warp.frequency = 1.87
    warp.fractal_octaves = 3
    for noise: FastNoiseLite in [holes,block]:
        noise.noise_type = FastNoiseLite.TYPE_CELLULAR
        noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
        noise.fractal_type = FastNoiseLite.FRACTAL_NONE
    holes.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
    holes.frequency = rng.randf_range(6.6,10.5)
    block.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
    block.frequency = rng.randf_range(2.4,3.8)
    _grids()

func _break_planes(rng: RandomNumberGenerator) -> void:
    var angle := rng.randf_range(-0.45,0.45)
    planes.append(Vector3(rng.randf_range(-0.19,0.19),1.27,rng.randf_range(-0.09,0.34)))
    planes.append(Vector3(rng.randf_range(-0.33,0.33),-1.08,rng.randf_range(-0.37,0.37)))
    for i in 8:
        var a := angle + i*PI*0.25 + rng.randf_range(-0.20,0.20)
        var side := Vector3(cos(a),0,sin(a))
        var rib := side + Vector3.UP*rng.randf_range(-0.25,0.19)
        planes.append(rib/rng.randf_range(0.81,1.07))
        # Unequal break planes on the underside leave a freshly split heel.
        if i%2==0 or rng.randf()<0.47:
            var down := side*0.81 - Vector3.UP*rng.randf_range(0.43,0.92)
            planes.append(down/rng.randf_range(0.74,1.07))
        if i%2==1 or rng.randf()<0.41:
            var up := side*0.67 + Vector3.UP*rng.randf_range(0.48,0.91)
            planes.append(up/rng.randf_range(0.78,1.03))
    # Fracture after weathering. Shaving the ends and the heel exposes
    # broad, flatter rock under a discontinuous, more porous skin.
    var across := rng.randf_range(-0.49,0.49)
    fresh.append(Vector3(across,rng.randf_range(-0.46,0.17),1.0)/rng.randf_range(0.65,0.81))
    fresh.append(Vector3(-0.71*across,-1.0,0.23)/rng.randf_range(0.64,0.88))
    fresh.append(Vector3(0.37*across,0.27,-1.0)/rng.randf_range(0.75,0.91))
    for sign_x: float in [-1.0,1.0]:
        fresh.append(Vector3(sign_x,rng.randf_range(-0.39,0.08),rng.randf_range(-0.38,0.47))/rng.randf_range(0.69,0.92))

func _chip(dir: Vector3) -> int:
    var nearest := 0.0
    var which := 0
    for j in planes.size():
        var rate := planes[j].dot(dir)
        if rate>nearest:
            nearest = rate
            which = j
    var p := dir/nearest
    var q := p*extent
    var drift := warp.get_noise_3dv(q)
    var grit := rough.get_noise_3dv(q)
    var vein := bedding.dot(q) + 0.088*drift + 0.017*grit
    var split := absf(q.x+q.z*breakage.x-0.42*vein+0.114*drift+breakage.z)
    var step_b := absf(vein + breakage.y*q.z + 0.12 + 0.025*grit)
    var gully := (1.0-smoothstep(0.008,0.162,split))*(0.6+0.37*drift)
    var ledge := (1.0-smoothstep(0.0,0.067,step_b))*(0.49-0.32*drift)
    var erosion := clampf(0.46+drift+grit*0.24+0.18*p.y+(0.19 if which%3==0 else -0.15),0.0,1.0)
    var porosity := (1.0+holes.get_noise_3dv(q+Vector3.ONE*grit*0.018))
    var pit := (1.0-smoothstep(0.084,0.32,porosity))*(0.28+0.70*erosion)
    var fault := 1.0+block.get_noise_3dv(q+Vector3.ONE*(drift*0.039+grit*0.011))
    var cracks := 1.0-smoothstep(0.009,0.115,fault)
    # Keep narrow fractures shallower on the long ends of the block.
    var grain_size := 1.0/maxf(0.54,q.length())
    var h := 1.0 + drift*0.069 + grit*(0.013+erosion*0.024)*grain_size
    h -= gully*0.16 + ledge*0.072 + (pit*0.038 + cracks*(0.012+0.018*erosion))*grain_size
    if hollow.x>0.0 and p.y>0.0:
        var dist := absf(p.z+hollow.y*p.x) if hollow.y!=0.0 else Vector2(p.x,p.z).length()
        var trough := 1.0-smoothstep(0.18,0.74,dist+0.091*drift)
        h -= trough*hollow.x*smoothstep(0.36,0.77,p.y)
    var plane := 0.001
    for wall in fresh:
        plane = maxf(plane,p.dot(wall))
    var depth := (1.0+grit*0.014+drift*0.021-0.017*cracks-0.021*pit)/plane
    var face := smoothstep(-0.01,0.09,h-depth)
    h = minf(h,depth)
    fracture.append(face)
    var shade := clampf(0.96 - gully*0.58 - ledge*0.42 - pit*0.73 - cracks*0.31 + grit*0.16,0.17,1.0)
    var warm := clampf(0.52+drift*0.75+0.14*grit+0.32*cracks,0.0,1.0)
    var surface := Color(lerpf(shade,0.93-0.26*cracks-0.25*pit,face),
        erosion*(1.0-face*0.82),warm,clampf(0.55*(1.0+p.y),0.0,1.0))
    return rock.point(frame*(q*h),Vector3.ZERO,Vector2(h/nearest,vein*h),Vector2.ONE,surface)

func _grids() -> void:
    var welded := {}
    ranges.resize(WIDTH*EDGE*2)
    for k in 6:
        var axis := k%3
        var side := 1 if k<3 else -1
        var start := axis*EDGE+(0 if side>0 else EDGE*WIDTH)
        for y in EDGE:
            for x in EDGE:
                var dir := Vector3i.ZERO
                dir[axis] = STEPS*side
                dir[(axis+1)%3] = 2*x-STEPS
                dir[(axis+2)%3] = 2*y-STEPS
                if not welded.has(dir):
                    welded[dir] = _chip(Vector3(dir)/STEPS)
                var n := start+x+y*WIDTH
                var j: int = welded[dir]
                ranges[n] = j
                if x*y==0: continue
                var a := ranges[n-WIDTH-1]
                var b := ranges[n-WIDTH]
                var c := ranges[n-1]
                if side>0:
                    rock.quad(a,b,j,c)
                else:
                    rock.quad(a,c,j,b)
    # Area-weighted normals plus a little of the fracture normal on the GPU.
    var indices := rock.indices
    var vertices := rock.positions
    for k in range(0,indices.size(),3):
        var a := indices[k]
        var b := indices[k+1]
        var c := indices[k+2]
        var n := (vertices[c]-vertices[a]).cross(vertices[b]-vertices[a])
        rock.normals[a] += n
        rock.normals[b] += n
        rock.normals[c] += n
    for j in vertices.size():
        rock.normals[j] = rock.normals[j].normalized()

## Barycentric attachment to the exact triangle, including grooves and vugs.
## The calling layout may go over a lip and down the front or end of the rock.
func site(x: float, z: float, height := 1.0) -> Vector3:
    var dir := Vector3(x,height,z)
    var axis := dir.abs().max_axis_index()
    var limit := absf(dir[axis])
    var u := (dir[(axis+1)%3]/limit+1.0)*STEPS*0.5
    var v := (dir[(axis+2)%3]/limit+1.0)*STEPS*0.5
    var i := clampi(floori(u),0,STEPS-1)
    var j := clampi(floori(v),0,STEPS-1)
    var start := axis*EDGE+(0 if dir[axis]>0.0 else EDGE*WIDTH)
    var p := start+i+j*WIDTH
    var du := u-i
    var dv := v-j
    var points := rock.positions
    var mid := p+(1 if du>dv else WIDTH)
    return points[ranges[p]]*(1.0-maxf(du,dv))+points[ranges[p+WIDTH+1]]*minf(du,dv)+points[ranges[mid]]*absf(du-dv)

func shade(stones: Array[Habit], shadows: PackedVector4Array) -> void:
    var centers := PackedVector3Array()
    var sizes := PackedFloat32Array()
    for s in stones:
        centers.append(s.center)
        sizes.append(s.size*0.846)
    for spot in shadows:
        centers.append(Vector3(spot.x,spot.y,spot.z))
        sizes.append(spot.w)
    for j in rock.positions.size():
        var p := rock.positions[j]
        var contact := 1.0
        var cast := 1.0
        for i in centers.size():
            var d := centers[i]-p
            var r := sizes[i]
            var d2 := d.length_squared()
            if d2>9.0*r*r: continue
            contact = minf(contact,smoothstep(0.90,1.49,sqrt(d2)/r))
            var along := d.dot(LAMP)
            if along>0.0:
                var across := sqrt(maxf(0.0,d2-along*along))
                var spread := 0.42+0.27*along/r
                var weight := smoothstep(0.0,0.41,along/r)*(1.0-smoothstep(2.0,3.0,along/r))
                cast = minf(cast,lerpf(1.0,smoothstep(1.0-spread,1.0+spread,across/r),weight))
        rock.traits[j] = Vector2(contact,cast)
    var pixels := PackedByteArray()
    pixels.resize(ranges.size()*4)
    for k in ranges.size():
        var j := ranges[k]
        var paint := rock.tint[j]
        pixels[k*4] = clampi(roundi(rock.coords[j].x*172.0),0,255)
        pixels[k*4+1] = roundi(255.0*paint.g)
        pixels[k*4+2] = roundi(255.0*paint.r)
        pixels[k*4+3] = roundi(255.0*paint.b)
    radii = ImageTexture.create_from_image(Image.create_from_data(WIDTH,2*EDGE,false,Image.FORMAT_RGBA8,pixels))
    for j in fracture.size():
        rock.coords[j].x = fracture[j]

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("boulder",radii)
    mat.set_shader_parameter("to_bed",frame.transposed())
    mat.set_shader_parameter("stone_size",extent)
    mat.set_shader_parameter("etch_offset",Vector4(offset.x,offset.y,offset.z,size_factor))
    mat.set_shader_parameter("matrix_id",rock_type)
    mat.set_shader_parameter("basalt",load(LAVA+"diff_1k.jpg"))
    mat.set_shader_parameter("scarp",load(BLOCK))

func finish(parent: Node3D, fire: Habit = null) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_host.gdshader")
    bind(mat)
    if fire:
        var source := fire.center+fire.size*Vector3(0,-0.17,0.053)
        mat.set_shader_parameter("ember",Vector4(source.x,source.y,source.z,fire.size))
        mat.set_shader_parameter("phase_offset",fire.key*2.7)
    mat.set_shader_parameter("pores",load("res://assets/astra/hauyne_pores.png"))
    rock.finish(parent,TYPES[rock_type],mat)
