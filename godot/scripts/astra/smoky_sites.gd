## Open ledges on a finished quartz specimen. Work in root coordinates.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const MAG := 64.0
const STEP := Vector2(0.754877666,0.569840291)

static func _survey(rock: Matrix,faces: PackedVector3Array) -> Array:
    # A low-discrepancy sequence covers the whole top even if most of a
    # compact ledge is hidden. Cast through the full height of the specimen.
    var scale_up := Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)
    var ground := TriangleMesh.new()
    var cover := TriangleMesh.new()
    ground.create_from_faces(scale_up*rock.batch.positions)
    cover.create_from_faces(scale_up*faces)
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

static func publish(root: Node3D,rock: Matrix,crystals: Batch,spar: Batch,grains: Batch) -> void:
    var faces := crystals.positions+spar.positions+grains.positions
    var samples := _survey(rock,faces)
    # No companion yet. Measure the actual horizontal disk to the lip
    # and all projected triangles before reserving a share of the best one.
    var remote := {"pos":Vector3(10,0,10),"size":0.0}
    var rows := Grains._measure(_spread(samples),faces,remote,rock.lip,rock.batch)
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
    var center := Vector2(slot.pos.x,slot.pos.z)
    var life := []
    for row: Array in rows:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap<=0.0: continue
        life.append([row[0],row[1],minf(row[2],gap)])
        if life.size()==42: break
    var area := []
    for row: Array in samples:
        if center.distance_to(Vector2(row[0].x,row[0].z))<=reach: continue
        area.append(row)
        if area.size()==540: break
    root.set_meta("companion_slot",slot)
    root.set_meta("life_spots",life)
    root.set_meta("life_area",area)
