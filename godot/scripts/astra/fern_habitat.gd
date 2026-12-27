## One survey for volume, the garden and the flight controller.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Bedding := preload("res://scripts/astra/fern_bedding.gd")
const SCALE := 64.0
var rock := PackedVector3Array()
var solids := PackedVector3Array()
var barriers: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []

func _volume(faces: PackedVector3Array) -> float:
    var six := 0.0
    for i in range(0,faces.size(),3):
        six += faces[i].dot(faces[i+1].cross(faces[i+2]))
    return absf(six)/6.0

func _guard(points: PackedVector2Array) -> void:
    var poly := Geometry2D.convex_hull(points)
    if poly.size()<4: return
    var box := Rect2(poly[0],Vector2.ZERO)
    for p in poly: box = box.expand(p)
    barriers.append(poly)
    bounds.append(box)

func publish(root: Node3D, bed: Bedding, pose: Transform3D) -> void:
    var box := AABB()
    for part in root.get_children():
        var b: AABB = part.transform*part.get_aabb()
        box = box.merge(b) if box.has_volume() else b
    var span := box.get_longest_axis_size()
    var host := _volume(rock)
    var mineral := _volume(solids)
    root.set_meta("mass",{rock=host,min=mineral,span=span,units=host*2.7+mineral*2.7})
    Survey.publish(root,solids,[rock])
    if not Survey.crowns and not Survey.ground: return
    # Keep a column clear above each cluster. Broken specimens and
    # negative halves use their actual root-space triangles.
    if not solids.is_empty():
        var guard := PackedVector2Array()
        for v in solids: guard.append(Vector2(v.x,v.z))
        _guard(guard)
    # Reserve the central impression itself, leaving the shoulder and
    # the broken back to the living plants. This also guides the moss.
    for part in root.get_children():
        if not part.has_meta("base"): continue
        var mark := PackedVector2Array()
        for p in bed.specimens[0].samples:
            if absf(p.x)>0.42 or absf(p.y)>0.42: continue
            var point: Vector3 = pose*bed.at(p) if part==root.get_child(0) else part.transform*Vector3(p.x,p.y,-bed.height(p))
            mark.append(Vector2(point.x,point.z))
        _guard(mark)
    root.set_meta("life_field",{outlines=barriers})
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
            var room := step*0.57
            for b in bounds:
                room = minf(room,q.distance_to(q.clamp(b.position,b.end)))
            if room<span*0.003: continue
            var ray := Vector3(x,rock_box.end.y+0.10,z)*SCALE
            var hit := ground.intersect_segment(ray,ray-delta)
            if hit.is_empty() or hit.normal.y<0.36: continue
            var row := [hit.position/SCALE,hit.normal,room]
            area.append(row)
            if i%2==0 and j%2==0: spots.append(row)
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spots if not spots.is_empty() else area)
