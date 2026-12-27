## Broken ore. First cut a skew block, then displace the shared break
## planes through the same bedding and erosion, including the underside.
extends RefCounted

const Hull = preload("res://scripts/astra/rhodo_hull.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const Relief = preload("res://scripts/astra/rhodo_relief.gd")
const SCAN := "res://assets/textures/rock_face_03/rock_face_03_"
# Surface exposed for a long time / freshly split / thin mineral seam.
const PALETTES := [
    ["52392b","677480","ceb895"],
    ["4a3630","ae8f70","e4cbaa"],
    ["69574a","bfb6a4","ece4d6"],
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
    slip = Vector3(rng.randf_range(-0.044,0.044),0.013,rng.randf_range(-0.043,0.043))
    seam = rng.randf_range(-0.64,-0.19)*height
    coarse.seed = rng.randi()
    coarse.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    coarse.frequency = rng.randf_range(2.0,3.8)
    coarse.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.noise_type = FastNoiseLite.TYPE_SIMPLEX
    grit.frequency = rng.randf_range(10.0,16.0)
    grit.fractal_octaves = 3
    # The upper terrace is shallow, bottom broken from several directions.
    var hull := Hull.new()
    var fall := rng.randf_range(0.06,0.28)
    hull.cut(Vector3(-tilt,1,fall),0.02)
    hull.cut(Vector3(-tilt+rng.randf_range(-0.32,0.32),1,-0.21),rng.randf_range(0.055,0.17))
    var foot := rng.randf_range(0.12,0.34)
    hull.cut(Vector3(tilt+foot*rng.randf_range(-1,1),-1,rng.randf_range(-0.35,0.35)),height)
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
        section(poly,normal,shade)
    chart.stamp(ore,0)

func weather(p: Vector3) -> Vector3:
    var stratum := p.dot(layer)
    var ridge := coarse.get_noise_3dv(p)
    var fleck := grit.get_noise_3dv(p)
    var offset := coarse.get_noise_3d(p.x*0.36,stratum*3.89+0.12*ridge,p.z*0.54)
    var out := Vector3(p.x/width,(p.y+0.48*thick-strike*p.x)/thick,p.z/depth).normalized()
    # Breaks follow a few continuous bedding planes, including across
    # the sharp corners. Keep the flats between them relatively quiet.
    var distance := stratum-seam+0.052*ridge+0.016*fleck
    var lip := smoothstep(-0.036,0.024,distance)
    var notch := 1.0-smoothstep(0.0,0.057,absf(distance))
    var step := smoothstep(-0.083,0.058,offset)
    var scar := out*(0.047*ridge + 0.014*fleck + 0.023*offset-0.042*notch+0.033*(step-0.5))
    return p + scar + slip*(lip-0.5)

# Each fracture has an isotropic, jittered triangular net. Neighbouring
# planes share exactly the same samples along their common edge.
func section(poly: PackedVector3Array,n: Vector3,shade: Color) -> void:
    const DX := 0.036
    var u := n.cross(Vector3.UP if absf(n.y)<0.89 else Vector3.RIGHT).normalized()
    var v := n.cross(u)
    var center := poly[0]
    var verts := PackedVector2Array()
    var border := PackedVector2Array()
    var bounds := Rect2()
    for i in poly.size():
        var p := poly[i]-center
        var q := Vector2(p.dot(u),p.dot(v))
        border.append(q)
        bounds = bounds.expand(q)
    for i in border.size():
        var a := border[i-1]
        var b := border[i]
        var steps := maxi(1,roundi(a.distance_to(b)/DX))
        for j in steps:
            verts.append(a.lerp(b,float(j)/steps))
    var row := 0
    var y := bounds.position.y+DX*0.68
    while y<bounds.end.y:
        var x := bounds.position.x+DX*(0.62+0.5*(row%2))
        while x<bounds.end.x:
            var test := Vector2(x,y)+DX*Vector2(rng.randf_range(-0.25,0.25),rng.randf_range(-0.22,0.22))
            var inside := true
            for i in border.size():
                var edge := border[i]-border[i-1]
                if edge.cross(test-border[i-1])<DX*0.49*edge.length():
                    inside = false
                    break
            if inside: verts.append(test)
            x += DX
        row += 1
        y += DX*0.866
    var indices := Geometry2D.triangulate_delaunay(verts)
    var points := PackedVector3Array()
    for q in verts:
        points.append(weather(center+u*q.x+v*q.y))
    # Reuse neighbours only within each break. Keep the angular outline,
    # even when an overhanging flake bends a triangle past vertical.
    var smooth := PackedVector3Array()
    smooth.resize(points.size())
    var facets := PackedVector3Array()
    for k in range(0,indices.size(),3):
        var a := indices[k]
        var b := indices[k+1]
        var c := indices[k+2]
        var signed_area := (verts[b]-verts[a]).cross(verts[c]-verts[a])
        if signed_area>0.0:
            indices[k+1] = c
            indices[k+2] = b
        var f := (points[c]-points[a]).cross(points[b]-points[a])
        if signed_area>0.0: f = -f
        if absf(signed_area)<0.00000004: f = Vector3.ZERO
        facets.append(f.normalized())
        smooth[a] += f
        smooth[b] += f
        smooth[c] += f
    for i in smooth.size():
        smooth[i] = smooth[i].normalized()
    for k in facets.size():
        var f := facets[k]
        if f==Vector3.ZERO: continue
        for j in 3:
            var i := indices[3*k+j]
            ore.vertex(points[i],smooth[i].lerp(f,0.115).normalized(),shade)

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
    mat.set_shader_parameter("outcrop",preload(SCAN+"diff_1k.jpg"))

func finish(root: Node3D, atlas: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/rhodo_bed.gdshader")
    bind(mat,atlas)
    mat.set_shader_parameter("gangue",pigment(2))
    mat.set_shader_parameter("strata",Vector4(layer.x,layer.y,layer.z,seam))
    mat.set_shader_parameter("fractures",preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg"))
    mat.set_shader_parameter("rock_normal",preload(SCAN+"nor_gl_1k.jpg"))
    ore.finish(root,"Ore",mat,"base")
