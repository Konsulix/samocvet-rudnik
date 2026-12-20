## Ground that remains available for the card's plants. The projections of
## all gold and companion triangles form a conservative overhead mask. A
## sloping ledge may carry a stem only if both it and its head fit.
extends RefCounted

const Lode := preload("res://scripts/astra/gold_lode.gd")
const Sites := preload("res://scripts/astra/gold_sites.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const BLOCK := 72 # 24 triangles, usually all on the same crystal
var rim := PackedVector2Array()
var projected := PackedVector2Array()
var boxes: Array[Rect2] = []
var heights := PackedFloat32Array()

const GRID := 120
const CELL := 0.029
const MIDDLE := 60
const K := Lode.SCALE
var field := PackedInt32Array()
var free := PackedByteArray()

func _init(root: Node3D,seed_v: int,sites: Sites,metal: PackedVector3Array,extra: PackedVector3Array) -> void:
    field.resize(GRID*GRID)
    free.resize(GRID*GRID)
    _cover(metal)
    _cover(extra)
    _distance(sites.bed)
    rim = Grains._shelves(sites.bed.rock)
    _index(metal+extra)
    _publish(root,seed_v,sites)

# Integral rectangle differences. A triangle wholly between cell centres
# still blocks its home cell. Gaps near large triangles are conservative.
func _cover(points: PackedVector3Array) -> void:
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var lo := a.min(b).min(c)
        var hi := a.max(b).max(c)
        var left := clampi(floori(lo.x/CELL)+MIDDLE,1,GRID-2)
        var right := clampi(floori(hi.x/CELL)+MIDDLE,1,GRID-2)+1
        var top := clampi(floori(lo.z/CELL)+MIDDLE,1,GRID-2)*GRID
        var bottom := (clampi(floori(hi.z/CELL)+MIDDLE,1,GRID-2)+1)*GRID
        field[top+left] += 1
        field[top+right] -= 1
        field[bottom+left] -= 1
        field[bottom+right] += 1

func _distance(rock: Lode) -> void:
    var axis := Vector3.UP*3.0*K
    for z in range(1,GRID-1):
        for x in range(1,GRID-1):
            var i := z*GRID+x
            field[i] += field[i-1]+field[i-GRID]-field[i-GRID-1]
            if field[i]>0: continue
            var p := Vector3(x-MIDDLE+0.5,0,z-MIDDLE+0.5)*(CELL*K)
            if rock.skin.intersect_segment(p+axis,p-axis).is_empty(): continue
            free[i] = 1+mini(mini(free[i-1],free[i-GRID]),mini(free[i-GRID-1],free[i-GRID+1]))
    for z in range(GRID-2,0,-1):
        for x in range(GRID-2,0,-1):
            var i := z*GRID+x
            if free[i]==0: continue
            var d := mini(mini(free[i+1],free[i+GRID]),mini(free[i+GRID+1],free[i+GRID-1]))
            free[i] = mini(free[i],d+1)

# The grid only ranks candidates. Measure free disks against the actual
# triangles, including thin, oblique strands that miss the cell centres.
func _index(v: PackedVector3Array) -> void:
    for start in range(0,v.size(),BLOCK):
        var box := Rect2(Vector2(v[start].x,v[start].z),Vector2.ZERO)
        for i in range(start,mini(start+BLOCK,v.size()),3):
            heights.append(maxf(v[i].y,maxf(v[i+1].y,v[i+2].y)))
            for j in range(i,i+3):
                var p := Vector2(v[j].x,v[j].z)
                projected.append(p)
                box = box.expand(p)
        boxes.append(box)

func _clearance(point: Vector3,room: float) -> float:
    var p := Vector2(point.x,point.z)
    var best := room*room
    for i in range(0,rim.size(),2):
        best = minf(best,Grains._gap2(p,rim[i],rim[i+1]))
    for j in boxes.size():
        var box := boxes[j]
        if p.distance_squared_to(p.clamp(box.position,box.end))>=best: continue
        var start := j*BLOCK
        for i in range(start,mini(start+BLOCK,projected.size()),3):
            var a := projected[i]
            var b := projected[i+1]
            var c := projected[i+2]
            # Faces below the ledge constrain the foot, not the stem.
            var below := maxf(0,point.y-heights[int(i/3.0)])
            var d := below*below
            if d>=best: continue
            if Geometry2D.point_is_inside_triangle(p,a,b,c):
                if d==0: return 0.0
                best = d
            else:
                best = minf(best,d+Grains._gap2(p,a,b))
                best = minf(best,d+Grains._gap2(p,b,c))
                best = minf(best,d+Grains._gap2(p,c,a))
    return sqrt(best)

func _publish(root: Node3D,seed_v: int,sites: Sites) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x9ea271
    var vs := sites.bed.rock.positions
    var normals := sites.bed.rock.normals
    var choices := []
    var seats: Array[Vector2] = []
    for i in range(0,vs.size(),3):
        var n := normals[i]
        if n.y<0.35: continue
        var p := (vs[i]+vs[i+1]+vs[i+2])/3.0
        if sites._blocked(p,Vector3.UP) or sites._blocked(p,n): continue
        var x := clampi(floori(p.x/CELL)+MIDDLE,0,GRID-1)
        var z := clampi(floori(p.z/CELL)+MIDDLE,0,GRID-1)
        var gap := free[z*GRID+x]*CELL
        var reach := 1.0+2.1*Vector2(n.x,n.z).length()
        var score := (gap+0.006)*(0.94+0.11*n.y+0.09*p.z+rng.randf()*0.06)/reach
        seats.append(Vector2(score,choices.size()))
        choices.append([p,n,gap,i])
    seats.sort()
    var slot := {}
    var center := Vector3.ZERO
    var radius := 0.0
    for j in seats.size():
        var row: Array = choices[int(seats[-1-j].y)]
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var reach := 1.0+2.1*Vector2(n.x,n.z).length()
        var r := minf(0.191,_clearance(p,INF)*0.98/reach)
        if r>slot.get("size",0.0):
            center = p
            radius = reach*r
            slot = {"pos":p,"normal":n,"size":r}
        if j>=2 and not slot.is_empty() and (slot.size>=0.03 or j>=12): break
    if not slot.is_empty(): root.set_meta("companion_slot",slot)
    var area := []
    var ranks: Array[Vector2] = []
    for row: Array in choices:
        var p: Vector3 = row[0]
        var room := Vector2(p.x-center.x,p.z-center.z).length()-radius
        if room<=0.01: continue
        var d := minf(row[2],room)
        var score: float = rng.randf()*0.46+2.1*d+0.32*row[1].y+0.15*p.z
        ranks.append(Vector2(score,area.size()))
        area.append([p,row[1],room,row[3]])
    ranks.sort()
    ranks.reverse()
    var life := []
    # Narrow exposed arcs on compact pieces need closer spacing.
    for spacing: float in [0.127,0.071,0.032,0.009,0.0]:
        for rank in ranks:
            var entry: Array = area[int(rank.y)]
            var p: Vector3 = entry[0]
            var fit := true
            for other: Array in life:
                if p.distance_squared_to(other[0])<=spacing*spacing:
                    fit = false
                    break
            if not fit: continue
            var d := _clearance(p,entry[2])
            if d>0.0: life.append([p,entry[1],d])
            if life.size()>=44: break
        if life.size()>=20: break
    # The older dense map only recorded distance to the guest slot.
    # Start with exact disks. Other cells use the smaller of their
    # conservative empty square and the distance to the shelf boundary.
    var dense := life.duplicate()
    var seen := {}
    for row: Array in life: seen[row[0]]=true
    var limit := mini(540-life.size(),area.size())
    for i in limit:
        var entry: Array = area[floori((i+0.5)*area.size()/limit)]
        if seen.has(entry[0]): continue
        dense.append([entry[0],entry[1],_disk(entry[0],entry[2],life)])
    # Where the remaining rock is especially small, sample the interiors
    # of the same exposed faces, checking each new point independently.
    for pass_id in 40:
        if dense.size()>=300: break
        for entry: Array in area:
            var i: int = entry[3]
            var q := vs[i].lerp(vs[i+1],rng.randf()).lerp(vs[i+2],rng.randf())
            var p: Vector3 = entry[0].lerp(q,rng.randf_range(0.21,0.93))
            var room := Vector2(p.x-center.x,p.z-center.z).length()-radius
            if room<=0.01 or sites._blocked(p,Vector3.UP) or sites._blocked(p,entry[1]): continue
            dense.append([p,entry[1],_disk(p,room,life)])
            if dense.size()>=300: break
    root.set_meta("life_area",dense)
    root.set_meta("life_spots",life)

func _disk(p: Vector3,room: float,life: Array) -> float:
    var x := clampi(floori(p.x/CELL)+MIDDLE,0,GRID-1)
    var z := clampi(floori(p.z/CELL)+MIDDLE,0,GRID-1)
    var safe := maxf(0.0,(free[z*GRID+x]-1)*CELL)
    if safe>0.0:
        var q := Vector2(p.x,p.z)
        var limit := safe*safe
        for i in range(0,rim.size(),2):
            limit=minf(limit,Grains._gap2(q,rim[i],rim[i+1]))
        safe=sqrt(limit)
    # An offset within another measured clear column inherits its remainder.
    for other: Array in life:
        safe=maxf(safe,other[2]-p.distance_to(other[0]))
    return minf(room,safe)
