## On-rock attachment sites in specimen space. All data is local to the
## worker. The vertical index distinguishes a ledge from a buried fold.
extends RefCounted

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Schist := preload("res://scripts/astra/garnet_schist.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const CELL := 0.116
const VIEW := Vector3(0,0.215,1)

var bed: Schist
var gems: Array[Crystal]
var rng := RandomNumberGenerator.new()
var cells := {}
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var radii := PackedFloat32Array()
var ranking: Array[Vector2] = []
var slot := {}
var life := []
var area := []
var roots := PackedVector3Array()

func _init(seed_v: int, rock: Schist, hosts: Array[Crystal]) -> void:
    bed = rock
    gems = hosts
    rng.seed = seed_v ^ 0x494ac96e
    _index()
    _survey()
    if ranking.is_empty():
        return
    _reserve()
    _spread()
    # On a steep seam only part of each fold faces up. Sample inside
    # those triangles again without changing the companion or scatter.
    if area.size()<650:
        _fill_ledges()

func _fill_ledges() -> void:
    var vs := bed.rock.positions
    for corner in 3:
        for i in range(0,vs.size(),3):
            var n := bed.rock.normals[i]
            if n.y<0.32: continue
            var p := (vs[i]+vs[i+1]+vs[i+2]+vs[i+corner]*3.0)/6.0
            var room := _clearance(p,n)
            if room>=0.014 and not in_slot(p,0.055) and _sky(p):
                area.append([p,n,room])
        if area.size()>=650: return

func _cell(p: Vector3) -> Vector2i:
    return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func _index() -> void:
    var vs := bed.rock.positions
    for i in range(0,vs.size(),3):
        var lo := _cell(vs[i].min(vs[i+1]).min(vs[i+2]))
        var hi := _cell(vs[i].max(vs[i+1]).max(vs[i+2]))
        for z in range(lo.y,hi.y+1):
            for x in range(lo.x,hi.x+1):
                var key := Vector2i(x,z)
                if not cells.has(key):
                    cells[key] = []
                cells[key].append(i)

func _sky(p: Vector3) -> bool:
    var vs := bed.rock.positions
    var source := p+Vector3.UP*0.00015
    for i: int in cells.get(_cell(p),[]):
        if Geometry3D.ray_intersects_triangle(source,Vector3.UP,vs[i],vs[i+1],vs[i+2])!=null:
            return false
    return true

# The circumsphere is only a quick first test. Near a stone, a separating
# plane gives a tighter bound for a cylinder rising up or along the normal.
# Aged planes survive all conditions, so the same site fits every version.
func _clearance(p: Vector3, n: Vector3) -> float:
    var room := INF
    for gem in gems:
        var d := gem.center-p
        var size := gem.radius*gem.cut*0.5
        var sky := (d-Vector3.UP*maxf(0,d.y)).length()-size
        var stem := (d-n*clampf(d.dot(n),0.0,0.54)).length()-size
        if minf(sky,stem)>=room:
            continue
        if sky < -0.39*size or d.length_squared()<0.33*size*size:
            return 0.0
        var inv := gem.frame.transposed()
        var pos := inv*(-d)
        var up := inv.y
        var axis := inv*n
        for i in gem.aged:
            var face := gem.planes[i]
            var margin := pos.dot(face.normal)-face.d*gem.radius
            if margin<=0.0:
                continue
            if face.normal.dot(up)>=0.0:
                sky = maxf(sky,margin)
            stem = maxf(stem,margin/(1.0+2.1*maxf(0,-face.normal.dot(axis))))
        room = minf(room,minf(sky,stem))
        if room<0.014:
            break
    return room

func _survey() -> void:
    var vs := bed.rock.positions
    var ns := bed.rock.normals
    var inv := bed.frame.transposed()
    for i in range(0,vs.size(),3):
        var n := ns[i]
        if n.y<0.32:
            continue
        var p := (vs[i]+vs[i+1]+vs[i+2])/3.0
        var room := _clearance(p,n)
        if room<0.014 or not _sky(p):
            continue
        var q := inv*p
        var reach := Vector2(q.x/bed.width,q.z/bed.depth).length()
        var strength := 1.21*minf(0.198,room)+0.32*n.y+0.21*p.z+0.074*n.z+0.04*p.y
        strength -= 0.83*(1.0-smoothstep(0.041,0.132,room))
        strength -= 0.45*absf(reach-0.71)+0.39*maxf(0.0,-0.039-q.y)
        if room>0.065 and _front(p+n*minf(room,0.19)):
            strength += 0.31
        strength += rng.randf_range(-0.041,0.041)
        ranking.append(Vector2(strength,positions.size()))
        positions.append(p)
        normals.append(n)
        radii.append(room)
    ranking.sort()

func _front(p: Vector3) -> bool:
    for gem in gems:
        var inv := gem.frame.transposed()
        var end := inv*(p-gem.center)/gem.radius
        if not Geometry3D.segment_intersects_convex(end+inv*VIEW*(4.0/gem.radius),end,gem.growth_planes).is_empty():
            return false
    return true

# Favour a small shelf with support on several sides of the stem.
func _support(p: Vector3, r: float) -> int:
    var vs := bed.rock.positions
    var hits := 0
    for j in 8:
        var offset := Vector2.from_angle(j*TAU/8.0)*r*0.74
        var q := p+Vector3(offset.x,0,offset.y)
        for i: int in cells.get(_cell(q),[]):
            var hit: Variant = Geometry3D.ray_intersects_triangle(q+Vector3.UP*r,Vector3.DOWN,
                vs[i],vs[i+1],vs[i+2])
            if hit!=null and absf(hit.y-q.y)<0.74*r:
                hits += 1
                break
    return hits

func _reserve() -> void:
    var score := -INF
    for j in mini(50,ranking.size()):
        var entry := ranking[-1-j]
        var i := int(entry.y)
        var r := minf(0.196,radii[i]*0.885)
        var hits := _support(positions[i],r)
        if hits<6 and r>0.115:
            var reduced := r*0.71
            var tighter := _support(positions[i],reduced)
            if tighter>hits:
                r = reduced
                hits = tighter
        var value := entry.x+0.098*hits+0.29*r
        if _front(positions[i]):
            value += 0.16
        if value>score:
            score = value
            slot = {"pos":positions[i],"normal":normals[i],"size":r}

func in_slot(p: Vector3, extra: float) -> bool:
    var off: Vector3 = p-slot.pos
    var n: Vector3 = slot.normal
    var r: float = slot.size
    var axis := n*clampf(n.dot(off),0.0,2.1*r)
    var up := Vector3.UP*clampf(off.y,0.0,2.1*r)
    return minf((off-axis).length(),(off-up).length()) < r+extra

func _spread() -> void:
    var goal := rng.randi_range(32,46)
    var choices: Array[Vector2] = []
    for i in positions.size():
        var p := positions[i]
        if in_slot(p,0.055):
            continue
        area.append([p,normals[i],radii[i]])
        var foot := 1.0-smoothstep(0.025,0.19,radii[i])
        var score := 0.29*foot+0.35*normals[i].y+0.29*p.z+rng.randf()*0.74
        if _front(p):
            score += 0.19
        choices.append(Vector2(score,i))
    choices.sort()
    choices.reverse()
    for distance: float in [0.163,0.117,0.081,0.054,0.028]:
        for entry in choices:
            var i := int(entry.y)
            var p := positions[i]
            var free := true
            for root in roots:
                if root.distance_squared_to(p)<distance*distance:
                    free = false
                    break
            if free:
                roots.append(p)
                life.append([p,normals[i],radii[i]])
                if roots.size()>=goal:
                    return
        if roots.size()>=24:
            return

# Keep attached grains off the reserved ledge and clear small stems.
func occupied(p: Vector3, radius: float) -> bool:
    if in_slot(p,radius):
        return true
    var reach := radius+0.011
    for root in roots:
        if p.y+radius<root.y:
            continue
        var x := p.x-root.x
        var z := p.z-root.z
        if x*x+z*z<reach*reach:
            return true
    return false

# Convert the convex host and its neighbours to separating planes in
# specimen axes. Leave room for the bevels, matrix and mica on the bed.
static func water_shape(drop: Enhydro, hand: float, hosts: Array[Crystal], matrix: Schist) -> void:
    var g := hosts[0]
    var bounds: Array[Plane] = []
    for side in g.planes:
        bounds.append(Plane(g.frame*side.normal,side.d-0.023))
    if matrix:
        var local := matrix.frame.transposed()*g.center
        var foot := (local.y-matrix.elevation(local.x,local.z)-0.055)/g.radius
        bounds.append(Plane(-matrix.frame.y,maxf(foot,0.09)))
    for i in range(1,hosts.size()):
        var other := hosts[i]
        var best := Plane()
        for side in other.growth_planes:
            var n := other.frame*side.normal
            var gap := (n.dot(g.center-other.center)-other.radius*side.d)/g.radius
            if gap>best.d: best = Plane(-n,gap)
        if best.d>0.05: bounds.append(best)
    drop.shape(bounds,g.radius,1.0-g.wear,g.tone,-hand,g.frame)
