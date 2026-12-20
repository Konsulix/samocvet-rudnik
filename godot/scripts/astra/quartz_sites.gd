## A vertical survey of the finished specimen. The same projection excludes
## overhangs, small buds, the underside of a bridge and individual wires.
extends RefCounted

const Crag := preload("res://scripts/astra/quartz_crag.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SCALE := 128.0
const BLOCK := 24*3
const GROUP := 16
var cover := TriangleMesh.new()
var projected := PackedVector2Array()
var boxes: Array[Rect2] = []
var groups: Array[Rect2] = []

# Consecutive triangles belong to the same crystal or grain. Retain the
# individual edges, using two levels of bounds just to skip distant faces.
func _index(faces: PackedVector3Array) -> void:
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)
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
func _radius(q: Vector2, rim: PackedVector2Array, solids := PackedVector3Array(), cut := -INF) -> float:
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
                if cut!=-INF and solids[i].y<cut and solids[i+1].y<cut and solids[i+2].y<cut: continue
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,a,b)))
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,b,c)))
                best = minf(best,q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,c,a)))
    return sqrt(best)

func _probe(crag: Crag, q: Vector2, rows: Array) -> void:
    var p := Vector3(q.x,0,q.y)
    var hit := crag.top.intersect_segment((p+Vector3.UP*2.0)*Crag.MAG,(p-Vector3.UP*2.0)*Crag.MAG)
    if hit.is_empty() or hit.normal.y<0.58: return
    if not cover.intersect_segment((p+Vector3.UP*4.0)*SCALE,(p-Vector3.UP*2.0)*SCALE).is_empty(): return
    if not Geometry2D.is_point_in_polygon(q,crag.rim): return
    rows.append([hit.position/Crag.MAG,hit.normal,q])

func _survey(crag: Crag) -> Array:
    var rows := []
    # Staggered rows in XZ avoid sampling the hub of the radial mesh more
    # densely than its outer ledges. Subdivide only on crowded beds.
    var step := crag.extent*2.44/Vector2(62,48)
    for y in 48:
        for x in 62:
            _probe(crag,step*Vector2(x-30.75+0.5*(y%2),y-23.5),rows)
    if rows.is_empty():
        for i in range(0,crag.cap_size,3):
            var v := crag.slab.positions
            var p := (v[i]+v[i+1]+v[i+2])/3.0
            _probe(crag,Vector2(p.x,p.z),rows)
    for level in 6:
        if rows.size()>=620: break
        var sources := rows.size()
        step *= 0.41
        for i in sources:
            var q: Vector2 = rows[i][2]
            for j in 6:
                _probe(crag,q+step*Vector2.from_angle(j*TAU/6.0),rows)
    return rows

func publish(root: Node3D, crag: Crag, faces: PackedVector3Array) -> void:
    _index(faces)
    var rows := _survey(crag)
    var count := mini(rows.size(),640)
    var candidates := []
    var slot := {}
    var best := -INF
    for i in count:
        var row: Array = rows[floori((i+0.5)*rows.size()/count)]
        var q: Vector2 = row[2]
        var gap := _radius(q,crag.rim)
        candidates.append([row[0],row[1],gap])
        # Favour a front ledge with room to grow. Reserve only part of
        # the disk, keeping a margin for surface relief and neighbouring life.
        var radius := minf(0.19,0.72*gap)
        var score: float = radius*(0.62+0.38*row[1].y+0.23*q.y/crag.extent.y)
        if score>best:
            best = score
            slot = {pos=row[0],normal=row[1],size=radius}
    var area := []
    var spots := []
    if not slot.is_empty():
        var center := Vector2(slot.pos.x,slot.pos.z)
        for row in candidates:
            var q := Vector2(row[0].x,row[0].z)
            var room: float = q.distance_to(center)-slot.size
            if room<=0.0: continue
            row[2] = minf(row[2],room)
            area.append(row)
        area.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
        var chosen := PackedVector2Array()
        for spacing: float in [0.24,0.17,0.12,0.08,0.05,0.03,0.015,0.006,0.001]:
            for row in area:
                if row[2]<spacing*0.17: break
                var q := Vector2(row[0].x,row[0].z)
                var free := true
                for other in chosen:
                    if q.distance_squared_to(other)<spacing*spacing:
                        free = false
                        break
                if free:
                    chosen.append(q)
                    spots.append(row)
                    if spots.size()>=42: break
            if spots.size()>=32: break
    var dense := []
    var total := mini(540,area.size())
    var bounds := Rect2(crag.rim[0],Vector2.ZERO)
    for v in crag.rim: bounds=bounds.expand(v)
    for i in total:
        var row: Array = area[floori((i+0.5)*area.size()/total)]
        # A crown above a pebble can use more room than its stem, but
        # both disks must stop at the very same rim and companion slot.
        if Survey.crowns and i%7==0:
            var q := Vector2(row[0].x,row[0].z)
            var room := q.distance_to(Vector2(slot.pos.x,slot.pos.z))-float(slot.size)
            row.append(minf(room,_radius(q,crag.rim,faces,row[0].y+0.02*bounds.size.x)))
        dense.append(row)
    root.set_meta("companion_slot",slot)
    root.set_meta("life_spots",spots)
    root.set_meta("life_area",dense)
