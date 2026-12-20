## Sample the upper envelope of the actual lode. Neither the tilted geode
## nor the crescent has a single planar rim in the card's vertical frame.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const SCALE := 32.0
const STEP := Vector2(0.754877666,0.569840291)

# Use equal projected area rather than triangle counts. Low-discrepancy
# rays keep the dense set distributed even where only a narrow lip is free.
static func _survey(seed_v: int, rock: Batch, faces: PackedVector3Array) -> Array:
    var ground := TriangleMesh.new()
    var cover := TriangleMesh.new()
    var large := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)
    ground.create_from_faces(large*rock.positions)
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
        companion: Batch) -> void:
    var faces := quartz.positions.duplicate()
    faces.append_array(grains.positions)
    if companion: faces.append_array(companion.positions)
    var rows := _survey(seed_v,rock,faces)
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
    var center := Vector2(slot.pos.x,slot.pos.z)
    var life := []
    var area := []
    for row: Array in spots:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap>0.012:
            life.append([row[0],row[1],minf(row[2],gap)])
            if life.size()==42: break
    for row: Array in rows:
        if center.distance_to(Vector2(row[0].x,row[0].z))>reach+0.012:
            area.append(row)
            if area.size()==540: break
    root.set_meta("companion_slot",slot)
    root.set_meta("life_spots",life)
    root.set_meta("life_area",area)
