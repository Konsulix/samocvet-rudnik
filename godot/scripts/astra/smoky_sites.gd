## Open ledges on a finished quartz specimen. Work in root coordinates.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const MAG := 64.0
const STEP := Vector2(0.754877666,0.569840291)

const BLOCK := 24*3
const GROUP := 16
var cover := TriangleMesh.new()
var ground := TriangleMesh.new()
var projected := PackedVector2Array()
var boxes: Array[Rect2] = []
var groups: Array[Rect2] = []

# Consecutive triangles belong to the same crystal or grain. Retain the
# individual edges, using two levels of bounds just to skip distant faces.
func _index(faces: PackedVector3Array) -> void:
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*faces)
    for start in range(0,faces.size(),BLOCK):
        var box := Rect2(Vector2(faces[start].x,faces[start].z),Vector2.ZERO)
        for i in range(start,mini(start+BLOCK,faces.size())):
            var q := Vector2(faces[i].x,faces[i].z)
            projected.append(q)
            box = box.expand(q)
        if boxes.size()%GROUP==0: groups.append(box)
        else: groups[-1] = groups[-1].merge(box)
        boxes.append(box)

# Only called for points outside all projected triangles. Their nearest
# contact is on an edge, including the closing edge of the top of the slab.
func _radius(q: Vector2, rim: PackedVector2Array) -> float:
    var best := INF
    for i in rim.size():
        var foot := Geometry2D.get_closest_point_to_segment(q,rim[i-1],rim[i])
        best = minf(best,foot.distance_squared_to(q))
    for k in groups.size():
        var group := groups[k]
        if q.distance_squared_to(q.clamp(group.position,group.end))>=best: continue
        for j in range(k*GROUP,mini((k+1)*GROUP,boxes.size())):
            var box := boxes[j]
            if q.distance_squared_to(q.clamp(box.position,box.end))>=best: continue
            for i in range(j*BLOCK,mini((j+1)*BLOCK,projected.size()),3):
                var a := projected[i]
                var b := projected[i+1]
                var c := projected[i+2]
                if q.distance_squared_to(q.clamp(a.min(b).min(c),a.max(b).max(c)))>=best: continue
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b)))
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,b,c)))
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,c,a)))
    return sqrt(best)

func pin(q: Vector2) -> Vector3:
    var hit := ground.intersect_segment(Vector3(q.x,4.0,q.y)*MAG,Vector3(q.x,-2.0,q.y)*MAG)
    if hit.is_empty(): return Vector3.INF
    return hit.position/MAG

func _survey(root: Node3D,rock: Matrix) -> Array:
    # A low-discrepancy sequence covers the whole top even if most of a
    # compact ledge is hidden. Cast through the full height of the specimen.
    var scale_up := Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)
    ground.create_from_faces(scale_up*rock.batch.positions)
    if Survey.ground: root.set_meta("life_top",[ground,MAG])
    var rim := PackedVector2Array()
    var box := Rect2()
    for p in rock.lip:
        var q := Vector2(p.x,p.z)
        rim.append(q)
        box = box.expand(q)
    var samples := []
    var uv := Vector2(0.5,0.5)
    for i in 48000:
        uv = (uv+STEP).posmod(1.0)
        var q := box.position+box.size*uv
        var a := Vector3(q.x,4.0,q.y)*MAG
        var b := Vector3(q.x,-2.0,q.y)*MAG
        if not cover.intersect_segment(a,b).is_empty(): continue
        var hit := ground.intersect_segment(a,b)
        if hit.is_empty() or hit.normal.y<0.6: continue
        if not Geometry2D.is_point_in_polygon(q,rim): continue
        samples.append([hit.position/MAG,hit.normal])
        if samples.size()==800: break
    return samples

static func _spread(samples: Array) -> Array:
    var chosen := []
    var centers := PackedVector2Array()
    for spacing: float in [0.175,0.12,0.083,0.052,0.032,0.017,0.006,0.001]:
        for row: Array in samples:
            var q := Vector2(row[0].x,row[0].z)
            var free := true
            for other in centers:
                if q.distance_squared_to(other)<spacing*spacing:
                    free = false
                    break
            if free:
                chosen.append(row)
                centers.append(q)
                if chosen.size()==60: return chosen
    return chosen

func publish(root: Node3D,rock: Matrix,crystals: Batch,spar: Batch,grains: Batch) -> void:
    var faces := crystals.positions+spar.positions+grains.positions
    _index(faces)
    var samples := _survey(root,rock)
    Survey.publish(root,crystals.positions,[rock.batch.positions,spar.positions,grains.positions])
    var rim := PackedVector2Array()
    for v in rock.lip: rim.append(Vector2(v.x,v.z))
    if Survey.crowns:
        var blockers := []
        for cut in rock.plan.prisms:
            var bounds := AABB()
            for face in cut.faces:
                for v in face: bounds = bounds.expand(v*cut.radius)
            blockers.append({bounds=bounds,inverse=Transform3D(cut.frame,cut.origin).inverse()})
        root.set_meta("life_field",{rim=rim,boxes=blockers,keys_by_part={0:crystals.coords},flower_limit=150000})
    # No companion yet. Measure the actual horizontal disk to the lip
    # and all projected triangles before reserving a share of the best one.
    var rows := _spread(samples)
    for row: Array in rows:
        row.append(_radius(Vector2(row[0].x,row[0].z),rim))
    var slot := {}
    var best := -INF
    var reach := 0.0
    for row: Array in rows:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var tilt := 1.0+2.1*Vector2(n.x,n.z).length()
        var radius := minf(0.21,0.94*row[2]/tilt)
        var score := radius*(1.0+0.22*p.z+0.16*n.y)
        if score>best:
            slot = {"pos":p,"normal":n,"size":radius}
            reach = radius*tilt
            best = score
    if slot.is_empty():
        root.set_meta("companion_slot",{})
        root.set_meta("life_spots",[])
        root.set_meta("life_area",[])
        return
    var center := Vector2(slot.pos.x,slot.pos.z)
    var life := []
    for row: Array in rows:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap<=0.0: continue
        life.append([row[0],row[1],minf(row[2],gap)])
        if life.size()==42: break
    var area := []
    for row: Array in samples:
        var q := Vector2(row[0].x,row[0].z)
        var gap := center.distance_to(q)-reach
        if gap<=0.0: continue
        var distance := float(row[2]) if row.size()>2 else _radius(q,rim)
        area.append([row[0],row[1],minf(gap,distance)])
        if area.size()==540: break
    root.set_meta("companion_slot",slot)
    root.set_meta("life_spots",life)
    root.set_meta("life_area",area)
