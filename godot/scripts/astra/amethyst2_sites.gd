## Sample the upper envelope of the actual lode. Neither the tilted geode
## nor the crescent has a single planar rim in the card's vertical frame.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SCALE := 32.0
const STEP := Vector2(0.754877666,0.569840291)

# Use equal projected area rather than triangle counts. Low-discrepancy
# rays keep the dense set distributed even where only a narrow lip is free.
static func _survey(root: Node3D, seed_v: int, rock: Batch, faces: PackedVector3Array, ground: TriangleMesh) -> Array:
    var cover := TriangleMesh.new()
    var large := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)
    ground.create_from_faces(large*rock.positions)
    if Survey.ground: root.set_meta("life_top",[ground,SCALE])
    cover.create_from_faces(large*faces)
    var box := Rect2()
    for v in rock.positions:
        box = box.expand(Vector2(v.x,v.z))
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x746203ef
    var uv := Vector2(rng.randf(),rng.randf())
    var rows := []
    for i in 48000:
        uv = (uv+STEP).posmod(1.0)
        var q := box.position+uv*box.size
        var top := Vector3(q.x,5,q.y)*SCALE
        var low := Vector3(q.x,-5,q.y)*SCALE
        var hit := ground.intersect_segment(top,low)
        if hit.is_empty() or hit.normal.y<0.35: continue
        if not cover.intersect_segment(top,low).is_empty(): continue
        rows.append([hit.position/SCALE,hit.normal])
        if rows.size()==840: break
    return rows

static func pin(uv: Vector2, ground: TriangleMesh) -> Vector3:
    var hit := ground.intersect_segment(Vector3(uv.x,5,uv.y)*SCALE,Vector3(uv.x,-5,uv.y)*SCALE)
    if hit.is_empty() or hit.normal.y<0.15: return Vector3.INF
    return hit.position/SCALE

# Prefer level sites. Keep enough samples on steep, compact rims too.
static func _spread(rows: Array) -> Array:
    var shortlist := []
    var xz := PackedVector2Array()
    for step: float in [0.18,0.121,0.076,0.049,0.028,0.014,0.0]:
        for row: Array in rows:
            if row[1].y<0.71 and step>0.08: continue
            var p := Vector2(row[0].x,row[0].z)
            var free := true
            for other in xz:
                if p.distance_squared_to(other)<=step*step:
                    free = false
                    break
            if free:
                xz.append(p)
                shortlist.append(row)
                if shortlist.size()==60: return shortlist
    return shortlist

static func publish(root: Node3D, seed_v: int, rock: Batch, quartz: Batch, grains: Batch,
        companion: Batch, points: Array) -> TriangleMesh:
    var faces := quartz.positions.duplicate()
    faces.append_array(grains.positions)
    if companion: faces.append_array(companion.positions)
    var rest := [rock.positions,grains.positions]
    if companion: rest.append(companion.positions)
    Survey.publish(root,quartz.positions,rest)
    if Survey.crowns:
        # Amethyst has several disconnected ledges. Require roots to fit
        # their measured disk, but test the crown against every prism.
        # Small crystals share optical IDs. Give the collision survey
        # distinct runs so it can bound each body with one convex hull.
        var keys := PackedVector2Array()
        for i in points.size():
            var gem = points[i]
            var run := PackedVector2Array()
            run.resize(gem.last_vertex-gem.first_vertex)
            run.fill(Vector2(i,0))
            keys.append_array(run)
        root.set_meta("life_field",{rim=PackedVector2Array(),boxes=[],keys_by_part={0:keys}})
    var ground := TriangleMesh.new()
    var rows := _survey(root,seed_v,rock,faces,ground)
    # With no designated rim the common distance query uses all exposed
    # shelf edges. No companion exists yet, so exclude no near-field disk.
    var remote := {"pos":Vector3(10,0,10),"size":0.0}
    var spots := Grains._measure(_spread(rows),faces,remote,PackedVector3Array(),rock)
    var slot := {}
    var best := -INF
    var reach := 0.0
    for row: Array in spots:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var slope := 1.0+2.1*Vector2(n.x,n.z).length()
        var size := minf(0.21,0.95*row[2]/slope)
        var score := size*(1.0+0.21*n.y+0.16*p.z)
        if score>best:
            best = score
            slot = {"pos":p,"normal":n,"size":size}
            reach = size*slope
    if slot.is_empty():
        root.set_meta("companion_slot",{})
        root.set_meta("life_spots",[])
        root.set_meta("life_area",[])
        return ground
    var center := Vector2(slot.pos.x,slot.pos.z)
    var area := []
    # A disk centred at a neighbouring sample is safe up to the
    # measured clearance minus the distance between the two centres.
    # Include the exact measurements first so growth can use wide ledges.
    for row: Array in spots:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap>0.012: area.append([row[0],row[1],minf(row[2],gap)])
    var life := area.slice(0,42)
    var measured := area.size()
    for row: Array in rows:
        var q := Vector2(row[0].x,row[0].z)
        if center.distance_to(q)<=reach+0.012: continue
        var radius := 0.0
        var duplicate := false
        for i in measured:
            var other: Array = area[i]
            var delta := q.distance_to(Vector2(other[0].x,other[0].z))
            if delta==0.0:
                duplicate = true
                break
            radius = maxf(radius,other[2]-delta)
        if duplicate: continue
        area.append([row[0],row[1],radius])
        if area.size()==540: break
    area.sort_custom(func(x: Array,y: Array) -> bool: return x[2]>y[2])
    root.set_meta("companion_slot",slot)
    root.set_meta("life_spots",life)
    root.set_meta("life_area",area)
    return ground
