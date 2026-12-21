## {100} and {111} intergrowth. The half-spaces for a fresh chip are also
## available to the shader, so a broken edge has its own optical thickness.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Hull := preload("res://scripts/astra/alex_poly.gd")
const OCT := [Vector3(1,1,1),Vector3(-1,1,1),Vector3(1,-1,1),Vector3(1,1,-1)]
const MAX_BODIES := 10
const CUTS := 4

var shape := Hull.new()
var center: Vector3
var axes: Basis
var extent: Vector3
var intercept: float
var rough: float
var radius: float
var salt: int
var start: int
var stop: int
var scars := PackedVector4Array()
var kind := {}
var inner := Vector3.ZERO

func _init(at: Vector3, basis: Basis, r: float, limit: float, age: float,
        seed_v: int, stretch := Vector3.ONE) -> void:
    center = at
    axes = basis
    radius = r
    intercept = limit
    rough = age
    salt = seed_v
    # Keep the circumradius stable as the truncated octahedron becomes
    # a cubo-octahedron, then a cube with small triangular corners.
    var a := clampf(limit-1.0,0.0,1.0)
    var b := maxf(limit-2.0,0.0)
    extent = stretch*(r/sqrt(1.0+a*a+b*b))
    for n: Vector3 in OCT:
        shape.cut(n,limit)
        shape.cut(-n,limit)
    var rng := RandomNumberGenerator.new()
    rng.seed = salt
    if rng.randf()<0.27+0.69*age:
        var w := Vector3(rng.randf_range(-1,1),rng.randf_range(-0.74,1),rng.randf_range(-0.3,1)).normalized()
        chip(w,rng.randf_range(0.019,0.114)*age+0.012,0.36)

func local(p: Vector3) -> Vector3:
    return (axes.transposed()*(p-center))/extent

func world(p: Vector3) -> Vector3:
    return center+axes*(p*extent)

func section(n: Vector3, level: float, code: float) -> void:
    var count := shape.planes.size()
    shape.cut(n,level)
    if count==shape.planes.size(): return
    kind[count] = code
    if scars.size()<CUTS:
        var plane := shape.planes[-1]
        scars.append(Vector4(plane.normal.x,plane.normal.y,plane.normal.z,plane.d))

func clip_axis(direction: Vector3) -> Vector3:
    return ((axes.transposed()*direction)*extent).normalized()

func chip(direction: Vector3, depth: float, code := 0.56) -> void:
    var n := clip_axis(direction)
    var d := shape.support(n)
    section(n,d-depth,code)

func strike(integ: int, side: float, strength: float) -> void:
    if integ>=88: return
    var lost := 0.155 if integ>=70 else (0.405 if integ>=50 else 0.72)
    var blow := Vector3(side*0.47,0.97,0.61).normalized()
    chip(blow,lost*strength)
    if integ<70:
        chip(Vector3(-side*0.83,0.41,0.74),lost*strength*0.63)
    if integ<50:
        chip(Vector3(side*0.18,0.26,1),0.38*strength)

# Planar fans keep vertex zero at the centre for the common film tool.
# The shared perimeter is recessed by the same amount on adjacent faces.
func emit(batch: Batch, id: int) -> void:
    start = batch.positions.size()
    batch.origin = center
    batch.frame = axes.scaled_local(extent)
    batch.rotation = axes.get_rotation_quaternion()
    batch.scale = 1.0
    batch.height = intercept
    var rng := RandomNumberGenerator.new()
    rng.seed = salt ^ 0xb490f
    var common := rng.randf()
    var uv := Vector2(id,common)
    var bevel := rng.randf_range(0.009,0.023)+0.014*rough
    var inset := 0.245*bevel
    var centre := Vector3.ZERO
    var total := 0
    for ring: PackedVector3Array in shape.faces:
        for p in ring:
            centre += p
            total += 1
    if total==0: return
    inner = centre/total
    for j in shape.faces.size():
        var phase := rng.randf()
        var poly := shape.faces[j]
        if poly.size()<3: continue
        var mid := Hull.mean(poly)
        var code: float = kind.get(j,0.13 if j<6 else 0.0)
        var c := Color(phase,rough,code,0.0)
        var scale_v := minf(1.0,sqrt(mid.distance_squared_to(poly[0]))*2.9)
        var step := minf(0.24,bevel/maxf(scale_v,0.022))
        var cracked := code>0.3
        var axis := shape.planes[j].normal
        var n := axes*(axis/extent).normalized()
        for k in poly.size():
            var a := poly[k]
            var b := poly[k-1]
            var p := a.lerp(mid,step)
            var q := b.lerp(mid,step)
            if cracked:
                _cleavage(batch,mid,p,q,axis,c,uv,scale_v)
            else:
                _fan(batch,mid,p,q,n,c,uv)
            var pa := a.lerp(inner,inset)
            var pb := b.lerp(inner,inset)
            var edge := Color(phase,rough,0.94,0.0)
            _wall(batch,q,p,pa,edge,uv)
            _wall(batch,q,pa,pb,edge,uv)
    stop = batch.positions.size()

func _fan(batch: Batch, a: Vector3, b: Vector3, c: Vector3, n: Vector3,
        tint: Color, uv: Vector2) -> void:
    var middle := tint
    middle.a = 1.0
    batch.local_vertex(a,n,middle,uv)
    batch.local_vertex(b,n,tint,uv)
    batch.local_vertex(c,n,tint,uv)

func _wall(batch: Batch, a: Vector3, b: Vector3, c: Vector3,
        tint: Color, uv: Vector2) -> void:
    var cross := ((c-a)*extent).cross((b-a)*extent)
    if cross.length_squared()<1e-22: return
    var side := axes*cross.normalized()
    batch.local_vertex(a,side,tint,uv)
    batch.local_vertex(b,side,tint,uv)
    batch.local_vertex(c,side,tint,uv)

# Broken surfaces step down through nested shallow shells. Every spoke
# shares its displaced endpoint with its two neighbours.
func _cleavage(batch: Batch, mid: Vector3, p: Vector3, q: Vector3, axis: Vector3,
        tint: Color, uv: Vector2, width: float) -> void:
    var a := p
    var b := q
    var offset := 0.0
    tint.a = 0.48
    for level: float in [0.88,0.81,0.52,0.475,0.27]:
        offset += width*(0.012 if level==0.81 or level==0.475 else 0.003)
        var u := mid.lerp(p,level)-axis*offset
        var v := mid.lerp(q,level)-axis*offset
        _wall(batch,u,a,b,tint,uv)
        _wall(batch,u,b,v,tint,uv)
        a = u
        b = v
    _wall(batch,mid-axis*(offset+0.009*width),a,b,tint,uv)

# A little crystal still has eight distinct faces and its own aspect ratio.
# These outgrowths need neither the clipping pass nor a separate draw call.
static func grain(batch: Batch, id: int, p: Vector3, turn: Basis, span: Vector3,
        age: float, roll: float) -> void:
    batch.origin = p
    batch.frame = turn.scaled_local(span)
    batch.rotation = turn.get_rotation_quaternion()
    batch.height = 1.0
    batch.scale = 1.0
    var uv := Vector2(id,roll)
    for h in 8:
        var x := 1.0 if (h&1)==0 else -1.0
        var y := 1.0 if (h&2)==0 else -1.0
        var z := 1.0 if (h&4)==0 else -1.0
        var n := turn*(Vector3(x,y,z)/span).normalized()
        var tint := Color(fposmod(roll+0.383*h,1.0),age,0.0,0.22)
        var u := Vector3(x,0,0)
        var v := Vector3(0,y,0)
        batch.local_vertex(Vector3(0,0,z),n,tint,uv)
        batch.local_vertex(u if x*y*z<0 else v,n,tint,uv)
        batch.local_vertex(v if x*y*z<0 else u,n,tint,uv)
