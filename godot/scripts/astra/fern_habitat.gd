## One survey for volume, the garden and the flight controller.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Strata := preload("res://scripts/astra/fern_strata.gd")
const SCALE := 64.0
var rock := PackedVector3Array()
var solids := PackedVector3Array()
var protected := PackedVector3Array()
var keys := PackedVector2Array()
var bounds: Array[Rect2] = []
var intact := AABB()

func _volume(faces: PackedVector3Array) -> float:
    var six := 0.0
    for i in range(0,faces.size(),3):
        six += faces[i].dot(faces[i+1].cross(faces[i+2]))
    return absf(six)/6.0

## Reserve the fossil plane itself. Tiles retain real root-space triangles,
## so the tilted projection used for moss can follow their irregular rim.
func slab(piece: Strata, pose: Transform3D) -> void:
    var faces := piece.rock.facets(pose)
    rock.append_array(faces)
    if not Survey.crowns: return
    var buckets := {}
    for i in range(0,piece.split_faces,3):
        var index := piece.rock.triangles[i]
        if piece.rock.coord[index].x>0.245: continue
        var q := faces[i]
        var key := Vector2i(floori(3.2*q.x),floori(3.2*q.y))
        var group: Array = buckets.get_or_add(key,[])
        group.append(i)
    for indices: Array in buckets.values():
        var id := Vector2(keys.size(),0)
        for i: int in indices:
            for j in 3:
                protected.append(faces[i+j])
                keys.append(id)

func _columns() -> PackedVector2Array:
    var ids := PackedVector2Array()
    for start in range(0,solids.size(),288):
        var a := solids[start]
        var box := Rect2(Vector2(a.x,a.z),Vector2.ZERO)
        for i in range(start,mini(start+288,solids.size())):
            var v := solids[i]
            box = box.expand(Vector2(v.x,v.z))
            ids.append(Vector2(start,0))
        # Mesh.get_faces() rounds the collision faces to a 0.0001 grid.
        # Keep even a tangent planting disk clear after that rounding.
        bounds.append(box.grow(0.00015))
    return ids

func publish(root: Node3D) -> void:
    var box := AABB()
    for part in root.get_children():
        var b: AABB = part.transform*part.get_aabb()
        box = box.merge(b) if box.has_volume() else b
        if intact.has_volume() and not part.has_meta("base"):
            intact = intact.merge(b)
    var span := box.get_longest_axis_size()
    var scale_span := intact.get_longest_axis_size() if intact.has_volume() else span
    var host := _volume(rock)
    var mineral := _volume(solids)
    root.set_meta("mass",{rock=host,min=mineral,span=scale_span,units=host*2.7+mineral*2.7})
    root.set_meta("fragment_span",span)
    Survey.publish(root,solids,[rock,protected])
    if not Survey.crowns and not Survey.ground: return
    root.set_meta("life_field",{shelves=true,rim=PackedVector2Array(),boxes=[],
        keys_by_part={0:_columns(),2:keys}})
    var ground := TriangleMesh.new()
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock)
    root.set_meta("life_top",[ground,SCALE])
    var area := []
    var spots := []
    var rock_box := AABB(rock[0],Vector3.ZERO)
    for p in rock: rock_box = rock_box.expand(p)
    var delta := Vector3.UP*(rock_box.size.y+0.2)*SCALE
    var step := span*0.034
    var max_z := ceili(rock_box.size.z/step)
    var max_x := ceili(rock_box.size.x/step)
    for i in max_x:
        for j in max_z:
            var x := rock_box.position.x+(i+0.5)*step
            var z := rock_box.position.z+(j+0.5)*step
            var q := Vector2(x,z)
            var room := step*0.36
            for b in bounds:
                room = minf(room,q.distance_to(q.clamp(b.position,b.end)))
            if room<span*0.003: continue
            var ray := Vector3(x,rock_box.end.y+0.10,z)*SCALE
            var hit := ground.intersect_segment(ray,ray-delta)
            if hit.is_empty() or hit.normal.y<0.36: continue
            # Confirm the entire base disk on this ledge. The bridge
            # tests larger footprints on the same triangle mesh.
            var ok := true
            for k in 8:
                var d := Vector2.from_angle(k*TAU/8.0)*room*SCALE
                var start: Vector3 = hit.position+Vector3(d.x,room*1.6*SCALE,d.y)
                if ground.intersect_segment(start,start-Vector3.UP*(3.2*room*SCALE)).is_empty():
                    ok = false
                    break
            if not ok: continue
            var row := [hit.position/SCALE,hit.normal,room]
            area.append(row)
            if i%2==0 and j%2==0: spots.append(row)
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spots if not spots.is_empty() else area)
