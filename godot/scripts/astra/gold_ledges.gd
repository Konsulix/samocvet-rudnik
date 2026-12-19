## Ground that remains available for the card's plants. The projections of
## all gold and companion triangles form a conservative overhead mask. A
## sloping ledge may carry a stem only if both it and its head fit.
extends RefCounted

const Lode := preload("res://scripts/astra/gold_lode.gd")
const Sites := preload("res://scripts/astra/gold_sites.gd")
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

# In a very crowded cluster the only exposed shoulder can be narrower
# than two cells. Check small rings against the actual three meshes.
func _narrow_slot(sites: Sites) -> Dictionary:
    var vs := sites.bed.rock.positions
    var ns := sites.bed.rock.normals
    var slot := {}
    var best := 0.0
    var axis := Vector3.UP*3.0*K
    for i in range(0,vs.size(),3):
        var n := ns[i]
        if n.y<0.44: continue
        var p := (vs[i]+vs[i+1]+vs[i+2])/3.0
        if sites._blocked(p,Vector3.UP) or sites._blocked(p,n): continue
        var extent := 1.0+2.1*Vector2(n.x,n.z).length()
        for gap: float in [0.062,0.043,0.029,0.019]:
            var r := gap/extent
            if r<=best: break
            var clear := true
            for j in 12:
                var a := TAU*j/12.0
                var q := (p+Vector3(cos(a),0,sin(a))*gap)*K
                var hit := sites.bed.skin.intersect_segment(q+axis,q-axis)
                if hit.is_empty() or absf(hit.position.y-q.y)>1.65*gap*K:
                    clear = false
                    break
                if sites._blocked(hit.position/K,Vector3.UP):
                    clear = false
                    break
            if clear:
                best = r
                slot = {"pos":p,"normal":n,"size":r}
                break
    return slot

func _publish(root: Node3D,seed_v: int,sites: Sites) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x9ea271
    var vs := sites.bed.rock.positions
    var normals := sites.bed.rock.normals
    var choices := []
    var slot := {}
    var best := -INF
    var center := Vector3.ZERO
    var radius := 0.0
    for i in range(0,vs.size(),3):
        var n := normals[i]
        if n.y<0.35: continue
        var p := (vs[i]+vs[i+1]+vs[i+2])/3.0
        var x := floori(p.x/CELL)+MIDDLE
        var z := floori(p.z/CELL)+MIDDLE
        if x<=0 or x>=GRID-1 or z<=0 or z>=GRID-1: continue
        var gap := (free[z*GRID+x]-1.0)*CELL-0.001
        if gap<0.012: continue
        if sites._blocked(p,Vector3.UP) or sites._blocked(p,n): continue
        choices.append([p,n,gap])
        # Include the horizontal reach of a tilted stem of height 2.1R.
        var r := minf(0.191,gap/(1.0+2.1*Vector2(n.x,n.z).length()))
        var score := r*(0.94+0.11*n.y+0.09*p.z+rng.randf()*0.06)
        if score>best:
            best = score
            slot = {"pos":p,"normal":n,"size":r}
            center = p
            radius = gap
    var area := []
    var life := []
    var ranks: Array[Vector2] = []
    for row: Array in choices:
        var p: Vector3 = row[0]
        var room := Vector2(p.x-center.x,p.z-center.z).length()-radius
        if room<=0.013: continue
        var d := minf(row[2],room)
        var score: float = rng.randf()+0.63*d+0.32*row[1].y+0.15*p.z
        ranks.append(Vector2(score,area.size()))
        area.append([p,row[1],d])
    ranks.sort()
    ranks.reverse()
    for rank in ranks:
        var entry: Array = area[int(rank.y)]
        var p: Vector3 = entry[0]
        var fit := true
        for other: Array in life:
            if p.distance_squared_to(other[0])<0.012:
                fit = false
                break
        if fit: life.append(entry)
        if life.size()>=44: break
    var dense := []
    var limit := mini(540,area.size())
    for i in limit:
        dense.append(area[floori((i+0.5)*area.size()/limit)])
    if slot.is_empty():
        slot = _narrow_slot(sites)
    if not slot.is_empty():
        root.set_meta("companion_slot",slot)
    root.set_meta("life_area",dense)
    root.set_meta("life_spots",life)
