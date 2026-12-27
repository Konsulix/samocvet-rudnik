## All queries are on CPU faces. The glass, spar and moving sections
## project separate footprints, leaving the gaps between prisms available.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Bed := preload("res://scripts/astra/realgar_bed.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const N := Bed.Relief.N
const SCALE := 32.0

var outlines: Array[PackedVector2Array] = []
var boxes: Array[Rect2] = []
var top := TriangleMesh.new()

func _cover(points: PackedVector3Array, pad: float) -> void:
    if points.is_empty(): return
    var xz := PackedVector2Array()
    for p in points: xz.append(Vector2(p.x,p.z))
    var poly := Geometry2D.convex_hull(xz)
    if poly.size()<4: return
    var grown := Geometry2D.offset_polygon(poly,pad,Geometry2D.JOIN_SQUARE)
    if not grown.is_empty(): poly = grown[0]
    var box := Rect2(poly[0],Vector2.ZERO)
    for p in poly: box = box.expand(p)
    boxes.append(box)
    outlines.append(poly)

func _clearance(p: Vector2, gap: float, start := 0) -> float:
    var best := gap*gap
    for i in range(start,boxes.size()):
        var box := boxes[i]
        if p.distance_squared_to(p.clamp(box.position,box.end))>=best: continue
        var poly := outlines[i]
        if Geometry2D.is_point_in_polygon(p,poly): return 0.0
        for k in poly.size():
            var q := Geometry2D.get_closest_point_to_segment(p,poly[k-1],poly[k])
            best = minf(best,p.distance_squared_to(q))
        if best<0.0001: return 0.0
    return sqrt(best)

# The upper profile includes the rim flakes. A horizontal disc has to
# stay on that rock as well as clearing each mineral's whole silhouette.
func _shelves(root: Node3D, wall: Bed) -> void:
    var map := wall.profile
    var area := []
    var spots := []
    var step := map.extent/float(N)
    var cell := minf(step.x,step.y)
    var depth := PackedInt32Array()
    depth.resize(N*N)
    for i in range(N+1,N*(N-1)):
        var y := map.data[2*i]
        if y<=Bed.Relief.EMPTY: continue
        depth[i] = 1+mini(depth[i-1],depth[i-N])
    for i in range(N*(N-1)-1,N,-1):
        depth[i] = mini(depth[i],1+mini(depth[i+1],depth[i+N]))
    for z in range(3,N-3,3):
        for x in range(3+z%2,N-3,3):
            var d := depth[z*N+x]
            if d<2: continue
            var point := (Vector2(x,z)-Vector2.ONE*(0.5*(N-1)))*step
            var gap := _clearance(point,minf(0.39,(d-1)*0.68*cell))
            if gap<0.012: continue
            var p := Vector3(point.x,0.0,point.y)*SCALE
            var hit := top.intersect_segment(p+Vector3.UP*SCALE*2.0,p-Vector3.UP*SCALE*2.0)
            if hit.is_empty() or hit.normal.y<0.48: continue
            p = hit.position/SCALE
            if p.y<wall.plan.seat(p.x,p.z).y-0.18: continue
            area.append([p,hit.normal,gap])
    # Prefer strong front ledges, then keep a spread of independent seats.
    area.sort_custom(func(a: Array,b: Array) -> bool:
            return a[2]+a[0].z*0.066>b[2]+b[0].z*0.066)
    for row: Array in area:
        var spaced := true
        for old: Array in spots:
            if old[0].distance_squared_to(row[0])<0.012:
                spaced = false
                break
        if spaced: spots.append(row)
        if spots.size()==48: break
    root.set_meta("life_spots",spots)
    root.set_meta("life_area",area)
    root.set_meta("companion_slot",{})

func publish(root: Node3D, plan: Group, glass: Batch, wall: Bed, guest: Guest,
        coats: PackedVector3Array) -> void:
    if not wall:
        Group.Floater.publish(root)
        if Survey.enabled: Survey.publish(root,glass.faces(),[])
        return
    var rock := wall.batch.faces()
    var rest := [rock]
    for i in plan.bodies.size():
        var body := plan.bodies[i]
        var pad := 0.007+body.radius*0.103
        if i in plan.shards or i<plan.sections: pad += 0.028
        _cover(glass.positions.slice(glass.starts[i],glass.starts[i+1]),pad)
    if guest:
        var other := guest.spar.batch.positions if guest.spar else guest.batch.faces()
        _cover(other,0.011)
        rest.append(other)
    if not coats.is_empty():
        # Keep each group of adjacent grains separate on widely spaced teeth.
        for start in range(0,coats.size(),72*16):
            _cover(coats.slice(start,mini(start+72*16,coats.size())),0.004)
        rest.append(coats)
    if Survey.enabled or Survey.crowns:
        Survey.publish(root,glass.faces(),rest)
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock)
    _shelves(root,wall)
    if Survey.ground: root.set_meta("life_top",[top,SCALE])
    if Survey.crowns: root.set_meta("life_field",{outlines=outlines})

func protect_buds(root: Node3D, first: int) -> void:
    # The bridge's compact outline path must also see every future bud.
    if not root.has_meta("life_geometry"): return
    var parts: Array = root.get_meta("life_geometry")
    var checkpoint := boxes.size()
    for i in range(first,parts.size()):
        _cover(parts[i],0.014)

    # Ground.take reserves the socket. The mature crystal can lean beyond
    # it, so trim both sets of sites a second time against its full crown.
    for key in ["life_area","life_spots"]:
        var free := []
        for row: Array in root.get_meta(key):
            var p: Vector3 = row[0]
            var gap := _clearance(Vector2(p.x,p.z),row[2],checkpoint)
            if gap>0.012: free.append([p,row[1],gap])
        root.set_meta(key,free)
