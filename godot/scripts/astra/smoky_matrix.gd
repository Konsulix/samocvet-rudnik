## A torn block of country rock. All fracture triangles share their displaced
## edge vertices, from the sloping ledge down to the last splinter of the keel.
extends RefCounted

const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const MARBLE := "res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"
const RELIEF := "res://assets/textures/marble_cliff_05/marble_cliff_05_nor_gl_1k.jpg"
const GRANITE := "res://assets/textures/rock_04/rock_04_diff_1k.jpg"

var batch := Batch.new()
var rng := RandomNumberGenerator.new()
var plan: Layout
var rough := FastNoiseLite.new()
var points := PackedVector3Array()
var depths := PackedFloat32Array()
var actual := PackedVector3Array()
var cracks := PackedFloat32Array()
var splits := {}
var facets := PackedInt32Array()
var freshness := PackedFloat32Array()
var top_rim := PackedVector2Array()

func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _point(p: Vector2,depth: float) -> int:
    var v := Vector3(p.x,-plan.thickness*depth,p.y)
    points.append(v)
    depths.append(depth)
    var ridge := rough.get_noise_3dv(v)
    var cross := rough.get_noise_3dv(1.48*v+Vector3(23,1.3,-4.7))
    var slip := rough.get_noise_3dv(3.21*v+Vector3(0,0,9.3))
    var grain := rough.get_noise_3dv(v*6.92)
    var shift := Vector2(0.043*cross+0.007*slip,0.037*ridge-0.006*slip)
    var waviness := 0.054*ridge + 0.017*cross + 0.016*slip + 0.004*grain
    var lip := smoothstep(0.0,0.4,depth)
    var q := p+shift*(0.62+lip*0.5)
    var y := plan.top(q)+v.y + waviness*(0.64+0.34*lip)
    actual.append(Vector3(q.x,y,q.y))
    cracks.append(clampf(0.58+0.36*slip+0.28*grain+0.28*ridge,0.0,1.0))
    return points.size()-1

func _split(a: int,b: int) -> int:
    var key := Vector2i(mini(a,b),maxi(a,b))
    if splits.has(key): return splits[key]
    var p := (points[a]+points[b])*0.5
    var index := _point(Vector2(p.x,p.z),(depths[a]+depths[b])*0.5)
    splits[key] = index
    return index

func _divide(a: int,b: int,c: int,level: int,new_break: float) -> void:
    if level>0:
        var ab := _split(a,b)
        var bc := _split(b,c)
        var ca := _split(c,a)
        _divide(a,ab,ca,level-1,new_break)
        _divide(ab,b,bc,level-1,new_break)
        _divide(ca,bc,c,level-1,new_break)
        _divide(ab,bc,ca,level-1,new_break)
        return
    facets.append(a)
    facets.append(b)
    facets.append(c)
    freshness.append(new_break)

func _quad(a: int,b: int,c: int,d: int,fresh: float) -> void:
    if rng.randf()<0.5:
        _divide(a,b,c,4,fresh)
        _divide(a,c,d,4,fresh)
    else:
        _divide(a,b,d,4,fresh)
        _divide(b,c,d,4,fresh)

func _block() -> void:
    var count := rng.randi_range(8,12)
    var shelves: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),
            PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
    var rotation := _range(-0.45,0.45)
    var slip := Vector2(_range(-0.24,0.24),_range(-0.16,0.16))
    var exponent := _range(0.67,1.04)
    var drop := Vector2(_range(-0.24,0.24),_range(-0.22,0.22))
    var peak := _point(slip*0.26,0.0)
    var keel := _point(1.47*slip,_range(1.04,1.41))
    for k in count:
        var a := TAU*(k+_range(-0.206,0.206))/count+rotation
        var unit := Vector2(cos(a),sin(a))
        var outline := Vector2(pow(absf(unit.x),exponent)*signf(unit.x),
                pow(absf(unit.y),exponent)*signf(unit.y))
        var p := outline*plan.size*_range(0.918,1.075)
        top_rim.append(p)
        var tilt := unit.dot(drop)
        var jag := _range(0.57,1.05)
        shelves[0].append(_point(p*_range(0.39,0.66),0))
        shelves[1].append(_point(p,_range(-0.048,0.10)))
        shelves[2].append(_point(p*_range(0.87,1.075)+slip*0.28,_range(0.14,0.37)+0.29*tilt))
        shelves[3].append(_point(p*jag+slip*0.76,_range(0.59,0.91)+tilt))
        shelves[4].append(_point(p*jag*_range(0.32,0.86)+slip,_range(0.94,1.15)+tilt))
    for k in count:
        # Clockwise when seen from outside. Preserve the parent winding on
        # tiny overhangs, where an outward radial test would flip triangles.
        _divide(peak,shelves[0][k-1],shelves[0][k],4,0.0)
        for level in 4:
            var u := shelves[level]
            var v := shelves[level+1]
            var fresh := 0.0
            if level==1: fresh = _range(0.04,0.61)
            if level>1: fresh = _range(0.33,1.0)
            _quad(u[k-1],v[k-1],v[k],u[k],fresh)
        _divide(keel,shelves[4][k],shelves[4][k-1],4,_range(0.29,0.85))

func _assemble() -> void:
    for k in freshness.size():
        var i := facets[k*3]
        var j := facets[k*3+1]
        var l := facets[k*3+2]
        var normal := (actual[l]-actual[i]).cross(actual[j]-actual[i])
        if normal.length_squared()<1e-18: continue
        normal = normal.normalized()
        for v in [i,j,l]:
            batch.vertex(actual[v],normal,Color(clampf(1.0-depths[v]*0.69,0,1),
                    freshness[k],cracks[v]),Vector2(depths[v],0))

func make(seed_v: int,layout: Layout) -> void:
    plan = layout
    rng.seed = seed_v ^ 0x6451d6b7
    rough.seed = rng.randi_range(1,2100000000)
    rough.noise_type = FastNoiseLite.TYPE_SIMPLEX
    rough.fractal_octaves = 2
    rough.frequency = _range(2.48,3.54)
    _block()
    _assemble()

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/smoky_matrix.gdshader")
    mat.set_shader_parameter("bedrock",load(MARBLE))
    mat.set_shader_parameter("relief",load(RELIEF))
    mat.set_shader_parameter("granite",load(GRANITE))
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("lithology",plan.rock)
    var contacts := PackedVector4Array()
    var axes := PackedVector4Array()
    for i in plan.leaders:
        var cut := plan.prisms[i]
        var p := cut.origin
        var d := cut.frame.y
        contacts.append(Vector4(p.x,p.y,p.z,cut.radius))
        axes.append(Vector4(d.x,d.y,d.z,(cut.height-0.89)*cut.radius))
    for p in plan.pockets:
        var base := plan.bed(p)
        contacts.append(Vector4(base.x,base.y,base.z,0.148))
        axes.append(Vector4(0,1,0,0.138))
    if plan.guest!=Layout.Guest.NONE:
        var guest := plan.bed(plan.visitor)
        contacts.append(Vector4(guest.x,guest.y,guest.z,0.219))
        axes.append(Vector4(0,1,0,0.14))
    contacts.resize(18)
    axes.resize(18)
    mat.set_shader_parameter("contacts",contacts)
    mat.set_shader_parameter("axes",axes)
    return mat
