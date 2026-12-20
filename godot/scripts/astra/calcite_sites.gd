## All distances are radii in the horizontal plane of the specimen.
## Reserve a companion disk first, then survey the finished growth.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Host := preload("res://scripts/astra/calcite_host.gd")
const Companion := preload("res://scripts/astra/calcite_companion.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SCALE := 32.0
const GROUP := 8
const BLOCK := 36 # Keep neighbouring grain triangles together.

var bed: Host
var rock := TriangleMesh.new()
var slot := {}
var lip := PackedVector2Array()
var projected := PackedVector2Array()
var groups: Array[Rect2] = []
var boxes: Array[Rect2] = []

func _xz(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)

func _init(seam: Seam, guest: Companion) -> void:
    bed = seam.bed
    var vs := bed.points
    var ids := bed.indices
    var mesh := PackedVector3Array()
    var edges := {}
    for i in range(0,ids.size(),3):
        var a := vs[ids[i]]
        var b := vs[ids[i+1]]
        var c := vs[ids[i+2]]
        mesh.append(a*SCALE)
        mesh.append(b*SCALE)
        mesh.append(c*SCALE)
        # Cancel interior edges of the upward-facing sheets.
        if (c-a).cross(b-a).y<=0.0: continue
        for j in 3:
            var u := ids[i+j]
            var v := ids[i+(j+1)%3]
            if not edges.erase(Vector2i(v,u)):
                edges[Vector2i(u,v)] = true
    rock.create_from_faces(mesh)
    for edge: Vector2i in edges:
        lip.append(_xz(vs[edge.x]))
        lip.append(_xz(vs[edge.y]))
    var shadows: Array[PackedVector2Array] = []
    for gem in seam.gems:
        var points := PackedVector2Array()
        for face in gem.faces:
            for v in face: points.append(_xz(gem.to_root(v)))
        shadows.append(Geometry2D.convex_hull(points))
    if guest:
        var points := PackedVector2Array()
        for p in guest.ore.positions: points.append(_xz(p))
        shadows.append(Geometry2D.convex_hull(points))
    _reserve(shadows)

func _support(p: Vector2) -> Dictionary:
    return rock.intersect_segment(Vector3(p.x,4,p.y)*SCALE,Vector3(p.x,-2,p.y)*SCALE)

func pin(p: Vector2) -> Vector3:
    var hit := _support(p)
    return Vector3.INF if hit.is_empty() else hit.position/SCALE

func _stable(p: Vector2, height: float, radius: float) -> bool:
    for j in 8:
        var hit := _support(p+Vector2.from_angle(j*PI*0.25)*radius)
        if hit.is_empty() or absf(hit.position.y/SCALE-height)>0.041+0.6*radius:
            return false
    return true

func _reserve(shadows: Array[PackedVector2Array]) -> void:
    var best := -INF
    # Prefer broad shelves facing the player. A smaller, steeper shelf
    # is still useful if the low end of a lance overhangs the whole rim.
    for density: int in [23,47,83]:
        for y in density:
            for x in density:
                var q := (Vector2(x+0.5,y+0.5)/density-Vector2(0.5,0.5))*2.2*Vector2(bed.width,bed.depth)
                var hit := _support(q)
                if hit.is_empty() or hit.normal.y<0.44: continue
                var p: Vector3 = hit.position/SCALE
                var quality: float = 0.044*hit.normal.y+0.028*q.y/bed.depth
                var room := 0.16
                if room+quality<=best: continue
                for hull in shadows:
                    if Geometry2D.is_point_in_polygon(q,hull):
                        room = 0.0
                        break
                    for j in range(1,hull.size()):
                        var near := Geometry2D.get_closest_point_to_segment(q,hull[j-1],hull[j])
                        room = minf(room,q.distance_to(near)-0.011)
                    if room+quality<=best: break
                while room>0.006 and room+quality>best:
                    if _stable(q,p.y,room):
                        best = room+quality
                        slot = {"pos":p,"normal":hit.normal,"size":room}
                        break
                    room *= 0.79
        if not slot.is_empty(): return

func _index(faces: PackedVector3Array) -> void:
    for i in range(0,faces.size(),BLOCK):
        var box := Rect2(_xz(faces[i]),Vector2.ZERO)
        for k in range(i,mini(i+BLOCK,faces.size())):
            var v := _xz(faces[k])
            projected.append(v)
            box = box.expand(v)
        if boxes.size()%GROUP==0: groups.append(box)
        else: groups[-1] = groups[-1].merge(box)
        boxes.append(box)

# No artificial upper bound. A block can be skipped only when every
# triangle inside is further away than the closest known obstruction.
func _clearance(p: Vector2) -> float:
    var gap: float = p.distance_to(_xz(slot.pos))-slot.size
    var closest := gap*gap
    for i in range(0,lip.size(),2):
        var v := Geometry2D.get_closest_point_to_segment(p,lip[i],lip[i+1])
        closest = minf(closest,p.distance_squared_to(v))
    for k in groups.size():
        var group := groups[k]
        if p.distance_squared_to(p.clamp(group.position,group.end))>=closest: continue
        for j in range(k*GROUP,mini((k+1)*GROUP,boxes.size())):
            var box := boxes[j]
            if p.distance_squared_to(p.clamp(box.position,box.end))>=closest: continue
            var start := j*BLOCK
            for i in range(start,mini(start+BLOCK,projected.size()),3):
                var a := projected[i]
                var b := projected[i+1]
                var c := projected[i+2]
                if p.distance_squared_to(p.clamp(a.min(b).min(c),a.max(b).max(c)))>=closest: continue
                if Geometry2D.point_is_inside_triangle(p,a,b,c): return 0.0
                closest = minf(closest,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
                closest = minf(closest,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,b,c)))
                closest = minf(closest,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,c,a)))
    return sqrt(closest)

func _survey(cover: TriangleMesh, rows: Array, density: int) -> void:
    var center := _xz(slot.pos)
    var limit: float = slot.size+0.015
    for j in density:
        var z := ((j+0.5)/density-0.5)*2.34*bed.depth
        for i in density:
            var x := ((i+0.25+0.5*(j%2))/density-0.5)*2.34*bed.width
            var q := Vector2(x,z)
            if q.distance_squared_to(center)<limit*limit: continue
            var hit := _support(q)
            if hit.is_empty() or hit.normal.y<0.56: continue
            var p: Vector3 = hit.position/SCALE
            if cover.intersect_segment(Vector3(x,5,z)*SCALE,Vector3(x,-2,z)*SCALE).is_empty():
                rows.append([p,hit.normal])

func publish(root: Node3D, glass: Batch, young: Batch, coats: Array[Batch], guest: Companion) -> void:
    if Survey.enabled or Survey.crowns:
        var stone := PackedVector3Array()
        for i in bed.indices: stone.append(bed.points[i])
        var parts := [stone,young.positions]
        if guest: parts.append(guest.ore.positions)
        for coat in coats: parts.append(coat.positions)
        Survey.publish(root,glass.positions,parts)
        if Survey.crowns:
            root.set_meta("life_field",{rim=_rim(),boxes=[],keys_by_part={0:glass.coords}})
    if Survey.ground: root.set_meta("life_top",[rock,SCALE])
    var faces := glass.positions.duplicate()
    faces.append_array(young.positions)
    if guest: faces.append_array(guest.ore.positions)
    for coat in coats: faces.append_array(coat.positions)
    _index(faces)
    var cover := TriangleMesh.new()
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)
    var rows := []
    for density: int in [43,67,103,157]:
        _survey(cover,rows,density)
        if rows.size()>=540: break
    var area := []
    var count := mini(540,rows.size())
    for i in count:
        var sample: Array = rows[floori((i+0.5)*rows.size()/count)]
        sample.append(_clearance(_xz(sample[0])))
        area.append(sample)
    # Stratify the candidates over the same whole surface, favouring
    # the wider clearings but leaving room for smaller peripheral ledges.
    var options := []
    var probes := mini(108,count)
    for i in probes:
        var row: Array = area[floori((i+0.5)*count/probes)]
        if row[2]>0.0: options.append(row)
    options.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    var life := []
    for spacing: float in [0.115,0.057,0.0]:
        for row: Array in options:
            if life.size()>=48: break
            var clear := true
            for other: Array in life:
                if _xz(row[0]).distance_squared_to(_xz(other[0]))<=spacing*spacing:
                    clear = false
                    break
            if clear: life.append(row)
        if life.size()>=20: break
    root.set_meta("life_spots",life)
    root.set_meta("life_area",area)
    root.set_meta("companion_slot",slot)

# A conservative inner polygon for plant roots. Limit both ends of each
# sector by every lip edge that enters it, including small reentrant folds.
func _rim() -> PackedVector2Array:
    const N := 96
    var radii := PackedFloat32Array()
    radii.resize(N)
    radii.fill(4.0)
    for i in range(0,lip.size(),2):
        var a := lip[i]
        var b := lip[i+1]
        var reach := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b).length()
        var start := a.angle()*N/TAU
        var end := start+a.angle_to(b)*N/TAU
        for j in range(floori(minf(start,end)),ceili(maxf(start,end))+1):
            radii[posmod(j,N)] = minf(radii[posmod(j,N)],reach)
    var ring := PackedVector2Array()
    for i in N: ring.append(Vector2.from_angle(i*TAU/N)*radii[i])
    return ring
