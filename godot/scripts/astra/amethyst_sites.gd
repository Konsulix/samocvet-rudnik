## Sample the finished surfaces, including the overhang of a crescent.
## All meshes are still available as CPU batches on the build thread.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const VIEW := Vector3(-0.565,0.35,0.825)
const SCALE := 32.0
var rock: Batch
var lip: PackedVector3Array
var occupied_seats: PackedVector4Array
var faces := PackedVector3Array()
var cover := TriangleMesh.new()
var ground := TriangleMesh.new()
var rng := RandomNumberGenerator.new()
var candidates := []
var order: Array[Vector2] = []

func _init(seed_v: int, bed: Batch, rim: PackedVector3Array, seats: PackedVector4Array,
        crystals: Batch, carpet: Batch) -> void:
    rock = bed
    lip = rim
    occupied_seats = seats
    rng.seed = seed_v ^ 0x746203ef
    faces = crystals.positions.duplicate()
    faces.append_array(carpet.positions)
    var scale_up := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)
    ground.create_from_faces(scale_up*rock.positions)
    cover.create_from_faces(scale_up*faces)

func front(p: Vector3) -> bool:
    return cover.intersect_segment(p*SCALE,(p+Vector3(0,0.215,1)*6.0)*SCALE).is_empty()

func reserved(p: Vector3, r: float) -> bool:
    for s in occupied_seats:
        if p.distance_squared_to(Vector3(s.x,s.y,s.z))<pow(s.w+r,2): return true
    return false

func _sample(p: Vector3, n: Vector3) -> void:
    var q := p*SCALE
    var top := Vector3(q.x,5.0*SCALE,q.z)
    if not ground.intersect_segment(q+Vector3.UP*0.008,top).is_empty(): return
    # Reject the full vertical projection, even the buried heel of a prism.
    if not cover.intersect_segment(top,top+Vector3.DOWN*10.0*SCALE).is_empty(): return
    var room := INF
    for s in occupied_seats:
        room = minf(room,Vector2(p.x-s.x,p.z-s.z).length()-s.w)
    if room<0.015: return
    var score := 0.49*n.y+0.14*p.dot(VIEW)+0.13*n.dot(VIEW)+rng.randf()*0.32
    if cover.intersect_segment(q,(p+VIEW*6.0)*SCALE).is_empty(): score += 0.54
    order.append(Vector2(score,candidates.size()))
    candidates.append([p,n,room])

func _survey() -> void:
    var vs := rock.positions
    for pass_id in 33:
        for i in range(0,vs.size(),3):
            var n := rock.normals[i]
            if n.y<0.34: continue
            var a := vs[i]
            var b := vs[i+1]
            var c := vs[i+2]
            if pass_id==0:
                _sample((a+b+c)/3.0,n)
            else:
                var t := sqrt(rng.randf())
                _sample(a.lerp(b.lerp(c,rng.randf()),t),n)
        if candidates.size()>=750: break
    order.sort()
    order.reverse()

# Spread the short list before measuring exact distances to projected
# triangles. The companion gets first choice of the broadest ledges.
func _spread() -> Array:
    var selected := []
    var roots := PackedVector3Array()
    for gap: float in [0.19,0.13,0.085,0.051,0.028,0.012,0.001]:
        for rank in order:
            var row: Array = candidates[int(rank.y)]
            var p: Vector3 = row[0]
            var free := true
            for other in roots:
                if p.distance_squared_to(other)<gap*gap:
                    free = false
                    break
            if free:
                selected.append(row)
                roots.append(p)
                if roots.size()>=60: return selected
        if roots.size()>=46: break
    return selected

func publish(root: Node3D, grains: Batch) -> void:
    if not grains.positions.is_empty():
        faces.append_array(grains.positions)
        cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)
    _survey()
    var remote := {"pos":Vector3(10,0,10),"size":0.0}
    var spots := Grains._measure(_spread(),faces,remote,lip,rock)
    var best := -INF
    var slot := {}
    for row: Array in spots:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        for s in occupied_seats:
            row[2] = minf(row[2],Vector2(p.x-s.x,p.z-s.z).length()-s.w)
        # Keep both the upright and the tilted companion inside the disk.
        var radius := minf(0.21,0.96*row[2]/(1.0+2.1*Vector2(n.x,n.z).length()))
        var merit := radius*(1.0+0.16*n.y+0.13*clampf(p.dot(VIEW),-1.0,1.0))
        if merit>best:
            best = merit
            slot = {"pos":p,"normal":n,"size":radius}
    root.set_meta("companion_slot",slot)
    var axis: Vector3 = slot.normal
    var reach: float = slot.size*(1.0+2.1*Vector2(axis.x,axis.z).length())
    var center := Vector2(slot.pos.x,slot.pos.z)
    var life := []
    var floor_points := []
    for row: Array in spots:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap>0.015:
            life.append([row[0],row[1],minf(row[2],gap)])
            if life.size()==42: break
    for row: Array in candidates:
        var gap := center.distance_to(Vector2(row[0].x,row[0].z))-reach
        if gap>0.015: floor_points.append([row[0],row[1]])
    var dense := []
    var count := mini(540,floor_points.size())
    for i in count:
        dense.append(floor_points[floori((i+0.5)*floor_points.size()/count)])
    root.set_meta("life_spots",life)
    root.set_meta("life_area",dense)
