## Vertical planting disks on the real eroded surface. A projected prism
## blocks its whole column, including the overhang of the large scroll.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/emerald_bed.gd")
const Cluster := preload("res://scripts/astra/emerald_cluster.gd")
const Prism := preload("res://scripts/astra/emerald_prism.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const RES := Bed.RES
const MAG := Bed.MAG

var bed: Bed
var area := []
var ledges := []
var hulls: Array[PackedVector2Array]=[]
var slot := {}
var guest := []
var cover := TriangleMesh.new()
var mask := PackedByteArray()
var texel: float

func _init(group: Cluster) -> void:
    bed=group.bed
    var raw := PackedVector3Array()
    for gem in group.bodies:
        hulls.append(gem.hull)
        for face in gem.coat.growth_faces:
            var a := gem.world(face[0])
            var b := gem.world(face[1])
            for i in range(2,face.size()):
                var c := gem.world(face[i])
                raw.append(a*MAG)
                raw.append(c*MAG)
                raw.append(b*MAG)
                b=c
    cover.create_from_faces(raw)
    texel=bed.rect.size[bed.rect.size.min_axis_index()]/float(RES)
    mask=bed.relief.duplicate()
    _measure()
    if not group.plan.guest.is_empty():
        guest=_pick(0.433,true)
        var free := area
        _reserve(guest[0],guest[2])
        if area.is_empty():
            area=free
            guest[2]*=0.67
            _reserve(guest[0],guest[2])
    var spare := _pick(0.154,false)
    slot={"pos":spare[0],"normal":spare[1],"size":spare[2]}
    var n: Vector3=slot.normal
    _reserve(slot.pos,slot.size*(1.0+2.1*Vector2(n.x,n.z).length()))

func _reserve(p: Vector3,r: float) -> void:
    var remaining := []
    for row: Array in area:
        var q: Vector3=row[0]-p
        var room := minf(row[2],Vector2(q.x,q.z).length()-r)
        if room>0.009: remaining.append([row[0],row[1],room])
    area=remaining

# Chebyshev distance is a lower bound for disk clearance. Inflating
# silhouettes by nearly one texel protects slanting roots at a broken edge.
func _clearance() -> PackedByteArray:
    var dist := PackedByteArray()
    dist.resize(RES*RES)
    for y in range(1,RES-1):
        for x in range(1,RES-1):
            var i := y*RES+x
            if mask[i]==0: continue
            dist[i]=1+mini(mini(dist[i-1],dist[i-RES]),mini(dist[i-RES-1],dist[i-RES+1]))
    for y in range(RES-2,0,-1):
        for x in range(RES-2,0,-1):
            var i := y*RES+x
            if dist[i]==0: continue
            dist[i]=mini(dist[i],1+mini(mini(dist[i+1],dist[i+RES]),mini(dist[i+RES-1],dist[i+RES+1])))
    return dist

func _measure() -> void:
    var dist := _clearance()
    for site: Array in bed.sites:
        var p: Vector3=site[0]
        var q := Vector2(p.x,p.z)
        var r := texel*(dist[site[2]+RES*site[3]]-0.84)
        if r<0.009: continue
        var best := 0.455*0.455
        for hull in hulls:
            if Geometry2D.is_point_in_polygon(q,hull):
                best=0.0
                break
            for j in range(1,hull.size()):
                var delta := q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,hull[j-1],hull[j]))
                best=minf(best,delta)
        var glass_distance := sqrt(best)-0.004
        if glass_distance<=0.009: continue
        # The guest's neighbours are pinned individually. Its upper
        # corners may overhang the rim, but never a beryl silhouette.
        ledges.append([p,site[1],minf(glass_distance,r*1.67+0.019)])
        area.append([p,site[1],minf(glass_distance,r)])

func visible(p: Vector3) -> bool:
    var start := p*MAG
    var end := start+Prism.VIEW*5.0*MAG
    return cover.intersect_segment(start,end).is_empty() and bed.ground.intersect_segment(start,end).is_empty()

func _pick(target: float,show: bool) -> Array:
    var best := -INF
    var seat := []
    for row: Array in (ledges if show else area):
        var p: Vector3=row[0]
        var n: Vector3=row[1]
        var slope := Vector2(n.x,n.z).length()
        var size := minf(target,row[2]*(0.98 if show else 0.96/(1.0+2.1*slope)))
        var score := size*(1.0+0.28*n.y)
        if show: score+=size*(1.07*p.z+0.31*p.y+0.17*absf(p.x)+0.40*n.y+0.31*n.z)
        else: score+=0.011*n.y-0.009*absf(p.z)
        if score<=best: continue
        if show:
            if not visible(p+Vector3.UP*size*0.17): score*=0.17
            elif not visible(p+Vector3.UP*size*0.68): score*=0.42
        if score>best:
            best=score
            seat=[p,n,size]
    return seat

# A disk reserved for a future partner must also accommodate a crystal
# grown along the site's tilted normal. Never put grains into that socket.
func occupied(p: Vector3,radius: float) -> bool:
    var d: Vector3=p-slot.pos
    var n: Vector3=slot.normal
    var r: float=slot.size
    var near := d-n*clampf(d.dot(n),0.0,2.1*r)
    if minf(Vector2(d.x,d.z).length(),near.length())<r+radius: return true
    if not guest.is_empty():
        var delta: Vector3=p-guest[0]
        if Vector2(delta.x,delta.z).length()<guest[2]+radius: return true
    return false

# Project one triangle at a time. Consecutive wire ends can be on
# opposite sides of the slab. Grouping by vertex count bridges clear rock.
var coat_mask := PackedByteArray()

func _coat(points: PackedVector3Array) -> void:
    if coat_mask.is_empty(): coat_mask.resize(RES*RES)
    var unit := Vector2.ONE*RES/bed.rect.size
    var offset := bed.rect.position
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var low := a.min(b).min(c)
        var high := a.max(b).max(c)
        var min_x := maxi(0,floori((low.x-offset.x)*unit.x))
        var min_z := maxi(0,floori((low.z-offset.y)*unit.y))
        var max_x := mini(RES-1,floori((high.x-offset.x)*unit.x))
        var max_z := mini(RES-1,floori((high.z-offset.y)*unit.y))
        for z in range(min_z,max_z+1):
            for x in range(min_x,max_x+1):
                var j := z*RES+x
                mask[j]=0
                coat_mask[j]=1

# Give moss the same full silhouettes seen by the tall plants. Otherwise
# its low-ceiling projection can plant under a suspended scroll. Packing
# an entire row segment into one rectangle keeps silver and druzy cheap.
func complete(root: Node3D,key: String,grown: Dictionary) -> void:
    if not Survey.crowns: return
    if key in ["coral","tufts"]:
        var parts: Array=root.get_meta("life_geometry")
        if not grown[key][0].is_empty(): _coat(parts[-1])
    var outlines: Array[PackedVector2Array]=hulls.duplicate()
    if not guest.is_empty(): outlines.append(_disk(guest[0],guest[2]))
    var limit: Vector3=slot.pos+slot.normal*(2.1*slot.size)
    var disk := _disk(slot.pos,slot.size)
    disk.append_array(_disk(limit,slot.size))
    outlines.append(Geometry2D.convex_hull(disk))
    if not coat_mask.is_empty():
        var step := bed.rect.size/RES
        for z in RES:
            var x := 0
            while x<RES:
                if not coat_mask[z*RES+x]:
                    x+=1
                    continue
                var start := x
                while x<RES and coat_mask[z*RES+x]: x+=1
                var a := bed.rect.position+step*Vector2(start,z)
                var b := bed.rect.position+step*Vector2(x,z+1)
                outlines.append(PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)]))
    root.set_meta("life_field",{outlines=outlines})

func _disk(p: Vector3,r: float) -> PackedVector2Array:
    var points := PackedVector2Array()
    for i in 20:
        points.append(Vector2(p.x,p.z)+Vector2.from_angle(i*TAU/20)*r*1.014)
    return points

func publish(root: Node3D,glass: Batch,visitor: Batch,grains: Batch) -> void:
    var others := [bed.slab.positions]
    if not visitor.positions.is_empty():
        others.append(visitor.positions)
    if not grains.positions.is_empty():
        others.append(grains.positions)
        _coat(grains.positions)
        var dist := _clearance()
        var kept := []
        for row: Array in area:
            var pos: Vector3=row[0]
            var q := (Vector2(pos.x,pos.z)-bed.rect.position)*RES/bed.rect.size
            var r := minf(row[2],texel*(dist[int(q.y)*RES+int(q.x)]-0.84))
            if r>0.01: kept.append([pos,row[1],r])
        area=kept
    var spots := []
    var order: Array[Vector2]=[]
    for i in area.size():
        var row: Array=area[i]
        order.append(Vector2(-minf(0.173,row[2])*(1.0+row[0].z*0.37+row[1].y*0.45),i))
    order.sort()
    for rank in order:
        var row: Array=area[int(rank.y)]
        var p: Vector3=row[0]
        var clear := true
        for other: Array in spots:
            if p.distance_squared_to(other[0])<0.034:
                clear=false
                break
        if clear: spots.append(row)
        if spots.size()==52: break
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spots)
    root.set_meta("companion_slot",slot)
    Survey.publish(root,glass.positions,others)

