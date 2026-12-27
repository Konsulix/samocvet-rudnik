## Physical half spaces and the corresponding optical description.
## In local coordinates each crystal is constrained by six pairs of
## opposite planes and two accidental, independent cleavage surfaces.
extends RefCounted

const Hull = preload("res://scripts/astra/rhodo_hull.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const LIMIT := 64
const ASSETS := "res://assets/astra/rhodo_"
var glass := Batch.new()
var rng := RandomNumberGenerator.new()
var planes := PackedVector4Array()
var sites := PackedVector4Array()
var spins := PackedVector4Array()
var anchors := PackedVector3Array()
var normals := PackedVector3Array()
var shade := 0.0
var wear := 0.0
var density := 1.0

func start(number: int, manganese: float) -> void:
    rng.seed = number
    shade = manganese
    wear = rng.randf_range(0.18,0.82)
    density = rng.randf_range(0.87,1.14)

# The displayed face is a rhombus in local XY. The third edge leans
# into the acute corner. Off-axis truncations share its reciprocal frame.
func rhomb(skew: float, aspect: Vector3) -> RefCounted:
    var h := Hull.new()
    var lattice := Basis(Vector3(1,skew,0).normalized()*aspect.x,
            Vector3(skew,1,0).normalized()*aspect.y,Vector3(0.243,0.243,1).normalized()*aspect.z)
    var g := lattice.inverse().transposed()
    h.pair(g.x)
    h.pair(g.y)
    h.pair(g.z)
    h.pair((g.x-g.y)/rng.randf_range(1.81,1.99))
    h.pair((g.x-g.z)/rng.randf_range(1.82,1.99))
    h.pair((g.y-g.z)/rng.randf_range(1.80,1.99))
    return h

# Alternating steeper and shallower ridges give each tooth a zigzag
# girdle. All twelve faces run into two distinct termination points.
func tooth(height: float, girth: float, skew: float) -> RefCounted:
    var h := Hull.new()
    for i in 3:
        for sign_v in [-1.0,1.0]:
            var a: float = i*TAU/3.0+sign_v*skew
            h.pair(Vector3(cos(a),1.0/height,sin(a)/girth))
    return h

func add(hull: RefCounted, center: Vector3, orient: Basis, size: float, key := 0.0) -> int:
    var i := sites.size()
    assert(i<LIMIT)
    var spin := orient.get_rotation_quaternion()
    var weather := clampf(wear+rng.randf_range(-0.15,0.20),0.03,1.0)
    var seed_value := rng.randf_range(0.1,0.94)
    var variation := Color(seed_value,weather,key,rng.randf())
    var edge := rng.randf_range(0.008,0.021)*(1.12+0.59*weather)
    if hull.corners.is_empty(): hull.intersect()
    var length_max := 0.0
    var best_normal := Vector3.ZERO
    var best_score := -INF
    var target := Vector3.ZERO
    for k in 6:
        var cut: Plane = hull.cuts[k*2]
        var dir := cut.normal/cut.d
        planes.append(Vector4(dir.x,dir.y,dir.z,0.0))
    for p: Vector3 in hull.corners: length_max = maxf(length_max,p.length())
    for k in 2:
        # Prefer chipping prominent upper points. A nearly perfect
        # specimen has vestigial breaks in place of large scars.
        var v := Vector3(rng.randf_range(-1,1),rng.randf_range(-0.63,1.0),rng.randf_range(-0.39,1.0))
        v = (orient.transposed()*v).normalized()
        var how := rng.randf_range(0.017,0.267)*weather
        if rng.randf()<0.18: how *= 0.13
        var distance: float = hull.support(v)*(1.0-how)
        hull.cut(v,distance)
        planes.append(Vector4(v.x,v.y,v.z,distance))
    hull.intersect(edge)
    for k in hull.faces.size():
        var poly: PackedVector3Array = hull.faces[k]
        if poly.size()<3: continue
        var normal: Vector3 = orient*hull.cuts[k].normal
        var mid := Vector3.ZERO
        var area := Vector3.ZERO
        for j in poly.size():
            mid += poly[j]
            area += poly[j].cross(poly[j-1])
        mid /= poly.size()
        var score := area.length()*(0.78*normal.z+0.4*normal.y+0.14)
        if score>best_score:
            target = center+orient*mid*size+normal*size*edge
            best_score = score
            best_normal = normal
    anchors.append(target)
    normals.append(best_normal)
    glass.frame = orient
    glass.rotation = spin
    glass.origin = center
    glass.scale = size
    glass.height = length_max
    hull.emit(glass,edge,Vector2(i,size),variation)
    sites.append(Vector4(center.x,center.y,center.z,size))
    spins.append(Vector4(-spin.x,-spin.y,-spin.z,spin.w))
    planes[8*i].w = length_max*size
    return i

func finish(root: Node3D, bed: RefCounted, atlas: Texture2D) -> void:
    if sites.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/rhodochrosite.gdshader")
    bed.bind(mat,atlas)
    mat.set_shader_parameter("mist",load(ASSETS+"mist.png"))
    mat.set_shader_parameter("skin",load(ASSETS+"skin.png"))
    mat.set_shader_parameter("site_count",sites.size())
    planes.resize(8*LIMIT)
    sites.resize(LIMIT)
    spins.resize(LIMIT)
    mat.set_shader_parameter("planes",planes)
    mat.set_shader_parameter("sites",sites)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("grade",shade)
    mat.set_shader_parameter("density",density)
    glass.finish(root,"Carbonate",mat,"crystal")
