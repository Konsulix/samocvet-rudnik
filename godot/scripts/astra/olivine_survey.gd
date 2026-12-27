## The adapter grows the game's own plants and flights after build().
## All maps here are made from the CPU triangles in specimen space.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Group := preload("res://scripts/astra/olivine_group.gd")
const SCALE := 32.0
const GRID := 36
var top := TriangleMesh.new()
var outlines: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []

func _outline(points: PackedVector2Array) -> void:
    var hull := Geometry2D.convex_hull(points)
    if hull.size()<4: return
    var box := Rect2(hull[0],Vector2.ZERO)
    for p in hull: box=box.expand(p)
    bounds.append(box)
    outlines.append(hull)

# No vertical column may graze the projection of a solid. Use each
# crystal's real convex outline rather than one box around the cluster.
func _room(q: Vector2, gap: float) -> float:
    var best := gap*gap
    for i in bounds.size():
        var box := bounds[i]
        if q.distance_squared_to(q.clamp(box.position,box.end))>=best: continue
        var hull := outlines[i]
        if Geometry2D.is_point_in_polygon(q,hull): return 0.0
        for j in range(1,hull.size()):
            var near := Geometry2D.get_closest_point_to_segment(q,hull[j-1],hull[j])
            best=minf(best,q.distance_squared_to(near))
        if best<0.0001: return 0.0
    return sqrt(best)

func publish(root: Node3D, group: Group, glass: Batch, extras: Array) -> void:
    root.set_meta("companion_slot",{})
    root.set_meta("life_area",[])
    root.set_meta("life_spots",[])
    if not group.bed:
        Survey.publish(root,glass.positions,[])
        return
    var slab := group.bed.slab
    var rock := slab.positions
    var parts := [rock]
    for coat: Batch in extras:
        if not coat.positions.is_empty(): parts.append(coat.positions)
    Survey.publish(root,glass.positions,parts)
    if Survey.crowns:
        root.set_meta("life_field",{rim=PackedVector2Array(),shelves=true,
                boxes=[],keys_by_part={0:glass.coords}})
    for gem in group.gems:
        var points := PackedVector2Array()
        for loop in gem.solid.faces:
            for v in loop:
                var p := gem.world(v)
                points.append(Vector2(p.x,p.z))
        _outline(points)
    for coat: Batch in extras:
        # Split in small consecutive groups. A convex envelope of the
        # whole coat would close the spaces between opposite faces.
        var v := coat.positions
        for i in range(0,v.size(),288):
            var q := PackedVector2Array()
            for j in range(i,mini(i+288,v.size())):
                q.append(Vector2(v[j].x,v[j].z))
            _outline(q)
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock)
    if Survey.ground: root.set_meta("life_top",[top,SCALE])
    var rock_box := (root.get_node("Mantle") as MeshInstance3D).get_aabb()
    _sample(root,rock_box)

# The common growth reserves a disc at the foot of each bud. A tilted
# prism can be wider than that disc at its shoulders, especially the
# last, largest one. Clip both plant maps to the final projected bodies.
func reserve_buds(root: Node3D, parts: Array, first: int) -> void:
    if parts.size()<=first: return
    bounds.clear()
    outlines.clear()
    for i in range(first,parts.size()):
        var points := PackedVector2Array()
        for v: Vector3 in parts[i]: points.append(Vector2(v.x,v.z))
        _outline(points)
    for key in ["life_area","life_spots"]:
        var free := []
        for row: Array in root.get_meta(key):
            var p: Vector3=row[0]
            var gap := _room(Vector2(p.x,p.z),row[2])
            if gap>=0.011: free.append([p,row[1],gap])
        root.set_meta(key,free)

func _sample(root: Node3D, box: AABB) -> void:
    var step := maxf(box.size.x,box.size.z)/GRID
    var start := box.get_center()-Vector3.ONE*step*(GRID-1)*0.5
    start.y=box.end.y+0.1
    var down := Vector3.DOWN*(box.size.y+0.2)*SCALE
    var ground := {}
    for z in GRID:
        for x in GRID:
            var origin := (start+Vector3(x,0,z)*step)*SCALE
            var hit := top.intersect_segment(origin,origin+down)
            if hit.is_empty(): continue
            var p: Vector3=hit.position/SCALE
            var n: Vector3=hit.normal
            if n.y<0.29: continue
            var gap := _room(Vector2(p.x,p.z),step*6.0)
            if gap<0.011: continue
            ground[Vector2i(x,z)]=[p,n,gap]
    # Erode the occupied area by one cell at a time. This also handles
    # separate shelves around the lip of an open volcanic nodule.
    var edge := ground
    var area := []
    for layer in 6:
        var inside := {}
        for cell: Vector2i in edge:
            var row: Array=edge[cell]
            var done: bool=layer==5 or row[2]<step*(layer+1.12)
            if not done:
                for dz in range(-1,2):
                    for dx in range(-1,2):
                        if not edge.has(cell+Vector2i(dx,dz)):
                            done=true
                            break
                    if done: break
            if done:
                row[2]=minf(row[2],step*(layer+0.21))
                area.append(row)
            else: inside[cell]=row
        edge=inside
        if edge.is_empty(): break
    var spots := []
    for i in range(area.size()-1,-1,-1):
        var row: Array=area[i]
        if row[2]<0.019 or row[1].y<0.54: continue
        var good := true
        for seat: Array in spots:
            if seat[0].distance_squared_to(row[0])<step*step*4.9:
                good=false
                break
        if good: spots.append(row)
        if spots.size()==48: break
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spots)
