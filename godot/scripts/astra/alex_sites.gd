## Top-down survey of the finished, warped rock in specimen coordinates.
## Reserve the companion before scattering mica or growing either coat.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/alex_prism.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const MAG := 32.0
const UP := Vector3.UP*4.0*MAG

var rng := RandomNumberGenerator.new()
var ground := TriangleMesh.new()
var slab: Batch
var boxes := []
var hulls: Array[PackedVector2Array] = []
var region := Rect2()
var candidates := []
var slot := {}

func _init(seed_v: int, rock: Batch, gems: Array[Prism]) -> void:
    rng.seed = seed_v ^ 0x37a86509
    slab = rock
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*slab.positions)
    for p in slab.positions:
        region = region.expand(Vector2(p.x,p.z))
    for gem in gems:
        if Survey.crowns:
            boxes.append({bounds=AABB(-gem.abc,gem.abc*2.0),inverse=Transform3D(gem.axes,gem.centre).inverse()})
        var points := PackedVector2Array()
        for face in gem.cut.faces:
            for corner in face:
                var p := gem.world(corner)
                points.append(Vector2(p.x,p.z))
        hulls.append(Geometry2D.convex_hull(points))
    _survey(55)
    _reserve()

func _hit(q: Vector2) -> Dictionary:
    var p := Vector3(q.x,0.0,q.y)*MAG
    return ground.intersect_segment(p+UP,p-UP)

func pin(q: Vector2) -> Vector3:
    var hit := _hit(q)
    return Vector3.INF if hit.is_empty() else hit.position/MAG

func _survey(count: int) -> void:
    # Jittered cells give narrow shelves their share of samples even if
    # one side of the slab has far more triangles than the other.
    for y in count:
        for x in count:
            var uv := Vector2(x+rng.randf_range(0.13,0.87),y+rng.randf_range(0.13,0.87))
            var q := region.position+region.size*uv/float(count)
            var free := true
            for hull in hulls:
                if Geometry2D.is_point_in_polygon(q,hull):
                    free = false
                    break
            if not free: continue
            var hit := _hit(q)
            if hit.is_empty() or hit.normal.y<0.35: continue
            candidates.append([hit.position/MAG,hit.normal])

func _reserve() -> void:
    var best := -INF
    for row: Array in candidates:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var q := Vector2(p.x,p.z)
        var gap := INF
        for hull in hulls:
            for j in range(1,hull.size()):
                gap = minf(gap,Grains._gap2(q,hull[j-1],hull[j]))
        # A companion can stand upright or grow along the surface normal.
        var r := minf(0.164,0.92*sqrt(gap)/(1.0+2.1*Vector2(n.x,n.z).length()))
        var bias := 0.051*n.y+0.026*p.z+0.016*n.z
        if r+bias<=best or r<0.006: continue
        for attempt in 5:
            var supported := 0
            for j in 8:
                var hit := _hit(q+Vector2.from_angle(j*TAU/8.0)*r)
                if not hit.is_empty() and absf(hit.position.y/MAG-p.y)<0.023+0.72*r:
                    supported += 1
            if supported>=7:
                if r+bias>best:
                    best = r+bias
                    slot = {"pos":p,"normal":n,"size":r}
                break
            r *= 0.71

func occupied(p: Vector3, radius: float) -> bool:
    var d: Vector3 = p-slot.pos
    var n: Vector3 = slot.normal
    var r: float = slot.size
    var offset := d-n*clampf(d.dot(n),0.0,2.1*r)
    return minf(Vector2(d.x,d.z).length(),offset.length())<r+radius

func _open(cover: TriangleMesh, start: int, pool: Array) -> void:
    for i in range(start,candidates.size()):
        var row: Array = candidates[i]
        var p: Vector3 = row[0]
        if occupied(p,0.018): continue
        if cover and not cover.intersect_segment(p*MAG+UP,p*MAG-UP).is_empty(): continue
        pool.append(row)

func publish(root: Node3D, glass: Batch, mica: Batch, grains: Batch) -> void:
    var faces := mica.positions.duplicate()
    faces.append_array(grains.positions)
    var cover: TriangleMesh
    if not faces.is_empty():
        cover = TriangleMesh.new()
        cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*faces)
    var pool := []
    _open(cover,0,pool)
    # Refine compact rims without changing the reserved site or the rock.
    for steps: int in [82,124,170]:
        if pool.size()>=540: break
        var start := candidates.size()
        _survey(steps)
        _open(cover,start,pool)
    var area := []
    var count := mini(540,pool.size())
    var priority: Array[Vector2] = []
    for i in count:
        var row: Array = pool[floori((i+0.5)*pool.size()/count)]
        area.append(row)
        var score: float = 0.56*row[1].y+0.12*row[0].z+rng.randf()
        priority.append(Vector2(-score,i))
    priority.sort()
    var life := []
    var target := rng.randi_range(36,48)
    for step: float in [0.19,0.14,0.095,0.056,0.024,0.008]:
        for entry in priority:
            var row: Array = area[int(entry.y)]
            var free := true
            for old: Array in life:
                var d: Vector3 = row[0]-old[0]
                if d.x*d.x+d.z*d.z<step*step:
                    free = false
                    break
            if free: life.append(row)
            if life.size()>=target: break
        if life.size()>=target: break
    # The outer hull alone would miss indentations and the ends of ledges.
    # Use the shared exact projected triangle distances, then include every
    # unmatched edge of the upward-facing rock triangles in the minimum.
    var edges := Grains._shelves(slab)
    # Queries are outside every convex crystal projection by construction.
    # Measure distance to its perimeter, avoiding thousands of glass triangles.
    var rim := Geometry2D.convex_hull(edges)
    var banks := Proximity.new()
    banks.index(edges,2)
    var blockers := Proximity.new()
    var outlines := PackedVector2Array()
    for hull in hulls:
        for i in range(1,hull.size()):
            outlines.append(hull[i-1])
            outlines.append(hull[i])
    blockers.index(outlines,2)
    var coating := Proximity.new()
    var projected := PackedVector2Array()
    for v in faces: projected.append(Vector2(v.x,v.z))
    coating.index(projected,3)
    var center := Vector2(slot.pos.x,slot.pos.z)
    for row: Array in area:
        var q := Vector2(row[0].x,row[0].z)
        var shore := banks.distance2(q,INF)
        var gap := maxf(0.0,q.distance_to(center)-float(slot.size))
        var best := blockers.distance2(q,minf(shore,gap*gap))
        row.append(sqrt(coating.distance2(q,best)))
        row.append(sqrt(shore))
    root.set_meta("life_spots",life.filter(func(row): return row[2]>0))
    root.set_meta("life_area",area)
    Survey.publish(root,glass.positions,[slab.positions,mica.positions,grains.positions])
    if Survey.crowns:
        root.set_meta("life_field",{rim=rim,boxes=boxes,keys_by_part={0:glass.coords},shelves=true})
    if Survey.ground: root.set_meta("life_top",[ground,MAG])

# A pair of bounding-box levels over contiguous runs of edges or triangles.
# The same query serves the dense planting pool and sparse bead sites.
class Proximity:
    const RUN := 12
    var stride: int
    var points: PackedVector2Array
    var groups: Array[Rect2] = []
    var leaves: Array[Rect2] = []

    func index(data: PackedVector2Array, width: int) -> void:
        points = data
        stride = width
        for start in range(0,data.size(),RUN*stride):
            var box := Rect2(data[start],Vector2.ZERO)
            for i in range(start+1,mini(start+RUN*stride,data.size())):
                box = box.expand(data[i])
            if leaves.size()%RUN==0: groups.append(box)
            else: groups[-1] = groups[-1].merge(box)
            leaves.append(box)

    func distance2(p: Vector2, best: float) -> float:
        for k in groups.size():
            var g := groups[k]
            if p.distance_squared_to(p.clamp(g.position,g.end))>=best: continue
            for j in range(k*RUN,mini((k+1)*RUN,leaves.size())):
                var b := leaves[j]
                if p.distance_squared_to(p.clamp(b.position,b.end))>=best: continue
                var start := j*RUN*stride
                for i in range(start,mini(start+RUN*stride,points.size()),stride):
                    var u := points[i]
                    var v := points[i+1]
                    best = minf(best,Grains._gap2(p,u,v))
                    if stride==3:
                        var w := points[i+2]
                        if Geometry2D.point_is_inside_triangle(p,u,v,w): return 0.0
                        best = minf(best,Grains._gap2(p,v,w))
                        best = minf(best,Grains._gap2(p,w,u))
        return best
