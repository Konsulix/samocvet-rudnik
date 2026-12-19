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
var faults := PackedVector3Array()
var limits := PackedFloat32Array()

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

# A chip removes the intersection of two outward half spaces. Consecutive
# pairs cut progressively smaller steps along a common edge. On cubes these
# are the two {111} directions meeting the edge, with a small local tilt.
func _chip(history: RandomNumberGenerator, line: Vector3, along: Vector3, crest: float,
        position: float, depth: float) -> void:
    var left := history.randf_range(0.71,1.20)
    var right := history.randf_range(0.69,1.25)
    faults.append(line+along*left)
    faults.append(line-along*right)
    limits.append(crest+position*left-depth)
    limits.append(crest-position*right-depth)

func nick(history: RandomNumberGenerator) -> void:
    if wear < 0.18 or size < 0.19 or history.randf() > 0.53+0.70*wear:
        return
    var best := -INF
    var line := Vector3.ZERO
    var along := Vector3.ZERO
    for axis: int in 3:
        for i in [-1.0,1.0]:
            for j in [-1.0,1.0]:
                var a: Vector3 = AXES[(axis+1)%3]*i
                var b: Vector3 = AXES[(axis+2)%3]*j
                var view := basis*(a+b)
                var score := view.z + 0.49*view.y + history.randf_range(0.0,0.82)
                if score > best:
                    best = score
                    line = a+b
                    along = AXES[axis] if cut > 1.5 else (a-b)*0.63
    var position := history.randf_range(-0.49,0.49)
    var crest := 2.0
    var depth := (0.068+wear*0.25)*history.randf_range(0.71,1.13)
    if cut < 1.5:
        var cross_axis := Vector3.ONE-line.abs()
        crest = 0.5*(_limit(line+cross_axis)+_limit(line-cross_axis))
        position *= 0.59
        depth *= 0.51
    _chip(history,line,along,crest,position,depth)
    var sign_step := -1.0 if position > 0.0 else 1.0
    if wear > 0.34:
        position += sign_step*depth*history.randf_range(0.83,1.29)
        _chip(history,line,along,crest,position,depth*history.randf_range(0.42,0.77))
    if wear > 0.69:
        position += sign_step*depth*0.62
        _chip(history,line,along,crest,position,depth*history.randf_range(0.31,0.54))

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
    # A ray reaches the removed wedge only after crossing both planes.
    for i in range(0,faults.size(),2):
        var a := local.dot(faults[i])/limits[i]
        var b := local.dot(faults[i+1])/limits[i+1]
        if minf(a,b) > m:
            m = minf(a,b)
            normal = faults[i if a < b else i+1].normalized()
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
        var attr := Color(tone,grade,template.tints[i].b,0.42)
        batch.local_vertex(template.positions[i],basis*template.normals[i],attr,uv)

# Split a convex patch into disjoint surviving pieces. A notch also needs
# two new interior faces, each trimmed by the opposite half space.
func _facets(face: PackedVector3Array, own: int) -> Array[PackedVector3Array]:
    var parts: Array[PackedVector3Array] = [face]
    if own >= 0:
        var opposite := own ^ 1
        parts[0] = _slice(face,-faults[opposite],-limits[opposite])
        if parts[0].size() < 3: return []
    for i in range(0,faults.size(),2):
        if i == own or i+1 == own: continue
        var next: Array[PackedVector3Array] = []
        for poly in parts:
            var lip := _slice(poly,-faults[i],-limits[i])
            if lip.size() < 3 or _slice(lip,-faults[i+1],-limits[i+1]).size() < 3:
                next.append(poly)
                continue
            var a := _slice(poly,faults[i],limits[i])
            var b := _slice(lip,faults[i+1],limits[i+1])
            if a.size() >= 3: next.append(a)
            if b.size() >= 3: next.append(b)
        parts = next
    return parts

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
    var hull := planes.size()
    planes.append_array(faults)
    heights.append_array(limits)
    for i in planes.size():
        var n := planes[i]
        var o := n * (heights[i] / n.length_squared())
        var u := n.cross(Vector3.UP if n.x or n.z else Vector3.RIGHT).normalized() * 2.5
        var v := n.normalized().cross(u)
        var face := PackedVector3Array([o-u-v, o+u-v, o+u+v, o-u+v])
        for j in hull:
            if i != j:
                face = _slice(face, planes[j], heights[j])
                if face.size() < 3:
                    break
        if face.size() < 3: continue
        var sheen := 1.0 if n.length_squared() == 2 else 0.0
        var age := fposmod(tone*13.84+n.dot(Vector3(0.33,0.81,0.69)),1.0)
        var attr := Color(tone,grade,0.42 if i >= hull else sheen,age)
        for piece in _facets(face,i-hull):
            for k in range(2, piece.size()):
                batch.local_tri(piece[0],piece[k-1],piece[k],n,attr,uv)
