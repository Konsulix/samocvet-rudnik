## The skull supplies the usual survey in root space. Part zero is bone,
## part one is the only planting surface. Everything else is an obstacle.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Scan := preload("res://scripts/astra/skull_scan.gd")
const Rock := preload("res://scripts/astra/skull_rock.gd")

static func publish(root: Node3D,growth: RefCounted,plumes: PackedVector3Array) -> void:
    var rock: Rock = growth.rock
    var shell := PackedVector3Array()
    var other := PackedVector3Array()
    for key: String in growth.parts:
        var part: Scan = growth.parts[key]
        var dst := shell if key=="cranium" else other
        for i in part.faces: dst.append(part.verts[i])
    var parts := [shell,rock.batch.positions if rock else PackedVector3Array(),other,plumes]
    parts.append_array(root.get_meta("survey_crystals"))
    root.remove_meta("survey_crystals")
    root.set_meta("life_geometry",parts)
    if rock:
        root.set_meta("life_top",[rock.top,Rock.MAG])
        _ledges(root,rock,parts)
        if growth.g.mineral in growth.FIRE:
            root.set_meta("reserve_flock",true)
    else:
        _sutures(root,growth)

# Enclose entire triangles in each cell's hull, even if an edge crosses
# into the next cell. This leaves real gaps between horns and between buds.
static func _outlines(parts: Array) -> Array:
    var bins := {}
    for k in parts.size():
        if k==1: continue
        var v: PackedVector3Array = parts[k]
        for i in range(0,v.size(),3):
            var a := v[i]
            var key := Vector2i(floori(a.x*6),floori(a.z*6))
            if not bins.has(key): bins[key]=PackedVector2Array()
            var points: PackedVector2Array = bins[key]
            points.append(Vector2(a.x,a.z))
            points.append(Vector2(v[i+1].x,v[i+1].z))
            points.append(Vector2(v[i+2].x,v[i+2].z))
    var outlines := []
    for points: PackedVector2Array in bins.values():
        var hull := Geometry2D.convex_hull(points)
        if hull.size()>=4: outlines.append(hull)
    return outlines

static func _ledges(root: Node3D,rock: Rock,parts: Array) -> void:
    var outlines := _outlines(parts)
    root.set_meta("life_field",{outlines=outlines})
    var field := Survey.Field.new()
    for poly: PackedVector2Array in outlines: field.add(poly)
    var box := (root.get_node("Matrix") as MeshInstance3D).get_aabb()
    var width := maxf(box.size.x,box.size.z)
    var mask := Survey.Mask.new(field,box.get_center(),width)
    var area := []
    var spots := []
    var samples := 0
    var exposed := 0
    # Constrain only the buried foot. The bridge tests the full crown
    # against the same hulls and checks each stem against the relief.
    var step := width/26
    var pad := Vector3(1,0,1)*step*0.19
    for z in range(-13,14):
        for x in range(-13,14):
            var p := box.get_center()+step*Vector3(x,0,z)
            var seat := rock.hit(p)
            if seat.is_empty(): continue
            samples+=1
            if not mask.clear(p-pad,p+pad): continue
            exposed+=1
            if seat.normal.y<0.42: continue
            var row := [seat.position,seat.normal,step*0.18]
            area.append(row)
            if seat.normal.y>0.63 and x%2==0 and z%2==0: spots.append(row)
    root.set_meta("life_spots",spots if not spots.is_empty() else area)
    root.set_meta("life_area",area)
    rock.share.open=float(exposed)/maxi(samples,1)
    root.set_meta("rock_share",rock.share)

# A cast, a chased or gilded surface and a cloak stay clean even when
# partial. Roll among the remaining finds to give ~18% of all loose skulls.
static func eligible(skin: String) -> bool:
    return skin in ["bone","nacre","glass","agate","opal","geode"]

static func prepare(root: Node3D,sd: int,kinds: Array,explicit: bool) -> Array:
    var g: Dictionary = root.get_meta("skull_genes")
    if g.show=="rock": return kinds
    var allowed := ["flies"] if "flies" in kinds else []
    if not eligible(g.skin): return allowed
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x2da4c9
    if explicit:
        if "moss" in kinds: allowed.append("moss")
        elif "lichen" in kinds: allowed.append("lichen")
    elif rng.randf()<0.30:
        allowed.append("moss" if rng.randf()<0.56 else "lichen")
    return allowed

static func _sutures(root: Node3D,growth: RefCounted) -> void:
    if not eligible(growth.g.skin): return
    var part: Scan = growth.parts.cranium
    var order: Array[Vector2] = []
    var inv: Basis = growth.basis.transposed()
    var eye: Array = growth.lm.get("eye_front",Scan.FRILL_EYE if growth.g.beast=="triceratops" else [0.18,0.066,0.50])
    var radius := float(growth.lm.get("eye_r",0.104))
    var crust: PackedFloat32Array = growth.crust.cranium
    for i in part.verts.size():
        if crust[i]>0.13: continue
        var n := part.normals[i]
        if n.z+0.38*n.y<0.18: continue
        var p := inv*part.verts[i]
        var delta := Vector3(absf(p.x)-eye[0],p.y-eye[1],p.z-eye[2])
        var socket := absf(delta.length()-radius*1.22)
        var back := p.distance_to(growth.crown+Vector3(growth.hand*growth.width,-0.22,-0.28))
        if back>0.26 and socket>0.092: continue
        var score := 0.32*n.z+0.21*n.y+0.47*part.verts[i].z-1.6*minf(socket,back)
        order.append(Vector2(-score,i))
    order.sort()
    var spots := []
    for pair in order:
        var i := int(pair.y)
        var p := part.verts[i]
        var clear := true
        for row: Array in spots:
            if p.distance_to(row[0])<0.063:
                clear=false
                break
        if clear: spots.append([p,part.normals[i],0.09])
        if spots.size()==36: break
    root.set_meta("life_spots",spots)
