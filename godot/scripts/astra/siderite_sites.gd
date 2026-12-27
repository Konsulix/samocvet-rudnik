## Vertical clearance above the displaced wall. Project each rhomb
## separately, each bent plate one interval at a time. A convex outline
## overestimates the obstacle but cannot admit a plant inside a saddle.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Host := preload("res://scripts/astra/siderite_host.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const SCALE := Host.SCALE
const GUTTER := .004

var top: TriangleMesh
var field := Survey.Field.new()
var rows := []
var box: AABB

func _hull(v: PackedVector3Array, first: int, end: int, moving := false) -> void:
    if first==end: return
    var points := PackedVector2Array()
    for i in range(first,end):
        points.append(Vector2(v[i].x,v[i].z))
    if moving:
        # Maximum movement at a corner under an 18 degree rotation.
        # The lower stations are fixed, including their small offshoots.
        var rim := Geometry2D.convex_hull(points)
        points.clear()
        for p in rim:
            for j in 8: points.append(p+Vector2.from_angle(j*PI/4.)*.126)
    field.add(points)

func _obstacles(bodies: Batch, starts: PackedInt32Array, guest: PackedVector3Array,
        frost: PackedVector3Array, looped: bool) -> void:
    # First the folded plates, in groups of 24 quads. If the plate
    # snapped there are still two caps and no bridge across the gap.
    var faces := bodies.positions
    for i in range(0,starts[0],144):
        var moving := looped and absf(bodies.optical[i*4+1]-2.)<.89
        _hull(faces,i,mini(starts[0],i+144),moving)
    for i in starts.size():
        var end := starts[i+1] if i+1<starts.size() else faces.size()
        _hull(faces,starts[i],end)
    _hull(guest,0,guest.size())
    for i in range(0,frost.size(),576):
        _hull(frost,i,mini(frost.size(),i+576))

func _gap(q: Vector2, radius: float) -> float:
    var best := radius*radius
    for j in field.groups.size():
        var extent := field.groups[j]
        if q.distance_squared_to(q.clamp(extent.position,extent.end))>=best: continue
        for i in range(j*Survey.Field.GROUP,mini((j+1)*Survey.Field.GROUP,field.bounds.size())):
            var bounds := field.bounds[i]
            if q.distance_squared_to(q.clamp(bounds.position,bounds.end))>=best: continue
            var hull := field.outlines[i]
            if Geometry2D.is_point_in_polygon(q,hull): return .0
            for k in range(1,hull.size()):
                var nearest := Geometry2D.get_closest_point_to_segment(q,hull[k-1],hull[k])
                best = minf(best,nearest.distance_squared_to(q))
    return sqrt(best)-GUTTER

func _support(q: Vector2) -> Dictionary:
    return top.intersect_ray(Vector3(q.x,3.,q.y)*SCALE,Vector3.DOWN)

func _stable(q: Vector2, y: float, radius: float) -> bool:
    for j in 8:
        var other := _support(q+Vector2.from_angle(j*TAU/8.)*radius)
        if other.is_empty() or absf(other.position.y/SCALE-y)>.025+.72*radius: return false
    return true

func _probe(q: Vector2, limit: float) -> void:
    var hit := _support(q)
    if hit.is_empty() or hit.normal.y<.56: return
    var gap := _gap(q,limit)
    var p: Vector3 = hit.position/SCALE
    while gap>.009:
        if _stable(q,p.y,gap):
            rows.append([p,hit.normal,gap*.94])
            return
        gap *= .563

func _scan() -> void:
    var span := box.get_longest_axis_size()
    var extent := Vector2(box.size.x,box.size.z)
    var start := Vector2(box.position.x,box.position.z)
    # Densify on a steep, crowded concretion only.
    for n: int in [29,47]:
        var shape := Vector2(n,n*.77)
        for j in int(shape.y):
            for i in n:
                var q := start+Vector2(i+.25+.5*(j%2),j+.5)*extent/shape
                _probe(q,span*.124)
        if rows.size()>=52: break
    rows.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])

func _spots() -> Array:
    var spots := []
    for gap: float in [.099,.058,.031,.013]:
        var limit := gap*box.get_longest_axis_size()
        for row: Array in rows:
            var ok := true
            for other: Array in spots:
                if row[0].distance_squared_to(other[0])<limit*limit:
                    ok=false
                    break
            if ok: spots.append(row)
            if spots.size()==48: return spots
    return spots

func publish(root: Node3D, rock: Host, bodies: Batch, starts: PackedInt32Array,
        guest: PackedVector3Array, frost: PackedVector3Array, looped: bool) -> void:
    if not rock:
        Survey.publish(root,bodies.positions,[PackedVector3Array(),frost])
        return
    var wall := rock.blocks.positions
    Survey.publish(root,bodies.positions,[wall,guest,frost])
    if rock.section:
        top = TriangleMesh.new()
        top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*wall)
    else:
        top=rock.surface
    for part in root.get_children():
        if part is MeshInstance3D and part.has_meta("base"):
            box=part.get_aabb()
            break
    _obstacles(bodies,starts,guest,frost,looped)
    _scan()
    root.set_meta("life_area",rows)
    root.set_meta("life_spots",_spots())
    # The companion, if any, is already part of the survey.
    root.set_meta("companion_slot",{})
    if Survey.crowns: root.set_meta("life_field",{outlines=field.outlines})
    if Survey.ground: root.set_meta("life_top",[top,SCALE])
