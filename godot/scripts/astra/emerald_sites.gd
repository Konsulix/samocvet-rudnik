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
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*group.glass.positions)
    for gem in group.bodies: hulls.append(gem.hull)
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
        if show: score+=size*(1.14*p.z+0.31*p.y+0.17*absf(p.x))
        else: score+=0.011*n.y-0.009*absf(p.z)
        if score<=best: continue
        if show and not visible(p+Vector3.UP*size*0.52): score*=0.24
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

# Mark every projected grain, including the space between the vertices.
# Small triangle blocks are consecutive along the strand or the quartz grain.
func _coat(points: PackedVector3Array) -> void:
    var unit := Vector2.ONE*RES/bed.rect.size
    for i in range(0,points.size(),36):
        var low := points[i]
        var high := low
        for j in range(i+1,mini(points.size(),i+36)):
            low=low.min(points[j])
            high=high.max(points[j])
        var a := ((Vector2(low.x,low.z)-bed.rect.position)*unit).floor()
        var b := ((Vector2(high.x,high.z)-bed.rect.position)*unit).floor()
        for z in range(maxi(int(a.y),0),mini(int(b.y)+1,RES)):
            for x in range(maxi(int(a.x),0),mini(int(b.x)+1,RES)):
                mask[z*RES+x]=0

func publish(root: Node3D,glass: Batch,visitor: Batch,grains: Batch) -> void:
    var others := [bed.slab.positions]
    var ids := {0:glass.coords}
    if not visitor.positions.is_empty():
        ids[others.size()+1]=visitor.coords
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
    if Survey.crowns:
        root.set_meta("life_field",{rim=PackedVector2Array(),boxes=[],keys_by_part=ids,shelves=true})
