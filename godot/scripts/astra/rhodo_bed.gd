## Broken ore. First cut a skew block, then displace the shared break
## planes through the same bedding and erosion, including the underside.
extends RefCounted

const Hull = preload("res://scripts/astra/rhodo_hull.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const Relief = preload("res://scripts/astra/rhodo_relief.gd")
const SCAN := "res://assets/textures/rock_face_03/rock_face_03_"
# Surface exposed for a long time / freshly split / thin mineral seam.
const PALETTES := [
    ["433535","738296","d2b69a"],
    ["614443","b59a83","ebcbaa"],
    ["626264","ccc6bb","eee6db"],
]

var ore := Batch.new()
var chart := Relief.new()
var rng := RandomNumberGenerator.new()
var coarse := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var layer := Vector3.UP
var slip := Vector3.ZERO
var phase := Vector2.ZERO
var width := 1.0
var depth := 0.6
var thick := 0.54
var kind := 0
var seam := 0.0
var strike := 0.0

func create(number: int, x_size: float, z_size: float, height: float, tilt: float) -> void:
    rng.seed = number
    width = x_size
    depth = z_size
    thick = height
    strike = tilt
    var vote := rng.randf()
    kind = 0 if vote<0.44 else (1 if vote<0.71 else 2)
    phase = Vector2(rng.randf(),rng.randf())
    layer = Vector3(rng.randf_range(-0.49,0.49),1,rng.randf_range(-0.36,0.36)).normalized()
    slip = Vector3(rng.randf_range(-0.07,0.07),0.018,rng.randf_range(-0.067,0.067))
    seam = rng.randf_range(-0.64,-0.19)*height
    coarse.seed = rng.randi()
    coarse.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    coarse.frequency = rng.randf_range(3.0,5.9)
    coarse.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.noise_type = FastNoiseLite.TYPE_SIMPLEX
    grit.frequency = rng.randf_range(13.0,21.0)
    grit.fractal_octaves = 3
    # The upper terrace is shallow, bottom broken from several directions.
    var hull := Hull.new()
    var fall := rng.randf_range(0.06,0.28)
    hull.cut(Vector3(-tilt,1,fall),0.02)
    hull.cut(Vector3(-tilt+rng.randf_range(-0.32,0.32),1,-0.21),rng.randf_range(0.055,0.17))
    var foot := rng.randf_range(0.12,0.34)
    hull.cut(Vector3(-tilt+foot*rng.randf_range(-1,1),-1,rng.randf_range(-0.35,0.35)),height)
    var sides := rng.randi_range(7,11)
    var bias := rng.randf_range(-0.29,0.29)
    for i in sides:
        var a := TAU*(i+rng.randf_range(-0.24,0.24))/sides
        var outward := Vector3(cos(a)/width,0,sin(a)/depth)
        var lean := rng.randf_range(-0.51,0.28)
        var v := Vector3(-tilt,1,0)*lean/height
        var r := rng.randf_range(0.90,1.08)
        hull.cut(outward+v,r-lean*0.36)
        var heel := rng.randf_range(0.42,1.38)
        var turn := rng.randf_range(-0.25,0.25)
        var wall := Vector3(cos(a+turn)/width,0,sin(a+turn)/depth)
        hull.cut(wall-Vector3(-tilt,1,0)*heel/height,r+heel*(0.49+bias*cos(a)))
        if rng.randf()<0.76:
            hull.cut(outward+Vector3(-tilt,1,0)*rng.randf_range(0.7,1.84)/height,rng.randf_range(0.57,0.97))
    hull.intersect()
    for i in hull.faces.size():
        var poly := hull.faces[i]
        if poly.size()<3: continue
        var normal := hull.cuts[i].normal
        var shade := Color(rng.randf_range(0.33,0.85),rng.randf(),0.55,1.0)
        if i<2: shade.r = 0.31
        if normal.y< -0.36: shade.r = rng.randf_range(0.61,1.0)
        for k in range(2,poly.size()):
            section(poly[0],poly[k-1],poly[k],normal,shade)
    chart.stamp(ore,0)

func weather(p: Vector3) -> Vector3:
    var stratum := p.dot(layer)
    var ridge := coarse.get_noise_3dv(p)
    var fleck := grit.get_noise_3dv(p)
    var offset := coarse.get_noise_3d(p.x*0.36,stratum*3.89+0.12*ridge,p.z*0.54)
    var out := Vector3(p.x/width,(p.y+0.48*thick-strike*p.x)/thick,p.z/depth).normalized()
    var ramp := smoothstep(-0.27,0.22,offset)
    var scar := out*(0.099*ridge + 0.036*fleck + 0.036*offset)
    return p + scar + slip*(ramp-0.5)

# Constant edge sampling on the unclipped faces prevents cracks at seams.
func section(a: Vector3,b: Vector3,c: Vector3,n: Vector3,shade: Color) -> void:
    const N := 15
    var last := PackedVector3Array()
    for y in range(N+1):
        var row := PackedVector3Array()
        for x in range(y+1):
            var p := (a*(N-y)+b*(y-x)+c*x)/N
            row.append(weather(p))
            if x>0:
                ore.triangle(last[x-1],row[x-1],row[x],n,shade)
                if x<y: ore.triangle(last[x-1],last[x],row[x],n,shade)
        last = row

func bed_at(x: float,z: float) -> float:
    return chart.sample(x,z).x

func pigment(i: int) -> Vector3:
    var c := Color(PALETTES[kind][i]).srgb_to_linear()
    return Vector3(c.r,c.g,c.b)

func bind(mat: ShaderMaterial, atlas: Texture2D) -> void:
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("crust",pigment(0))
    mat.set_shader_parameter("fresh",pigment(1))
    mat.set_shader_parameter("seed_shift",phase)
    mat.set_shader_parameter("outcrop",load(SCAN+"diff_1k.jpg"))

func finish(root: Node3D, atlas: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/rhodo_bed.gdshader")
    bind(mat,atlas)
    mat.set_shader_parameter("gangue",pigment(2))
    mat.set_shader_parameter("strata",Vector4(layer.x,layer.y,layer.z,seam))
    mat.set_shader_parameter("rock_normal",load(SCAN+"nor_gl_1k.jpg"))
    ore.finish(root,"Ore",mat,"base")
