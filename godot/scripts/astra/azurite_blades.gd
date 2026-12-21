## Monoclinic tablets. A closed polyhedron is both the rendered shell
## and the exit test for a ray inside it, including any fresh cleavages.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const STRIAE := preload("res://assets/astra/pyrite_etch.png")
const VEILS := preload("res://assets/astra/inclusions.png")
const COLUMNS := 24

class Body:
    var center: Vector3
    var frame: Basis
    var size: Vector3
    var start: int
    var end: int
    var facets: Facets
    var wear: float

var mesh := Batch.new()
var bodies: Array[Body] = []
var intact_bounds := AABB()
var rng := RandomNumberGenerator.new()
var weathering: float
var cut: float
var small_count := 0
var film := Rainbow.new()
var tint: Vector3
var rim: Vector3
var palette: String
var phase: float
var solar: bool
var character: float
var coated: bool

func _init(sd: int, labels: Dictionary, integ: int) -> void:
    rng.seed = sd ^ 0x7f0655e
    var age := rng.randf()
    weathering = _f(0.02,0.12) if age<0.043 else (_f(0.69,0.99) if age>0.80 else _f(0.26,0.68))
    cut = 0.0 if integ>=88 else (0.11 if integ>=70 else (0.39 if integ>=50 else 0.81))
    phase = _f(0.0,13.3)
    solar = labels.has("azurite_sun")
    coated = labels.has("druzy")
    character=0.5+0.5*sin(phase*3.1)
    palette = "azurite_ink" if labels.has("azurite_ink") else ("azurite_petrol" if labels.has("azurite_petrol") else "")
    match palette:
        "azurite_ink":
            tint = Vector3(0.0134,0.0105,0.218)
            rim = Vector3(0.061,0.073,0.89)
        "azurite_petrol":
            tint = Vector3(0.0019,0.042,0.204)
            rim = Vector3(0.008,0.276,0.72)
        _:
            tint = Vector3(0.0024,0.019,0.23)
            rim = Vector3(0.011,0.169,0.96)
    tint *= _f(0.81,1.2)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

# h = length along growth. w, d = half widths. Feet start inside the host.
func tablet(foot: Vector3, basis: Basis, h: float, w: float, d: float,
        strike := 0.0, steep := 0.5) -> Body:
    var piece := Body.new()
    piece.size = Vector3(w,h*0.5,d)
    piece.center = foot+basis.y*h*0.5
    piece.frame = basis
    piece.wear = clampf(weathering+_f(-0.15,0.18),0.015,1.0)
    var hull := Poly.new()
    # Unequal prism faces. Each of the two opposed pairs has its own pitch.
    var lean := _f(0.45,0.96)
    var bias := _f(-0.119,0.093)
    var wide := _f(0.23,0.73)
    for i: float in [-1.0,1.0]:
        hull.cut(Vector3(i,0.07+bias,lean*i),1.0+lean*(1.0-wide))
        hull.cut(Vector3(i,bias,-i*0.78),1.78-_f(0.10,0.41))
    # A short oblique pinacoid, a broad terminal face and two unequal
    # shoulders. The neighbouring crystals do not all end at one angle.
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var slope := minf(1.0,w/h*(4.15 if solar else 1.83+1.24*character))
    var facet := 0.51+0.92*character
    hull.cut(Vector3(side*_f(0.17,0.63)*slope*facet,1.0,_f(-0.29,0.24)*slope),0.98-_f(0.031,0.27)*slope)
    hull.cut(Vector3(-side*_f(0.42,1.25)*slope,1.0,0.09*slope),1.0+slope*_f(0.03,0.41))
    hull.cut(Vector3(-0.13*side*slope,1.0,(0.24+0.57*steep)*slope*facet),1.0-0.12*slope)
    hull.cut(Vector3(0.11*side*slope,1.0,-_f(0.36,0.71)*slope),1.0+_f(0.04,0.31)*slope)
    hull.cut(Vector3(side*0.75,-1.0,-0.41),_f(1.47,1.84))
    hull.cut(Vector3(-side*0.34,-1.0,0.65),_f(1.37,1.69))
    # Unequal bevels or a long chisel edge in flat radial growth.
    var blade := 0.17+0.13*sin(1.68*bodies.size()+phase)
    if solar:
        hull.cut(Vector3(side,0.24,0.15),0.93)
        hull.cut(Vector3(-side*0.11,0.19,1),0.93+0.27*blade)
    else:
        hull.cut(Vector3(side,blade*0.43,0.15),1.13-0.61*blade)
        hull.cut(Vector3(-side*0.26,-0.063,1),1.0+0.72*blade)
    if piece.wear>0.28:
        var n := Vector3(_f(-1.0,1.0),_f(0.16,1.0),_f(0.21,1.0)).normalized()
        hull.cut(n,hull.support(n)-_f(0.04,0.32)*piece.wear)
    # Keep one physical scale for every condition. The card derives
    # grams by dividing the volumes by the cube of this original span.
    var radius := piece.size.max_axis_index()
    piece.facets = Facets.new(piece.center,basis,piece.size[radius])
    for i in hull.faces.size():
        var face := hull.faces[i]
        if face.size()<3: continue
        var growth := PackedVector3Array()
        for point in face:
            intact_bounds=intact_bounds.expand(piece.center+basis*(point*piece.size))
            growth.append(point*piece.size/piece.facets.radius)
        piece.facets.add(growth,(hull.planes[i].normal/piece.size).normalized())
    var intact := hull.planes.size()
    if strike>0.001 and (cut>0.0 or coated):
        # A family of nested cuts. The same planes advance from the
        # same pristine supports. Do not grow a crust on a fresh cut.
        var hammer := RandomNumberGenerator.new()
        hammer.seed = rng.seed ^ (bodies.size()*735923)
        var sx := side*hammer.randf_range(0.39,0.82)
        var z := hammer.randf_range(0.32,0.73)
        var cuts := [
            [Vector3(sx,1.0,z),0.0,1.39],
            [Vector3(-sx,1.0,0.18),0.126,1.72],
            [Vector3(sx*0.34,1.0,-0.57),0.251,1.63],
            [Vector3(-sx*0.67,0.24,1.0),0.35,1.15]]
        if piece.facets.planes.size()+5<COLUMNS:
            cuts.append([Vector3(sx*0.124,1.0,z*0.51),0.16,1.57])
        var positions := PackedFloat32Array()
        for slice in cuts: positions.append(hull.support(slice[0]))
        for j in cuts.size():
            var slice: Array=cuts[j]
            var n: Vector3=slice[0]
            var reach := float(positions[j])
            var bite := 0.146*sqrt(strike) if j==0 else 0.0
            var limit := float(slice[1])
            var rate := float(slice[2])
            if coated and 0.81*strike>limit:
                var axis := n/piece.size
                var dist := reach-bite-(0.81*strike-limit)*rate
                piece.facets.deepest.append(Plane(axis.normalized(),dist/(axis.length()*piece.facets.radius)))
            if cut*strike<=limit: continue
            hull.cut(n,reach-bite-(cut*strike-limit)*rate)
    piece.start = mesh.positions.size()
    mesh.origin = piece.center
    mesh.frame = basis
    mesh.rotation = basis.get_rotation_quaternion()
    mesh.height = h*0.5
    var value := _f(0.11,0.92)
    for i in hull.faces.size():
        var poly := hull.faces[i]
        if poly.size()<3: continue
        var n := (hull.planes[i].normal/piece.size).normalized()
        if i>=intact:
            piece.facets.planes.append(Plane(n,poly[0]*piece.size/piece.facets.radius))
        var mid := Poly.mean(poly)*piece.size
        var normal := basis*n
        var tone := Color(value,piece.wear,1.0 if i>=intact else 0.0,1)
        var id := float(bodies.size())
        var a := poly[-1]*piece.size
        for v in poly:
            var b := v*piece.size
            if (a-mid).cross(b-mid).length_squared()>1.0e-18:
                mesh.local_vertex(mid,normal,tone,Vector2(id,0))
                mesh.local_vertex(b,normal,tone,Vector2(id,1))
                mesh.local_vertex(a,normal,tone,Vector2(id,1))
            a=b
    piece.end = mesh.positions.size()
    bodies.append(piece)
    return piece

# Small late crystals keep the monoclinic cross section. Two uneven
# shoulders meet on a sloping ridge. No optical table fetches at this scale.
func grain(foot: Vector3, basis: Basis, h: float, w: float, d: float, pale := 0.0) -> void:
    mesh.origin = foot+basis.y*(0.5*h)
    mesh.frame = basis
    mesh.rotation = basis.get_rotation_quaternion()
    mesh.height = -0.5*h
    var uv := Vector2(1024+small_count,0.0)
    small_count+=1
    var tint_v := Color(clampf(_f(0.04,0.92)+pale,0.0,1.0),_f(0.12,0.88),0.0,1.0)
    var ring := [Vector2(1,0.31),Vector2(0.48,1),Vector2(-1,0.88),
        Vector2(-1,-0.54),Vector2(-0.43,-1),Vector2(1,-0.83)]
    var upper := PackedVector3Array()
    var lower := PackedVector3Array()
    var tilt := _f(-0.24,0.22)*minf(h,1.5*w)
    var tip := Vector3(_f(-0.63,0.6)*w,h*0.5,_f(-0.52,0.31)*d)
    var broken := _f(0.28,0.72)*minf(h*0.58,w*2.63)
    for q: Vector2 in ring:
        var p := Vector3(w*q.x,0,d*q.y)*_f(0.84,1.12)
        var taper := 0.74+0.28*tint_v.g if solar else 1.0
        upper.append(p*taper+Vector3.UP*(h*0.5-broken+tilt*q.x*0.58))
        lower.append(p*_f(0.61,1.04)-Vector3.UP*(0.5*h))
    for j in ring.size():
        var n := upper[j]+upper[j-1]
        n.y=0.0
        mesh.local_tri(lower[j-1],upper[j-1],upper[j],n,tint_v,uv)
        mesh.local_tri(lower[j-1],upper[j],lower[j],n,tint_v,uv)
        mesh.local_tri(upper[j-1],tip,upper[j],Vector3.UP,tint_v,uv)
        mesh.local_tri(lower[j-1],lower[j],Vector3.DOWN*h*0.5,Vector3.DOWN,tint_v,uv)

func material(bed_up: Vector3, labels: Dictionary, oxide: Dictionary) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/azurite.gdshader")
    var table := Image.create_empty(COLUMNS,maxi(1,bodies.size()),false,Image.FORMAT_RGBAF)
    var centers := PackedVector4Array()
    var axis_x := PackedVector4Array()
    var axis_y := PackedVector4Array()
    var axis_z := PackedVector4Array()
    for i in bodies.size():
        var body := bodies[i]
        var s := body.size
        var planes := body.facets.planes
        assert(planes.size()<COLUMNS)
        table.set_pixel(0,i,Color(s.x,s.y,s.z,float(planes.size())))
        for j in planes.size():
            var p := planes[j]
            var n := p.normal
            table.set_pixel(1+j,i,Color(n.x,n.y,n.z,p.d*body.facets.radius))
        if i>=10: continue
        var c := body.center
        centers.append(Vector4(c.x,c.y,c.z,maxf(s.x,s.z)))
        var x := body.frame.x
        var y := body.frame.y
        var z := body.frame.z
        axis_x.append(Vector4(x.x,x.y,x.z,s.x*0.89))
        axis_y.append(Vector4(y.x,y.y,y.z,s.y*0.83))
        axis_z.append(Vector4(z.x,z.y,z.z,s.z*0.91))
    centers.resize(10)
    axis_x.resize(10)
    axis_y.resize(10)
    axis_z.resize(10)
    mat.set_shader_parameter("boundaries",ImageTexture.create_from_image(table))
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("axis_x",axis_x)
    mat.set_shader_parameter("axis_y",axis_y)
    mat.set_shader_parameter("axis_z",axis_z)
    mat.set_shader_parameter("up",bed_up)
    mat.set_shader_parameter("blue",tint)
    mat.set_shader_parameter("transmitted",rim)
    mat.set_shader_parameter("striae",STRIAE)
    mat.set_shader_parameter("veils",VEILS)
    if cut>0.0:
        mat.set_shader_parameter("fractures",preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg"))
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("zoned",labels.has("zoned"))
    mat.set_shader_parameter("solar",solar)
    Inclusions.iron(mat,oxide)
    return mat
