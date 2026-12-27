## A torn block of country rock. All cut planes refer to the unweathered
## block. Splitting a long shared edge always yields the same displaced points.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const DIFF := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg")
const BUMP := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_nor_gl_1k.jpg")
const TONES := [
    [Color("b9a591"),Color("88654a"),Color("652c1b")],
    [Color("96a79e"),Color("536f65"),Color("60382a")],
    [Color("ba9482"),Color("834739"),Color("532924")]]
static var program := load("res://shaders/astra/hematite_host.gdshader") as Shader

var rock := Batch.new()
var rng := RandomNumberGenerator.new()
var rip := FastNoiseLite.new()
var chip := FastNoiseLite.new()
var plan: Roll
var level: float
var width: float
var depth: float
var centre: Vector3
var axes: Basis
var stain := Vector3.ZERO
var _point_cache := {}
var _step := 0.045
var _length := Vector3.ONE
var _origin := Vector3.ZERO
var _frame := Basis.IDENTITY
var _base := Vector3.ZERO
var _fault := Plane()
var _face := Color.WHITE
var _drift := Vector3.ONE
var _edges: Array[Vector3] = []
var _normals: Array[Vector3] = []

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func _init(sd: int, roll: Roll, top: float) -> void:
    plan = roll
    level = top
    rng.seed = sd ^ 0x15631b6a
    rip.seed = rng.randi()
    rip.frequency = f(2.1,3.8)
    rip.noise_type = FastNoiseLite.TYPE_SIMPLEX
    rip.fractal_type = FastNoiseLite.FRACTAL_FBM
    rip.fractal_octaves = 3
    chip.seed = rng.randi()
    chip.frequency = 17.0
    chip.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    chip.fractal_type = FastNoiseLite.FRACTAL_RIDGED
    chip.fractal_octaves = 3
    _drift = Vector3(f(-5,5),f(-5,5),f(-5,5))
    var lead := roll.hand
    width = f(0.77,1.01)
    if plan.form == Roll.Form.PLUME: width *= 0.84
    if plan.form == Roll.Form.ASCENT: width *= 0.79
    depth = f(0.48,0.61)
    var thickness := f(0.19,0.32)
    match String(plan.rock.kind):
        "compact":
            width *= 0.84
            depth *= 0.87
        "medium":
            width *= 1.01
            depth *= 1.16
        "wide":
            width *= 1.19
            depth *= 1.54
            thickness *= 0.89
    centre = Vector3(f(-0.13,0.13),level-thickness*0.68,f(-0.09,0.063))
    var normal := Vector3(f(-0.28,0.21),1.0,f(0.01,0.34)).normalized()
    var x := normal.cross(Vector3.BACK).normalized().rotated(normal,f(-0.27,0.28))
    axes = Basis(x,normal,x.cross(normal))
    _base = centre
    var across := axes.x.rotated(axes.y,1.26*plan.phase-0.64)
    across = across.rotated(axes.z,0.71*plan.shade-0.42)
    _fault = Plane(across,centre+axes.x*(0.13+0.29*plan.shade)*lead*width)
    # Resolve the silhouette and landings here. The smaller fractures
    # already have a separate, full-resolution normal map.
    var spacing := clampf(0.052*sqrt(width*depth/0.43),0.052,0.076)
    _block(centre,axes,Vector3(width,thickness,depth),spacing)
    # At the foot one fracture runs on into an exposed tongue. A second,
    # thinner slab is sometimes still wedged between the two pieces.
    var side := lead if rng.randf()<0.57 else -lead
    var lip := centre+axes*Vector3(width*side*f(0.24,0.56),-thickness*f(0.08,0.53),depth*f(0.38,0.74))
    var frame := axes.rotated(axes.z,side*f(-0.43,0.34)).rotated(axes.x,f(-0.58,0.09))
    var size := Vector3(width*f(0.34,0.64),thickness*f(0.47,0.81),depth*f(0.4,0.76))
    _block(lip,frame,size,spacing)
    if rng.randf() < 0.73:
        var heel := centre+axes*Vector3(width*f(0.28,0.56)*-side,-thickness*f(0.35,0.7),depth*f(-0.55,0.18))
        var back := axes.rotated(axes.x,f(-0.39,0.26)).rotated(axes.z,side*f(0.09,0.46))
        _block(heel,back,Vector3(width*f(0.31,0.53),thickness*0.69,depth*f(0.4,0.76)),spacing*1.21)
    _point_cache.clear()
    var crust: Color = TONES[plan.host][1].srgb_to_linear()
    stain = Vector3(crust.r,crust.g,crust.b)*0.69

func material(field: RefCounted) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = program
    mat.set_shader_parameter("boulder",DIFF)
    mat.set_shader_parameter("fractures",BUMP)
    mat.set_shader_parameter("fresh",TONES[plan.host][0])
    mat.set_shader_parameter("rind",TONES[plan.host][1])
    mat.set_shader_parameter("ochre",TONES[plan.host][2])
    mat.set_shader_parameter("strata",axes.y)
    var n := _fault.normal
    mat.set_shader_parameter("fault",Vector4(n.x,n.y,n.z,-_fault.d))
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("level",level)
    field.bind(mat)
    return mat

# A plane of the block clipped against all the others.
func _facet(planes: Array[Plane], index: int) -> PackedVector3Array:
    var here := planes[index]
    var c := here.normal*here.d
    var x := here.normal.cross(Vector3.BACK if absf(here.normal.z)<0.89 else Vector3.UP).normalized()*4.1
    var y := here.normal.cross(x)
    var polygon := PackedVector3Array([c-x-y,c+x-y,c+x+y,c-x+y])
    for j in planes.size():
        if j==index: continue
        if polygon.size()<3: break
        var clip := planes[j]
        var region := PackedVector3Array()
        var a := polygon[-1]
        var da := clip.distance_to(a)
        for b in polygon:
            var db := clip.distance_to(b)
            if (db>0.0)!=(da>0.0):
                region.append(a.lerp(b,da/(da-db)))
            if db<=0.0: region.append(b)
            a = b
            da = db
        polygon = region
    return polygon

func _block(pos: Vector3, basis: Basis, size: Vector3, spacing: float) -> void:
    _step = spacing*spacing
    _origin = pos
    _length = size
    _frame = basis
    var planes: Array[Plane] = []
    for layer in 3:
        var count := rng.randi_range(7,10) if layer==0 else rng.randi_range(5,7)
        var start := f(-PI,PI)
        for i in count:
            var a := start+TAU*(i+f(-0.24,0.23))/count
            var slope := f(-0.32,0.3)
            if layer==1: slope = f(0.56,1.52)
            if layer==2: slope = f(-1.75,-0.5)
            var dir := Vector3(sin(a),slope,cos(a)).normalized()
            var reach := f(0.82,1.19) if layer>0 else f(0.81,1.08)
            planes.append(Plane(dir,reach))
    planes.append(Plane(Vector3(f(-0.27,0.27),1.0,f(-0.34,0.24)).normalized(),f(0.67,0.94)))
    planes.append(Plane(Vector3(f(-0.51,0.38),-1.0,f(-0.73,0.58)).normalized(),f(0.64,1.05)))
    for i in planes.size():
        var poly := _facet(planes,i)
        if poly.size()<3: continue
        var avg := Vector3.ZERO
        var n := (_frame*(planes[i].normal/_length)).normalized()
        for j in poly.size():
            poly[j] = _origin+_frame*(poly[j]*_length)
            avg += poly[j]
        avg /= poly.size()
        var old := clampf(0.56+0.23*n.y+f(-0.09,0.10),0.02,1.0)
        _face = Color(old,f(0.31,0.68),clampf(0.25+n.y*0.7,0.0,1.0),1.0)
        var middle := _erode(avg)
        var last := _erode(poly[-1])
        for j in poly.size():
            var next := _erode(poly[j])
            _split(avg,poly[j-1],poly[j],n,middle,last,next)
            last = next

func _erode(p: Vector3) -> Vector3:
    var key := p.snapped(Vector3.ONE*0.00004)
    if _point_cache.has(key): return _point_cache[key]
    var large := rip.get_noise_3dv(p*Vector3(1.0,1.54,1.0))
    var grains := chip.get_noise_3dv(p)
    var ledge := rip.get_noise_3dv(p*Vector3(1.74,4.1,1.45)+_drift)
    var direction := ((p-_base)*Vector3(1,1.4,1)).normalized()
    # Splitting along the grain leaves shallow ledges in the crust.
    var seam := (p-_base).dot(axes.y)+0.029*large
    var split := smoothstep(-0.081,-0.048,seam)-smoothstep(-0.043,0.023,seam)
    var step := _fault.distance_to(p)+0.031*large+0.014*ledge
    var notch := 1.0-smoothstep(0.0,0.061,absf(step))
    var q := p+direction*(0.047*large+0.011*grains+0.009*ledge-0.021*split-0.039*notch)
    q += axes.y*(0.013*ledge+0.004*grains+0.019*(smoothstep(-0.02,0.026,step)-0.5))
    _point_cache[key] = q
    return q

# Carry both the original and the eroded triangle down the recursion.
# Only the new midpoint needs a displacement lookup at each split.
func _split(a: Vector3, b: Vector3, c: Vector3, n: Vector3, u: Vector3, v: Vector3, w: Vector3) -> void:
    var ab := a.distance_squared_to(b)
    var bc := b.distance_squared_to(c)
    var ca := c.distance_squared_to(a)
    if maxf(ab,maxf(bc,ca)) > _step:
        if ab>=bc and ab>=ca:
            var p := (a+b)*0.5
            var q := _erode(p)
            _split(a,p,c,n,u,q,w)
            _split(p,b,c,n,q,v,w)
        elif bc>=ca:
            var p := (b+c)*0.5
            var q := _erode(p)
            _split(b,p,a,n,v,q,u)
            _split(p,c,a,n,q,w,u)
        else:
            var p := (c+a)*0.5
            var q := _erode(p)
            _split(c,p,b,n,w,q,v)
            _split(p,a,b,n,q,u,v)
        return
    var flat := (v-u).cross(w-u)
    if flat.length_squared()<1e-17: return
    flat = flat.normalized()
    var normal := n.lerp(flat,0.68).normalized()
    var tone := Color(_face.r,_face.g,_face.b,clampf(0.57+0.43*flat.dot(n),0.3,1.0))
    # Keep the projection frame of the parent face across eroded triangles.
    var local := ((a+b+c)/3.0-_origin)/_length
    var sweep := n.lerp(local.normalized(),0.67).normalized()
    var projection := Vector2(sweep.x,sweep.y)
    rock.vertex(u,normal,tone,projection)
    rock.vertex(w,normal,tone,projection)
    rock.vertex(v,normal,tone,projection)
    if normal.y > -0.07 and normal.z > -0.24 and u.y>level-0.21:
        _edges.append((u+v+w)/3.0)
        _normals.append(normal)

func seat(aim: Vector3) -> Array:
    var best := INF
    var found := [centre,axes.y]
    for i in _edges.size():
        var value := _edges[i].distance_squared_to(aim)-0.02*_normals[i].y
        if value<best:
            best = value
            found = [_edges[i],_normals[i]]
    return found
