## Separate, later growth on the shoulders of the deposit. A point starts
## on a real piece of rock or enamel even when the seam slopes away below it.
extends RefCounted

const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const K := Bed.SCALE
const PLANES := 20
const MAX_POINTS := 32

var sites: Sites
var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var cuts := Image.create_empty(PLANES,MAX_POINTS,false,Image.FORMAT_RGBAF)
var count := 0
var base: Vector3
var normal: Vector3
var across: Vector3
var away: Vector3
var axis: Vector3
var target: Vector3
var side: float
var width: float

static func choose(sd: int, chips: Dictionary, quartz: bool) -> String:
    var draw := RandomNumberGenerator.new()
    draw.seed = sd ^ 0x7d80b93e
    var u := draw.randf()
    if u<0.177 and quartz:
        chips["quartz"] = "Quartz"
        return "quartz"
    return ""

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int, survey: Sites, avoid: Vector3, kind: String) -> void:
    sites = survey
    rng.seed = sd ^ 0x453cb7f0
    side = sites.bed.hand
    if absf(avoid.x)>0.26: side = -signf(avoid.x)
    elif rng.randf()<0.5: side *= -1.0
    width = _f(0.223,0.323)
    var host := "rock" if rng.randf()>0.14 else "ore"
    var pick := sites.shoulder(host,side,avoid,width*1.41)
    base = pick[0]
    normal = pick[1]
    across = (Vector3.RIGHT-normal*normal.x).normalized()
    if absf(normal.x)>0.96: across = normal.cross(Vector3.UP).normalized()
    across = across.rotated(normal,_f(-0.74,0.74))
    away = normal.cross(across)
    axis = (normal*0.49+Vector3.UP*_f(0.58,1.14)+Bed.VIEW*0.15+Vector3.RIGHT*_f(0.19,0.53)*side).normalized()
    if axis.dot(normal)<0.31: axis = (normal+axis).normalized()
    target = base
    if kind=="quartz": _quartz()

# Reproject the scatter disk on both surfaces. Skip a satellite across
# a void or too far inside a cleft, keeping the druse in a single group.
func _root(shift: Vector3) -> Array:
    var p := base+shift
    var start := (p+normal*0.35)*K
    var end := (p-normal*0.35)*K
    var result := []
    var distance := INF
    for tm: TriangleMesh in [sites.bed.skin,sites.bed.deposit]:
        var hit := tm.intersect_segment(start,end)
        if hit.is_empty(): continue
        var here: Vector3 = hit.position/K
        var n: Vector3 = hit.normal
        var depth := (p-here).dot(normal)
        if depth>=distance or n.dot(normal)<0.21: continue
        distance = depth
        result = [here,n]
    if absf(distance)>0.067+0.79*shift.length(): return []
    return result

func _record(gem: Facets) -> void:
    # Each row contains the actual bevelled crystal's supporting planes,
    # including a late chip. The ray only tests faces of its own point.
    assert(count<MAX_POINTS and gem.planes.size()<=PLANES)
    for i in gem.planes.size():
        var cut := gem.planes[i]
        cuts.set_pixel(i,count,Color(cut.normal.x,cut.normal.y,cut.normal.z,cut.d))
    var uv := Vector2(count,gem.planes.size())
    for i in range(batch.film.size(),batch.positions.size()):
        batch.film.push_back(uv)
    count+=1

func _quartz() -> void:
    var length := width*_f(1.37,1.97)
    var rad := length*_f(0.175,0.254)
    var many := rng.randi_range(17,30)
    var angle := _f(0.0,TAU)
    var openness := _f(0.39,1.15)
    for i in many:
        var a := angle+2.39996323*i+_f(-0.16,0.16)
        var r := sqrt(float(i)/many)
        var offset := across*cos(a)+away*(sin(a)*_f(0.49,0.87))
        var anchor := [base,normal] if i==0 else _root(offset*r*width)
        if anchor.is_empty(): continue
        var n: Vector3 = anchor[1]
        var p: Vector3 = anchor[0]
        var scale := 1.0 if i==0 else (1.0-0.58*r)*_f(0.38,1.18)
        var h := length*scale
        var radius := rad*scale*_f(0.75,1.26)
        var d := (axis+n*0.28+offset*r*openness+away*_f(-0.23,0.23)).normalized()
        if d.dot(n)<0.32: d = (d+n*0.92).normalized()
        var foot := p-d*radius*0.71
        var roll := _f(0,TAU)
        var gem := Facets.new(foot,Quartz.basis(d,roll),radius)
        var tint := Color(_f(0.19,1.0),rng.randf(),_f(0.49,1.0))
        var fractures: Array[Plane] = []
        if rng.randf()<0.16+0.107*sites.bed.age:
            var plane := Vector3(_f(-0.68,0.68),1,_f(-0.84,0.84)).normalized()
            var high := (h/radius+0.71)*_f(0.52,0.92)
            fractures.append(Plane(plane,high*plane.y))
        var tip := Quartz.grow(batch,rng,foot,d,h+radius*0.71,radius,roll,tint,true,false,gem,fractures)
        if i==0: target = p.lerp(tip,0.74)
        _record(gem)

func add(root: Node3D, kind: String, host: ShaderMaterial, blue: ShaderMaterial, targets: Dictionary) -> float:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/chrysocolla_companion.gdshader")
    mat.set_shader_parameter("boundaries",ImageTexture.create_from_image(cuts))
    sites.bed.bind(mat)
    batch.finish(root,kind.capitalize(),mat,"crystal")
    sites.include(kind,batch.positions)
    var p := sites.bed.frame.transposed()*base
    var patch := Vector4(p.x,p.y,p.z,width)
    host.set_shader_parameter("accessory",patch)
    blue.set_shader_parameter("accessory",patch)
    targets[kind] = [target,kind,0.165]
    return batch.volume()
