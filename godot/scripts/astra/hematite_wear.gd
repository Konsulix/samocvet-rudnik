## Fracture the assembled solid. The same seed gives the same fault normals
## at every grade. The exposed edges of every intersected shell get a cap.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const SNAP := Vector3.ONE*0.000004

var faults := FastNoiseLite.new()
var before: Batch
var after: Batch
var normal := Vector3.UP
var across := Vector3.RIGHT
var along := Vector3.BACK
var border := {}
var positions := {}
var exposed := Color.WHITE

static func grade(condition: int) -> int:
    if condition>=88: return 0
    if condition>=70: return 1
    if condition>=50: return 2
    return 3

func break_ore(cut: Cut, level: int) -> void:
    if level==0: return
    var plan := cut.roll
    faults.seed = roundi(plan.phase*9753311.0)
    faults.frequency = 4.7
    faults.fractal_octaves = 3
    var side := plan.hand
    var axis := Vector3(side*(0.39+0.29*plan.phase),1.0,0.42+0.31*plan.shade).normalized()
    if plan.form==Roll.Form.ASCENT: axis = Vector3(0.94*side,0.53,0.58).normalized()
    var severity: float = [0.0,0.048,0.146,0.308][level]
    if plan.form in [Roll.Form.FIELD,Roll.Form.PULSE,Roll.Form.ASCENT]: severity *= 0.74
    var second := Vector3(-side*0.87,0.57,0.39).normalized()
    # Both planes are registered to the *intact* find.
    var first := _plane(cut.body,axis,severity)
    var next := _plane(cut.body,second,severity*0.49) if level>1 else Plane()
    exposed = Color(plan.phase,0.84,plan.shade,0.89)
    cut.body = _clip(cut.body,first)
    if level>1: cut.body = _clip(cut.body,next)

func _plane(batch: Batch, n: Vector3, fraction: float) -> Plane:
    var peak := -INF
    var bottom := INF
    for p in batch.positions:
        var d := p.dot(n)
        peak = maxf(peak,d)
        bottom = minf(bottom,d)
    return Plane(n,lerpf(peak,bottom,fraction))

func _clip(src: Batch, plane: Plane) -> Batch:
    before = src
    after = Batch.new()
    border.clear()
    positions.clear()
    normal = plane.normal
    across = normal.cross(Vector3.FORWARD).normalized()
    along = normal.cross(across)
    var first := 0
    var v := src.positions
    for i in range(0,v.size(),3):
        var a := plane.distance_to(v[i])
        var b := plane.distance_to(v[i+1])
        var c := plane.distance_to(v[i+2])
        if maxf(a,maxf(b,c))<=0.0: continue
        if first<i: _pass(first,i)
        first = i+3
        if minf(a,minf(b,c))>0.0: continue
        _triangle(i,Vector3(a,b,c))
    if first<v.size(): _pass(first,v.size())
    _close()
    _rupture(plane)
    return after

# Warp both sides of each shared cut edge. The displacement fades down
# into the unbroken metal, so a near-horizontal blade cannot come loose.
func _rupture(plane: Plane) -> void:
    var v := after.positions
    for i in v.size():
        var p := v[i]
        var d := plane.distance_to(p)
        if d < -0.13: continue
        var q := Vector2(p.dot(across),p.dot(along))
        var fault := q.x+0.38*q.y+0.024*sin(q.y*31.0)
        var step := sin(fault*18.0+exposed.r*21.0)+0.4*sin(fault*43.0)
        var retreat := 0.021+0.046*faults.get_noise_2dv(q)+0.028*smoothstep(-0.2,0.22,step)
        v[i] = p-normal*retreat*smoothstep(-0.13,0.0,d)
    after.positions = v

# Preserve long runs of untouched material (including optical attributes)
# as packed arrays. Only triangles crossing a cut need interpolation.
func _pass(start: int, end: int) -> void:
    after.positions.append_array(before.positions.slice(start,end))
    after.normals.append_array(before.normals.slice(start,end))
    after.tints.append_array(before.tints.slice(start,end))
    after.coords.append_array(before.coords.slice(start,end))
    after.optical.append_array(before.optical.slice(start*4,end*4))
    after.rotations.append_array(before.rotations.slice(start*4,end*4))

func _triangle(start: int, d: Vector3) -> void:
    var poly := []
    var ends := PackedVector3Array()
    for j in 3:
        var k := (j+1)%3
        var a := start+j
        var b := start+k
        if d[j]<=0.0: poly.append([a,a,0.0,before.positions[a]])
        if (d[j]>0.0)==(d[k]>0.0): continue
        # Always interpolate from the retained endpoint to avoid a
        # rounding crack where the other triangle traverses this edge.
        if d[j]>0.0:
            a = start+k
            b = start+j
        var t := d[a-start]/(d[a-start]-d[b-start])
        var p := before.positions[a].lerp(before.positions[b],t)
        var key := p.snapped(SNAP)
        if not positions.has(key): positions[key]=p
        ends.append(key)
        poly.append([a,b,t,positions[key]])
    if ends[0]!=ends[1]:
        border.get_or_add(ends[0],[]).append(ends[1])
        border.get_or_add(ends[1],[]).append(ends[0])
    for j in range(2,poly.size()):
        _vertex(poly[0])
        _vertex(poly[j-1])
        _vertex(poly[j])

func _vertex(entry: Array) -> void:
    var a: int = entry[0]
    var b: int = entry[1]
    var t: float = entry[2]
    var n := before.normals[a].lerp(before.normals[b],t).normalized()
    after.vertex(entry[3],n,before.tints[a].lerp(before.tints[b],t),before.coords[a].lerp(before.coords[b],t))
    for j in 4:
        after.optical.append(lerpf(before.optical[4*a+j],before.optical[4*b+j],t))
        after.rotations.append(lerpf(before.rotations[4*a+j],before.rotations[4*b+j],t))

func _close() -> void:
    for key: Vector3 in border:
        var out: Array = border[key]
        while not out.is_empty():
            var path := PackedVector3Array()
            var cursor := key
            while not border[cursor].is_empty():
                path.append(positions[cursor])
                var b: Vector3 = border[cursor].pop_back()
                border[b].erase(cursor)
                cursor = b
                if cursor==key: break
            if path.size()>=3: _cap(path)

func _cap(path: PackedVector3Array) -> void:
    var flat := PackedVector2Array()
    for p in path: flat.append(Vector2(p.dot(across),p.dot(along))*256.0)
    var ids := Geometry2D.triangulate_polygon(flat)
    if ids.is_empty():
        # Nearly collinear edges of very thin steps can defeat ear clipping.
        var centre := Vector3.ZERO
        for p in path: centre+=p
        centre /= float(path.size())
        for i in path.size(): _face(centre,path[i-1],path[i])
    else:
        for i in range(0,ids.size(),3):
            _face(path[ids[i]],path[ids[i+1]],path[ids[i+2]])

func _face(a: Vector3,b: Vector3,c: Vector3) -> void:
    if normal.dot((b-a).cross(c-a))>0.0:
        var swap := b
        b=c
        c=swap
    for p: Vector3 in [a,b,c]:
        after.vertex(p,normal,exposed,Vector2(p.dot(across),p.dot(along)))
        after.optical.append_array(PackedFloat32Array([across.x,across.y,across.z,Cut.Face.BREAK]))
        after.rotations.append_array(PackedFloat32Array([0.0,0.0,0.0,0.0]))
