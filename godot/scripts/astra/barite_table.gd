## A tabular orthorhombic crystal. X is the width, the growth axis is
## +Y and the two large planes of cleavage face +/-Z in this frame.
extends RefCounted

const Solid := preload("res://scripts/astra/barite_solid.gd")
const Fold := preload("res://scripts/astra/barite_fold.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const CORNERS := [Vector2(1,1), Vector2(-1,1), Vector2(-1,-1), Vector2(1,-1)]
const SIDES := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]

var center: Vector3
var axes: Basis
var half: Vector3
var outline: Solid
var cuts := Vector4.ZERO
var slope: Vector2
var bevel: Vector2
var breaks := PackedVector4Array()
var phase: float
var mist: float
var wear: float
var tint := 0.0
var role := 0.0
var bend := Vector4.ZERO
var links := PackedVector4Array()


func _init(pos: Vector3, basis: Basis, radii: Vector3, rng: RandomNumberGenerator,
        shoulder: float, angle: float, haze: float, erosion: float) -> void:
    center = pos
    axes = basis.orthonormalized()
    half = radii
    phase = rng.randf()
    mist = clampf(haze + rng.randf_range(-0.15,0.16),0.0,1.0)
    wear = clampf(erosion + rng.randf_range(-0.14,0.14),0.0,1.0)
    slope = Vector2.from_angle(deg_to_rad(angle))
    var depth := half.z*rng.randf_range(0.29,0.73)
    var width := minf(half.x*rng.randf_range(0.065,0.19), depth*rng.randf_range(0.49,1.12))
    bevel = Vector2(half.z-depth, width/depth)
    var corner := minf(slope.x*half.x,slope.y*half.y)
    var heel := rng.randf_range(0.70,1.18)
    var outer := Vector2(half.x,half.y).dot(slope)
    for i in 4:
        var cut := shoulder*(heel if i > 1 else 1.0)*rng.randf_range(0.74,1.24)
        cuts[i] = outer - corner*clampf(cut,0.09,0.97)
    shape(rng)


func shape(rng: RandomNumberGenerator) -> void:
    outline = Solid.new(half)
    for i in 4:
        var n: Vector2 = CORNERS[i]*slope
        outline.cut(Vector3(n.x,n.y,0), cuts[i])
    for i in 8:
        var n: Vector2 = SIDES[i] if i < 4 else CORNERS[i-4]*slope
        var distance := absf(n.x)*half.x + absf(n.y)*half.y if i < 4 else cuts[i-4]
        for s: float in [-1.0, 1.0]:
            outline.cut(Vector3(n.x,n.y,s*bevel.y), distance + bevel.x*bevel.y, 1)
            if half.y > 0.29 and (i < 4 or half.z > 0.07):
                # A second, narrower form between prism and basal face.
                var rate := bevel.y*1.90
                var start := half.z - 0.066*(half.z-bevel.x)
                var rim := distance-(start-bevel.x)*bevel.y
                outline.cut(Vector3(n.x,n.y,s*rate),rim+start*rate,3)
    if half.y < 0.11:
        return
    var count := clampi(roundi(rng.randf_range(-0.58,0.70)+wear*3.25),0,3)
    var first := rng.randi_range(0,3)
    for i in count:
        var xy: Vector2 = CORNERS[(first+i)%4]*Vector2.from_angle(rng.randf_range(0.16,1.38))
        var z := rng.randf_range(0.17,1.9)*(-1.0 if rng.randf() < 0.31 else 1.0)
        var n := Vector3(xy.x,xy.y,z).normalized()
        var d := outline.extent(n)-minf(half.x,1.45*half.z)*rng.randf_range(0.07,0.46)*(0.34+wear)
        outline.cut(n,d,2)
        breaks.append(Vector4(n.x,n.y,n.z,d))


# Keep a right-handed local frame on the other side of a mirror
# plane. The outer transform flips Z, so the cuts must also flip Z.
func flip_back() -> void:
    for f in outline.faces:
        f.n.z = -f.n.z
        for i in f.loop.size():
            f.loop[i].z = -f.loop[i].z
    for i in breaks.size():
        breaks[i].z = -breaks[i].z


func pin(x: float, y: float) -> Array:
    var hit := outline.surface(Vector3(x*half.x,y*half.y,0), Vector3.BACK)
    if bend.y>0.0:
        var t := y*half.y
        var s := Fold.state(t,bend,links)
        hit[0] += Vector3(s.x,0,s.y)
        if t > bend.x:
            hit[1].y -= s.z*hit[1].x+s.w*hit[1].z
        hit[1] = hit[1].normalized()
    return [center+axes*hit[0], axes*hit[1]]


func emit(dst: Batch, id: int) -> void:
    dst.frame = axes
    dst.origin = center
    dst.rotation = axes.get_rotation_quaternion()
    dst.height = float(id)
    var shade := Color(phase,mist,wear,tint)
    for f in outline.faces:
        var uv := Vector2(f.kind,role)
        var p := f.loop
        if bend.y>0.0:
            Fold.emit(dst,p,bend,links,f.n,shade,uv)
            continue
        for i in range(2,p.size()):
            dst.local_tri(p[0],p[i-1],p[i],f.n,shade,uv)


# The same planes describe the mesh and the path of light inside it.
# No viewport or scene nodes are needed on the build thread.
func record(table: Image, id: int) -> void:
    var q := axes.get_rotation_quaternion()
    table.set_pixel(0,id, Color(half.x,half.y,half.z,tint))
    table.set_pixel(1,id, Color(cuts.x,cuts.y,cuts.z,cuts.w))
    table.set_pixel(2,id, Color(slope.x,slope.y,bevel.x,bevel.y))
    table.set_pixel(3,id, Color(center.x,center.y,center.z,phase))
    table.set_pixel(4,id, Color(q.x,q.y,q.z,q.w))
    for j in 3:
        var v := breaks[j] if j < breaks.size() else Vector4(0,0,0,100)
        table.set_pixel(5+j,id, Color(v.x,v.y,v.z,v.w))
