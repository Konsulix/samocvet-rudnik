## Intersection of {100} cube faces, {111} octahedral cleavage and narrow {110}
## bevels. The same half-side, rotation and truncation go to the ray shader.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
var center: Vector3
var basis: Basis
var size: float
var cut: float
var tone: float
var edge: float
var grade := 1.0
var wear := 0.5
# Eight independent {111} distances. The order matches diagonal() in the
# ray shader, so an oblique exit sees the same broken corner as the mesh.
const CROSS := [Vector3(-1,1,1), Vector3(1,-1,1), Vector3(1,1,-1), Vector3.ONE]
var high_cut: Vector4
var low_cut: Vector4
var worn := false

func _init(at: Vector3, axes: Basis, r: float, limit: float, dye: float, bevel: float) -> void:
    center = at
    basis = axes.orthonormalized()
    size = r
    cut = limit
    tone = dye
    edge = bevel
    high_cut = Vector4.ONE*cut
    low_cut = high_cut

func cleave(history: RandomNumberGenerator) -> void:
    worn = true
    for i in 4:
        high_cut[i] = _break_limit(history)
        low_cut[i] = _break_limit(history)

func _break_limit(history: RandomNumberGenerator) -> float:
    var fracture := history.randf()
    if cut < 1.5:
        return clampf(cut+(fracture-0.44)*(0.022+0.29*wear),1.008,1.42)
    var loss := (0.08+0.57*wear)*fracture*fracture
    return clampf(lerpf(cut,2.95,0.61)-loss,2.23,2.985)

func _limit(n: Vector3) -> float:
    var order := int(n.length_squared())
    if order == 1: return 1.0
    if order == 2:
        if not worn: return 2.0-edge
        var face := 0.5+0.5*sin(n.dot(Vector3(3.64,7.26,1.25))+tone*56.1)
        return 2.0-edge*(0.19+face*face*(0.87+2.10*wear))
    var side := 1.0 if n.x+n.y+n.z > 0 else -1.0
    var i := CROSS.find(n*side)
    return high_cut[i] if side > 0 else low_cut[i]

func world(p: Vector3) -> Vector3:
    return center + basis * p * size

# Nominal envelope for scattering the tiny grains on the rock.
func margin(point: Vector3) -> float:
    var p := (basis.transposed() * (point - center)).abs()
    return maxf(maxf(p.x, maxf(p.y, p.z)) - size, (p.x + p.y + p.z - size * cut) * 0.57735027)

# Support of the clipped cube along the given unit direction.
func reach(axis: Vector3) -> float:
    var a := (basis.transposed() * axis).abs()
    var hi := maxf(a.x, maxf(a.y, a.z))
    var lo := minf(a.x, minf(a.y, a.z))
    var mid := a.x + a.y + a.z - hi - lo
    return size * (hi + mid * minf(1.0, cut - 1.0) + lo * maxf(0.0, cut - 2.0))

func surface(direction: Vector3) -> Array[Vector3]:
    var local := basis.transposed() * direction.normalized()
    var w := local.abs()
    var normal := AXES[w.max_axis_index()] as Vector3
    var m := w[w.max_axis_index()]
    normal *= local.sign()
    if cut > 1.5:
        var side := local.sign()
        for axis: Vector3 in AXES:
            var pair := (Vector3.ONE-axis)*side
            if pair.length_squared() < 2.0: continue
            var bevel := local.dot(pair)/_limit(pair)
            if bevel > m:
                m = bevel
                normal = pair.normalized()
    for i in 4:
        var n := CROSS[i] as Vector3
        var extent := n.dot(local)
        var face := extent/high_cut[i] if extent > 0 else -extent/low_cut[i]
        if face > m:
            m = face
            normal = n.normalized()*signf(extent)
    return [world(local / m), basis * normal]

# Require a real intersecting segment along the centres, including the cropped
# corners. Enlarging the pair does not undo a joint already made on either end.
func join(other: RefCounted, overlap: float = 0.062) -> void:
    var delta: Vector3 = other.center - center
    var a := center.distance_to(surface(delta)[0])
    var b: float = other.center.distance_to(other.surface(-delta)[0])
    var scale_up := maxf(1.0, (delta.length()+overlap) / (a+b))
    size *= scale_up
    other.size *= scale_up

static func _slice(poly: PackedVector3Array, n: Vector3, h: float) -> PackedVector3Array:
    var out := PackedVector3Array()
    var prev := poly[-1]
    var da := n.dot(prev) - h
    for p in poly:
        var db := n.dot(p) - h
        if (da < 0.0) != (db < 0.0):
            out.append(prev.lerp(p, da / (da - db)))
        if db < 0.0:
            out.append(p)
        da = db
        prev = p
    return out

func _prepare(batch: Batch) -> void:
    batch.frame = basis
    batch.rotation = basis.get_rotation_quaternion()
    batch.origin = center
    batch.scale = size
    batch.height = cut

# Copy the facets of a unit crystal already cut to the same proportions.
# The optical frame, grain, orientation and size still belong to this bud.
func stamp(batch: Batch, template: Batch, index: int) -> void:
    _prepare(batch)
    var uv := Vector2(index, size)
    for i in template.positions.size():
        var attr := Color(tone,grade,template.tints[i].b,1.0)
        batch.local_vertex(template.positions[i],basis*template.normals[i],attr,uv)

func draw(batch: Batch, index: int) -> void:
    _prepare(batch)
    var planes := PackedVector3Array()
    var heights := PackedFloat32Array()
    for x in range(-1, 2):
        for y in range(-1, 2):
            for z in range(-1, 2):
                var v := Vector3(x, y, z)
                var order := int(v.length_squared())
                if order == 0 or (order == 2 and cut < 2.0 - edge):
                    continue
                planes.append(v)
                heights.append(_limit(v))
    var uv := Vector2(index, size)
    for i in planes.size():
        var n := planes[i]
        var o := n * (heights[i] / n.length_squared())
        var u := n.cross(Vector3.UP if n.x or n.z else Vector3.RIGHT).normalized() * 2.5
        var v := n.normalized().cross(u)
        var face := PackedVector3Array([o-u-v, o+u-v, o+u+v, o-u+v])
        for j in planes.size():
            if i != j:
                face = _slice(face, planes[j], heights[j])
                if face.size() < 3:
                    break
        var attr := Color(tone, grade, 1.0 if n.length_squared() == 2 else 0.0, 1.0)
        for k in range(2, face.size()):
            batch.local_tri(face[0], face[k-1], face[k], n, attr, uv)
