## Crystal coordinates are in units of half the cube edge. Section each
## growth plane against all the others, then cut back the largest corners.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
enum Habit { CUBE, ELBA, OCTAHEDRON, HOPPER }
const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]

var center: Vector3
var frame: Basis
var radius: float
var habit: Habit
var open_frame := false
var wear: float
var planes: Array[Plane] = []
var axes: Array[int] = []
var faces: Array[PackedVector3Array] = []
var natural: int
var rng := RandomNumberGenerator.new()
var phase: float
var bevel: float
var growth: float
var cut: Vector4
var batch: Batch
var number: int
var start: int
var end: int

func _init(p: Vector3, basis: Basis, size: float, shape: Habit, age: float, key: int) -> void:
    center = p
    frame = basis
    radius = size
    habit = shape
    wear = clampf(age,0.0,1.0)
    rng.seed = key
    phase = rng.randf()
    bevel = rng.randf_range(0.006,0.013)+0.011*wear
    growth = rng.randf_range(0.75,1.23)
    _habit()
    natural = planes.size()
    for i in natural:
        faces.append(_section(i))
    var count := roundi(wear*rng.randf_range(3.0,7.0))
    for k in count:
        var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
        var depth := rng.randf_range(0.028,0.123)*(wear+0.33)
        _chip(n,depth)
        if depth>0.066:
            var turn := n.cross(AXES[n.abs().min_axis_index()]).normalized()
            _chip((n+turn*rng.randf_range(0.18,0.41)).normalized(),0.053)

func _plane(n: Vector3, d: float, axis: int) -> void:
    planes.append(Plane(n.normalized(),d/n.length()))
    axes.append(axis)

func _habit() -> void:
    # Each pair of opposite cubes has a different striation axis.
    # {210} gives twelve pentagons. Let {100} emerge by increasing
    # their distance until only the narrow, sloping lips remain.
    var q := rng.randf_range(0.41,0.61)
    var lip := rng.randf_range(0.021,0.071) + wear*rng.randf_range(0.012,0.092)
    var tip := rng.randf_range(1.253,1.44)
    for k in 3:
        var across := (k+1)%3
        for sign_a: float in [-1.0,1.0]:
            var n: Vector3 = AXES[k]*sign_a
            if habit != Habit.ELBA:
                _plane(n,tip if habit==Habit.OCTAHEDRON else 1.0,across)
            if habit != Habit.OCTAHEDRON and habit != Habit.HOPPER:
                for sign_b: float in [-1.0,1.0]:
                    var h: Vector3 = n + AXES[across]*sign_b*q
                    _plane(h,1.0 if habit==Habit.ELBA else 1.0+q-lip,across)
    var trim := rng.randf_range(0.087,0.22)+0.18*wear
    if habit == Habit.OCTAHEDRON:
        trim = rng.randf_range(1.518,1.627)
    cut = Vector4(1.0,q,1.0+q-lip,3.0-trim)
    if habit==Habit.ELBA:
        cut = Vector4(0.79,q,1.0,3.0)
    elif habit==Habit.OCTAHEDRON:
        cut = Vector4(0.71,0.0,tip,3.0-trim)
    elif habit==Habit.HOPPER:
        cut = Vector4(1.0,0.0,1.0,3.0-trim)
    if habit != Habit.ELBA:
        for i in 8:
            var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
            _plane(n,3.0-trim*rng.randf_range(0.987,1.013),i%3)

static func clip(poly: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var out := PackedVector3Array()
    if poly.size()<3:
        return out
    var prev := poly[-1]
    var before := limit.distance_to(prev)
    for point in poly:
        var after := limit.distance_to(point)
        if (before>0.000002)!=(after>0.000002):
            var q := prev.lerp(point,clampf(before/(before-after),0.0,1.0))
            if q.distance_squared_to(prev)>1e-10 and q.distance_squared_to(point)>1e-10:
                out.append(q)
        if after<=0.000002:
            out.append(point)
        prev = point
        before = after
    return out

func _section(i: int) -> PackedVector3Array:
    var p := planes[i]
    var origin := p.normal*p.d
    var t := (AXES[axes[i]] as Vector3).slide(p.normal).normalized()*2.2
    var s := p.normal.cross(t)
    var poly := PackedVector3Array([origin-t-s,origin+t-s,origin+t+s,origin-t+s])
    for j in planes.size():
        if j==i:
            continue
        poly = clip(poly,planes[j])
        if poly.size()<3:
            return PackedVector3Array()
    return poly

func _chip(n: Vector3, depth: float) -> void:
    var d := 0.0
    for polygon in faces:
        for p in polygon:
            d = maxf(d,n.dot(p))
    _plane(n,d-depth,n.abs().min_axis_index())
    for i in faces.size():
        faces[i] = clip(faces[i],planes[-1])
    faces.append(_section(faces.size()))

# Break a projecting vertex toward the camera. The two secondary planes
# expose the shoulders of the fracture and keep the clipped solid closed.
func strike(integ: int, side: float, strength: float) -> void:
    var incoming := frame.transposed()*Vector3(0.54*side,0.87,0.64).normalized()
    var corner := Vector3.ZERO
    for polygon in faces:
        for point in polygon:
            if point.dot(incoming)>corner.dot(incoming):
                corner = point
    var dir := corner.normalized().lerp(incoming,0.42).normalized()
    var tangent := dir.cross(AXES[dir.abs().min_axis_index()]).normalized()
    var depth := 0.145+0.004*(87-integ)
    if integ<70:
        depth = 0.52+0.01*(69-integ)
    if integ<50:
        depth = 1.03+0.007*(49-integ)
    depth *= strength
    # Keep a core below the cut, even on the short pentagonal habit.
    _chip(dir,minf(depth,corner.dot(dir)-0.165))
    _chip((dir+tangent*0.49).normalized(),depth*0.17)
    if integ<70:
        _chip((dir-tangent*0.32+dir.cross(tangent)*0.43).normalized(),depth*0.21)

func distance_to(point: Vector3) -> float:
    var p := frame.transposed()*(point-center)
    var d := -INF
    for plane in planes:
        d = maxf(d,plane.normal.dot(p)-plane.d*radius)
    return d

# Shared with young crystals and radial blades. CUSTOM0 contains the local
# direction across the grooves and the index of the reflecting solid.
# CUSTOM1 stores distance to the edge, crystal size and two growth offsets.
static func vertex(mesh: Batch, p: Vector3, n: Vector3, tint: Color, uv: Vector2,
        u: Vector3, index: int, dist: float, size: float, scale: float, offset: float) -> void:
    mesh.vertex(p,n,tint,uv)
    mesh.optical.append(u.x)
    mesh.optical.append(u.y)
    mesh.optical.append(u.z)
    mesh.optical.append(index)
    mesh.rotations.append(dist)
    mesh.rotations.append(size)
    mesh.rotations.append(scale)
    mesh.rotations.append(offset)

func _triangle(a: Vector3, b: Vector3, c: Vector3, tangent: Vector3, color: Color,
        offset: float, middle := false) -> void:
    var normal := (b-a).cross(c-a)
    if normal.length_squared()<1e-14:
        return
    normal = normal.normalized()
    var u := tangent.slide(normal)
    if u.length_squared()<0.0001:
        u = normal.cross(AXES[normal.abs().min_axis_index()])
    u = u.normalized()
    var v := normal.cross(u)
    var wn := frame*normal
    var wu := frame*u
    var reach := (a-b).cross(c-b).length()/a.distance_to(b) if middle else 0.0
    for pt: Vector3 in [a,c,b]:
        var uv := Vector2(pt.dot(u),pt.dot(v))
        vertex(batch,center+frame*pt*radius,wn,color,uv,wu,number,
                reach if pt==c else 0.0,radius,growth,offset)

func _join(prev: PackedVector3Array, inner: PackedVector3Array, u: Vector3,
        tint: Color, offset: float) -> void:
    for j in prev.size():
        _triangle(prev[j-1],prev[j],inner[j],u,tint,offset)
        _triangle(prev[j-1],inner[j],inner[j-1],u,tint,offset)

func _scale(poly: PackedVector3Array, origin: Vector3, factor: float, shift: Vector3) -> PackedVector3Array:
    var out := PackedVector3Array()
    for p in poly:
        out.append(origin.lerp(p,factor)+shift)
    return out

# A real recessed hopper. Every tread ends in a near-vertical riser.
# All rings close against their own outline, even after a corner breaks.
func _well(poly: PackedVector3Array, origin: Vector3, n: Vector3, u: Vector3,
        offset: float) -> PackedVector3Array:
    var count := rng.randi_range(4,7)
    var depth := rng.randf_range(0.37,0.57)
    var drift := (u*rng.randf_range(-0.15,0.15)+n.cross(u)*rng.randf_range(-0.15,0.15))
    var shift := Vector3.ZERO
    var rim := poly
    var opening := rng.randf_range(0.72,0.87)
    for j in count:
        var t := float(j)/count
        var f := opening*(1.0-t)+t*0.17+rng.randf_range(-0.025,0.025)
        var corner := _scale(poly,origin,f,shift+drift*t)
        var floor_level := 1.0-t*0.63
        _join(rim,corner,u,Color(phase,wear,0.16,floor_level),offset)
        shift -= n*depth/count
        var drop := _scale(poly,origin,f-0.034,shift+drift*t)
        _join(corner,drop,u,Color(phase,wear,0.38,0.63*floor_level),offset)
        rim = drop
    return rim

static func centroid(poly: PackedVector3Array) -> Vector3:
    var sum := Vector3.ZERO
    for p in poly:
        sum += p
    return sum/poly.size()

# Recover the same inset and lift as the planar faces in emit().
func coating() -> Facets:
    var host := Facets.new(center,frame,radius)
    for i in natural:
        var poly := faces[i]
        if poly.size()<3: continue
        var n := planes[i].normal
        var wide := n.abs()[n.abs().max_axis_index()]>0.999
        var shift := n*bevel*(0.39 if wide or habit==Habit.ELBA else 0.14)
        host.add(_scale(poly,centroid(poly),1.0-bevel,shift),n)
    return host

# Six open staircases join the outside to a reversed, smaller copy of
# the clipped shell. Both loops use the same cuts, including damage.
func _window(poly: PackedVector3Array, rim: PackedVector3Array, n: Vector3,
        u: Vector3, offset: float) -> void:
    var steps := rng.randi_range(4,6)
    var opening := rng.randf_range(0.82,0.89)
    var throat := rng.randf_range(0.42,0.51)
    for k in steps:
        var t := float(k)/steps
        var f := lerpf(opening,throat,t)
        var corner := _scale(poly,n,f,-n*(0.34*t))
        _join(rim,corner,u,Color(phase,wear,0.16,1.0-0.44*t),offset)
        var drop := _scale(poly,n,f-0.026,-n*(0.34*(k+1)/steps))
        _join(corner,drop,u,Color(phase,wear,0.38,0.77-0.37*t),offset)
        rim = drop
    var lip := _scale(poly,n,throat,-n*0.34)
    _join(rim,lip,u,Color(phase,wear,0.16,0.52),offset)
    var hole := _scale(poly,n,throat-0.016,-n*0.38)
    _join(lip,hole,u,Color(phase,wear,0.38,0.5),offset)
    _join(hole,_scale(poly,Vector3.ZERO,0.62,Vector3.ZERO),u,Color(phase,wear,0.38,0.42),offset)

func emit(mesh: Batch, index: int) -> void:
    batch = mesh
    number = index
    start = mesh.positions.size()
    for i in faces.size():
        var poly := faces[i]
        if poly.size()<3:
            continue
        var n := planes[i].normal
        var u: Vector3 = AXES[axes[i]]
        u = u.slide(n).normalized()
        var o := centroid(poly)
        var offset := rng.randf()
        var wide := n.abs()[n.abs().max_axis_index()]>0.999
        var shift := n*bevel*(0.39 if wide or habit==Habit.ELBA else 0.14)
        var flat := _scale(poly,o,1.0-bevel,shift)
        _join(poly,flat,u,Color(phase,wear,1.0,0.94),offset)
        o += shift
        var tint := Color(phase,wear,0.62 if i>=natural else 0.0,1.0)
        if open_frame:
            if wide and i<natural:
                _window(poly,flat,n,u,offset)
                continue
            # Close the inside of the corner bevels and fractures.
            for j in poly.size():
                _triangle(poly[j]*0.62,poly[j-1]*0.62,centroid(poly)*0.62,u,tint,offset,true)
        if wide and habit==Habit.HOPPER and i<natural:
            flat = _well(flat,o,n,u,offset)
            o = centroid(flat)
            tint.a = 0.27
        for j in flat.size():
            _triangle(flat[j-1],flat[j],o,u,tint,offset,true)
    end = mesh.positions.size()
    batch = null

static func bind(mat: ShaderMaterial, crystals: Array, up: Vector3) -> void:
    var solids := PackedVector4Array()
    var spins := PackedVector4Array()
    var cuts := PackedVector4Array()
    for i in 8:
        if i<crystals.size():
            var p: Vector3 = crystals[i].center
            var q: Quaternion = crystals[i].frame.get_rotation_quaternion()
            solids.append(Vector4(p.x,p.y,p.z,crystals[i].radius))
            spins.append(Vector4(q.x,q.y,q.z,q.w))
            cuts.append(crystals[i].cut)
        else:
            solids.append(Vector4.ZERO)
            spins.append(Vector4.ZERO)
            cuts.append(Vector4.ZERO)
    mat.set_shader_parameter("solids",solids)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("cuts",cuts)
    mat.set_shader_parameter("up",up)

static func metal(crystals: Array, up: Vector3, bed: Vector3, tone: float, film: bool) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/astra/pyrite_metal.gdshader")
    material.set_shader_parameter("etch",load("res://assets/astra/pyrite_etch.png"))
    material.set_shader_parameter("bed_tint",bed)
    material.set_shader_parameter("gold",tone)
    material.set_shader_parameter("peacock",film)
    bind(material,crystals,up)
    return material
