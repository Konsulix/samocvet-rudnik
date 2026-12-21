## Coarse mica books, broken quartz and young garnets in pockets of
## the schist. Use the same glass as the parent stones for the young.
extends RefCounted

const Grains := preload("res://scripts/astra/common/grains.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Schist := preload("res://scripts/astra/garnet_schist.gd")
const Sites := preload("res://scripts/astra/garnet_sites.gd")
enum Kind { BIOTITE, MUSCOVITE, QUARTZ, KYANITE, ROSE, POINTS, DRUZY, SILVER }
const SEED_CUT := 1.825

var bed: Schist
var sites: Sites
var gems: Array[Crystal]
var rng := RandomNumberGenerator.new()
var grains := Batch.new()
var tumble := PackedVector3Array()
var children := PackedVector4Array()
var clearings: Array[Vector2] = []

func _init(seed_v: int, schist: Schist, hosts: Array[Crystal], ledges: Sites) -> void:
    rng.seed = seed_v ^ 0x5c13cf4
    bed = schist
    sites = ledges
    var life = load("res://scripts/astra/our_life.gd")
    var kinds: Array = life.kinds if life.forced else life.roll(seed_v)
    if "fern" in kinds or "fronds" in kinds: _reserve_ferns()

    gems = hosts
    var pattern := Crystal.new(Vector3.ZERO,Basis.IDENTITY,1.0,SEED_CUT,0.0,rng)
    for poly in pattern.faces:
        for i in range(2,poly.size()):
            tumble.append(poly[0])
            tumble.append(poly[i-1])
            tumble.append(poly[i])

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _clearance(p: Vector3) -> float:
    var margin := INF
    for g in gems:
        margin = minf(margin,p.distance_to(g.center)-0.765*g.radius*g.cut*0.50)
    return margin

func _sample(top: bool) -> Vector3:
    var points := bed.rock.positions
    var idx := 0
    if top:
        idx = floori(sqrt(rng.randf())*(bed.top_count-1))
    else:
        idx = bed.top_count+floori(pow(rng.randf(),1.7)*(points.size()-bed.top_count-1))
    idx -= idx%3
    var f := sqrt(rng.randf())
    return points[idx].lerp(points[idx+1].lerp(points[idx+2],rng.randf()),f)

func _reserve_ferns() -> void:
    # Keep a few of the already reserved seats wide enough for a fern
    # crown. Mica is applied last and otherwise fills the gaps between
    # the protected stems. Do not remove any host or young garnet.
    var seats := sites.life.duplicate()
    seats.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    for row: Array in seats:
        var q := Vector2(row[0].x,row[0].z)
        if clearings.any(func(v: Vector2) -> bool: return v.distance_to(q)<0.36): continue
        clearings.append(q)
        if clearings.size()==4: break

func grow(glass: Batch) -> void:
    var grain := _f(-0.54,0.54)
    var scale := _f(0.69,1.0)
    var coverage := rng.randi_range(595,815)
    for k in coverage:
        var top := rng.randf()<0.66
        var p := _sample(top)
        var margin := _clearance(p)
        if margin < -0.07:
            continue
        var q := bed.frame.transposed()*p
        var field := bed.relief.get_noise_2d(q.x+q.z*0.43,q.y-0.64*q.z)
        if field < -0.39 and rng.randf()<0.67:
            continue
        var size := scale*_f(0.018,0.061)*(1.0+0.42*field)
        var vein := q.y+q.x*bed.strike-q.z*0.08+0.051*sin(5.2*q.x+2.6*q.z+bed.phase)
        var choice := rng.randf()+field*0.28
        var kind := Kind.MUSCOVITE if choice<0.44 else Kind.BIOTITE
        if absf(vein+0.19)<0.052 or choice>0.87:
            kind = Kind.QUARTZ
        if margin < -size:
            continue
        var direction := Vector3(cos(grain),0,sin(grain))
        if not top:
            direction = Vector3(q.x,0,q.z).normalized()
        var angle := _f(-0.78,0.78)
        var axis := bed.frame*(Vector3(bed.strike+_f(-0.28,0.28),1,_f(-0.22,0.34))).normalized()
        var along := (bed.frame*direction).rotated(axis,angle).slide(axis).normalized()
        if kind == Kind.QUARTZ:
            axis = axis.rotated(along,_f(-0.69,0.72))
            size *= 0.69
        var many := rng.randi_range(1,3) if kind != Kind.QUARTZ and rng.randf()<0.4 else 1
        var value := _f(0.33,1.0)
        for i in many:
            var swing := axis.rotated(along,i*_f(-0.18,0.25))
            _plate(p,swing,along.rotated(swing,i*_f(-0.38,0.38)),size,kind,value)
            size *= _f(0.62,0.95)
    _sugar(glass)

func _plate(p: Vector3, n: Vector3, along: Vector3, size: float, kind: int, value: float) -> void:
    var across := n.cross(along)
    var w := _f(0.27,0.74)
    var height := _f(0.051,0.119) if kind != Kind.QUARTZ else _f(0.27,0.83)
    var shift := _f(0.22,0.49)
    var h := n*(size*height)
    var c := p+along*(shift*size)
    var tint := Color(value,_f(0.2,0.9),rng.randf())
    var top := PackedVector3Array()
    for i in 6:
        var a := TAU*(i+_f(-0.13,0.13))/6.0
        var s := size*_f(0.69,1.19)
        top.append(c+(along*cos(a)+across*w*sin(a))*s+h*_f(0.64,1.0))
    if sites.occupied(c,size*1.41):
        return
    for q in clearings:
        if q.distance_to(Vector2(c.x,c.z))<0.171+size: return
    var t := Vector2(kind,1.0)
    var edge := Vector2(kind,0.38)
    var base := Vector2(kind,0.57)
    for i in 6:
        var a := top[i-1]
        var b := top[i]
        var side := (b-a).cross(n)
        grains.triangle(a,b,c+h,n,tint,t)
        grains.triangle(a,b,b-2*h,side,tint,edge)
        grains.triangle(a,b-2*h,a-2*h,side,tint,edge)
        grains.triangle(a-2*h,b-2*h,c-h,-n,tint,base)

# The centre of each grain sits on a sampled rock triangle. They have
# the same optical frame as the adults but no fracture-plane array.
func _sugar(glass: Batch) -> void:
    var abundance := rng.randi_range(10,38)
    for i in 150:
        if children.size()>=abundance:
            break
        var p := _sample(rng.randf()<0.91)
        var r := _f(0.011,0.056)
        var gap := _clearance(p)
        if gap<r*0.39 or gap>0.26 or sites.occupied(p,r):
            continue
        var near := false
        for g in children:
            if p.distance_to(Vector3(g.x,g.y,g.z)) < 0.87*(g.w+r):
                near = true
                break
        if near:
            continue
        children.append(Vector4(p.x,p.y,p.z,r))
        glass.origin = p
        glass.frame = Basis.from_euler(Vector3(_f(-1,1),_f(-1,1),_f(-1,1)))
        glass.rotation = glass.frame.get_rotation_quaternion()
        glass.scale = r*2.0/SEED_CUT
        glass.height = SEED_CUT
        var tint := Color(_f(0.21,0.92),_f(0.33,0.89),_f(0.0,0.55))
        var uv := Vector2(-1,glass.scale)
        for j in range(0,tumble.size(),3):
            var a := tumble[j]
            var b := tumble[j+1]
            var c := tumble[j+2]
            glass.local_tri(a,b,c,a+b+c,tint,uv)

func finish(parent: Node3D, centers: PackedVector4Array, extinction: Vector3,
        druzy: Dictionary, silver: Dictionary) -> void:
    var tint := Vector3(pow(2.0,-extinction.x),pow(2.0,-extinction.y),pow(2.0,-extinction.z))
    var mat := Grains.material(centers,tint,druzy,silver)
    bed.bind(mat,mat.get_shader_parameter("cores"))
    Grains.finish(parent,grains,mat)
