## Colonies of younger calcite. Plant on real exposed vertices, preferentially
## along the contact with older crystals. One opaque draw for the whole coat.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Host := preload("res://scripts/astra/calcite_host.gd")

var seam: Seam
var bed: Host
var rng := RandomNumberGenerator.new()
var patch := FastNoiseLite.new()
var quarry := PackedInt32Array()
var gaps := PackedFloat32Array()
var young := Batch.new()
var planted := PackedInt32Array()
var slot := {}
var reservoirs := PackedVector4Array()

func _init(seed_v: int, layout: Seam) -> void:
    seam = layout
    bed = layout.bed
    rng.seed = seed_v ^ 0x632ab197
    patch.seed = rng.randi()
    patch.frequency = rng.randf_range(2.2,4.7)
    patch.fractal_octaves = 2
    if not bed: return
    for i in bed.points.size():
        var p := bed.points[i]
        if bed.normals[i].y<0.24 or bed.tints[i].r<0.17:
            continue
        if absf(p.y-bed.point(p.x,p.z).y)>0.073:
            continue
        var distance := gap(p)
        if distance< -0.026:
            continue
        quarry.append(i)
        gaps.append(distance)

func gap(p: Vector3) -> float:
    var clearance := 1.0
    for gem in seam.gems:
        var offset := p-gem.center
        var reach := gem.footprint+clearance
        if offset.length_squared()>reach*reach:
            continue
        var v := gem.frame.transposed()*offset/gem.radius
        var far := -INF
        for plane in gem.planes:
            far = maxf(far,plane.distance_to(v))
        clearance = minf(clearance,far*gem.radius)
    return clearance

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _facing(p: Vector3,n: Vector3) -> Vector3:
    var axis := n.lerp(Vector3.UP,0.46)
    if seam.group==Seam.Group.VUG:
        axis.x -= 0.62*p.x
    axis += Vector3(_f(-0.49,0.49),0,_f(-0.52,0.53))
    if axis.dot(n)<0.32:
        axis += n*0.52
    return axis.normalized()

func _bud(i: int,r: float,h: float,angle: float,share: float) -> void:
    var p := bed.points[i]
    var axis := _facing(p,bed.normals[i])
    var turn := _f(0,TAU)
    var x := axis.cross(Vector3.BACK).normalized().rotated(axis,turn)
    young.frame = Basis(x,axis,x.cross(axis))
    young.rotation = young.frame.get_rotation_quaternion()
    young.height = h
    young.scale = r
    var lift := _f(0.04,0.35)
    young.origin = p+axis*(r*h*lift)
    var uv := Vector2(angle,r)
    var colour := Color(rng.randf(),lift,share,_f(0.1,0.97))
    # Reserve the projected footprint, including the tilt of the tip.
    if not slot.is_empty() and not allows(p,r*maxf(1.6,h*(1.0+lift))):
        return
    tooth(young,h,angle,colour,uv)
    planted.append(i)
    bed.shade(p,r*2.83+0.018)

# The animated children use the same twelve scalene faces as the bed.
static func tooth(batch: Batch,h: float,angle: float,colour: Color,uv: Vector2) -> void:
    # Exact intersection of the upper and lower triangles. Angle zero
    # gives a six-faced rhomb with adjacent coplanar triangle pairs.
    var a := cos(angle)
    var b := cos(PI/3.0-angle)
    var belt := 2.0/(a+b)
    var rise := h*(a-b)/(a+b)
    var prev := Vector3(belt,-rise,0)
    var top := Vector3.UP*h
    for j in range(1,7):
        var v := Vector2.from_angle((j%6)*TAU/6.0)*belt
        var point := Vector3(v.x,rise if j%2 else -rise,v.y)
        batch.local_tri(top,point,prev,top+point+prev,colour,uv)
        batch.local_tri(-top,prev,point,-top+point+prev,colour,uv)
        prev = point

func reserve(p: Vector3,r: float) -> void:
    reservoirs.append(Vector4(p.x,p.y,p.z,r))

func allows(p: Vector3, radius: float) -> bool:
    var center: Vector3 = slot.pos
    var gap: float = slot.size+radius+0.006
    return (p.x-center.x)**2+(p.z-center.z)**2>gap*gap

func _open(p: Vector3, radius := 0.0) -> bool:
    if not slot.is_empty() and not allows(p,radius): return false
    for spot in reservoirs:
        if p.distance_squared_to(Vector3(spot.x,spot.y,spot.z))<(spot.w+radius)*(spot.w+radius):
            return false
    return true

func grow() -> void:
    if quarry.is_empty():
        return
    var dense := seam.group==Seam.Group.VUG or seam.group==Seam.Group.LANCE
    var frost := _f(0.13,0.77)
    var size := _f(0.82,1.12)
    var frequency := _f(0.34,0.67) if not dense else _f(0.73,0.98)
    var stock := PackedVector4Array()
    for i in rng.randi_range(4,10):
        var point := bed.points[quarry[rng.randi_range(0,quarry.size()-1)]]
        stock.append(Vector4(point.x,point.y,point.z,_f(0.14,0.43)))
    for k in quarry.size():
        var index := quarry[k]
        var p := bed.points[index]
        if not _open(p):
            continue
        var field := patch.get_noise_3dv(p)
        var family := 0.0
        for home in stock:
            var delta := p-Vector3(home.x,home.y,home.z)
            family = maxf(family,1.0-delta.length_squared()/(home.w*home.w))
        var proximity := 1.0-smoothstep(0.039,0.26,gaps[k])
        var ledge := 0.51+0.42*bed.tints[index].r
        var chance := (0.008+0.69*family+0.63*proximity+0.29*field)*frequency*ledge
        if rng.randf()>chance:
            continue
        var maturity := pow(rng.randf(),2.13)
        var size_v := (0.011+0.032*maturity+0.023*maturity*family)*size
        size_v *= lerpf(0.58,1.0,smoothstep(0.33,0.77,bed.tints[index].r))
        if gaps[k]<0.0:
            size_v *= 0.77
        var h := _f(1.47,2.77)
        var angle := _f(0.16,0.38)
        if rng.randf()<(0.49 if seam.group==Seam.Group.SPAR else 0.21):
            h = _f(0.91,1.21)
            angle = 0.0
            size_v *= 1.06
        var tone := clampf(frost+field*0.42+0.37*maturity,0.13,1.0)
        _bud(index,size_v,h,angle,tone)
