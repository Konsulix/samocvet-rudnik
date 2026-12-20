## A placement plan made from the finished triangles in specimen space.
## The two consumers (the game and our own scatter) share the same clearings.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
const MAX_RADIUS := 0.156
const LIFE_RADIUS := 0.018
var life := []
var area := []
var slot := {}
var shadows: Array[PackedVector3Array] = []
var pockets: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var bed: Matrix

func _init(seed_v: int, matrix: Matrix) -> void:
    bed = matrix
    rng.seed = seed_v ^ 0x22215997

# Use the whole projected outline, even for an arch overhead. Supporting
# lines give a conservative lower bound on space for a vertical cylinder.
func shade(prism: Batch, center: Vector3) -> void:
    var points := PackedVector2Array()
    for v in prism.positions:
        points.append(Vector2(v.x,v.z))
    var rim := Geometry2D.convex_hull(points)
    var lines := PackedVector3Array()
    for i in range(1,rim.size()):
        var edge := rim[i]-rim[i-1]
        if edge.length_squared()<1e-14: continue
        var n := Vector2(edge.y,-edge.x).normalized()
        if n.dot(Vector2(center.x,center.z)-rim[i])>0.0: n = -n
        # Nearly coincident projected corners can give an unreliable
        # edge direction. Never let a supporting line cut the actual hull.
        var support := n.dot(rim[i])
        for p in points: support = maxf(support,n.dot(p))
        lines.append(Vector3(n.x,n.y,support))
    shadows.append(lines)

func _clearance(p: Vector3) -> float:
    var best := INF
    for lines in shadows:
        var d := -INF
        for line in lines:
            d = maxf(d,p.x*line.x+p.z*line.y-line.z)
            if d >= best: break
        if d <= LIFE_RADIUS: return 0.0
        best = minf(best,d)
    return best

# Check for support around the edge of the free disk. Do not select
# a point on the very lip solely because it is far from the crystals.
func _seat(p: Vector3, radius: float) -> bool:
    for i in 8:
        var delta := Vector2.from_angle(PI*i*0.25)*radius
        var foot := bed.pin(p+Vector3(delta.x,0,delta.y))
        if not foot.is_finite() or absf(foot.y-p.y)>0.044+0.64*radius:
            return false
    return true

func _floor(samples: Array, rock: TriangleMesh) -> float:
    var tris := bed.surface
    var total := 0.0
    var open := 0.0
    for i in range(0,tris.size(),3):
        var a := tris[i]
        var b := tris[i+1]
        var c := tris[i+2]
        # Weight by projected triangle area. The tiny triangles at the
        # centre would otherwise count as much as the broad outer rim.
        var face := (c-a).cross(b-a)
        if face.y <= 0.0: continue
        total += face.y
        var p := a*0.31+b*0.36+c*0.33
        var gap := _clearance(p)
        if gap <= LIFE_RADIUS: continue
        open += face.y
        var n := face.normalized()
        if n.y < 0.61: continue
        if _exposed(rock,p,n):
            samples.append([p,n,gap,rng.randf(),i])
    return open/maxf(total,0.00001)

# A folded side wall can rise above the edge of the cap.
func _exposed(rock: TriangleMesh, p: Vector3, n: Vector3) -> bool:
    var hit := rock.intersect_segment((p+Vector3.UP)*32.0,(p-Vector3.UP)*32.0)
    return not hit.is_empty() and p.distance_to(hit.position/32.0)<=0.00005 and n.dot(hit.normal)>=0.9995

# Subdivide only after the slot and the sparse pockets are fixed. Sample
# all three corners of each exposed facet, then finer rows on narrow rims.
func _fill_rim(choices: Array, rock: TriangleMesh) -> void:
    var tris := bed.surface
    var center: Vector3 = slot.pos
    var gap: float = slot.size+0.037
    for steps: int in [2,3,4,5]:
        if area.size()>=750: break
        for row: Array in choices:
            var i: int = row[4]
            var n: Vector3 = row[1]
            for x in steps:
                for y in range(steps-x):
                    var z := steps-1-x-y
                    if x==y and y==z: continue
                    var p := (tris[i]*(x+1.0/3.0)+tris[i+1]*(y+1.0/3.0)+tris[i+2]*(z+1.0/3.0))/steps
                    if (p.x-center.x)**2+(p.z-center.z)**2 < gap*gap: continue
                    var room := _clearance(p)
                    if room>LIFE_RADIUS and _exposed(rock,p,n):
                        area.append([p,n,room])

func _pick_slot(samples: Array) -> void:
    var best := -INF
    for row in samples:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var r := minf(MAX_RADIUS,row[2]-0.006)
        var quality: float = 0.012*row[3]+0.034*p.z+0.071*(n.y-0.8)
        while r>=0.075 and r+quality>best:
            if _seat(p,r):
                best = r+quality
                slot = {"pos":p,"normal":n,"size":r}
                break
            r *= 0.77

func _pick_life(choices: Array, target: int) -> void:
    area.clear()
    life.clear()
    pockets.clear()
    if slot.is_empty(): return
    var center: Vector3 = slot.pos
    var gap: float = slot.size+0.037
    for row in choices:
        var p: Vector3 = row[0]
        if (p.x-center.x)**2+(p.z-center.z)**2 >= gap*gap:
            area.append([p,row[1],row[2]])
    if area.is_empty(): return
    for spacing: float in [0.18,0.126,0.093,0.070,0.048,0.032]:
        var start := rng.randi_range(0,area.size()-1)
        for i in area.size():
            var row: Array = area[(start+i)%area.size()]
            var p: Vector3 = row[0]
            var n: Vector3 = row[1]
            if spacing > 0.10 and (n.y<0.73 or row[2]<0.043): continue
            var free := true
            for site in pockets:
                var dx := p.x-site.x
                var dz := p.z-site.z
                if dx*dx+dz*dz < spacing*spacing:
                    free = false
                    break
            if free:
                life.append(row)
                pockets.append(p)
                if life.size()==target: return

func plan(terrain: PackedVector3Array, kind := "medium") -> bool:
    slot.clear()
    var rock := TriangleMesh.new()
    rock.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*terrain)
    var choices := []
    var target := rng.randi_range(27,39)
    var open := _floor(choices,rock)
    if kind == "medium" and open < 0.38: return false
    if kind == "wide" and open < 0.62: return false
    _pick_slot(choices)
    _pick_life(choices,target)
    # A compact rim needs a supported seat and a few clear patches,
    # without growing to medium size just to meet the dense sample quota.
    if kind == "compact":
        if life.size()<12 or area.size()<40: return false
        _fill_rim(choices,rock)
        return true
    return area.size()>=600 and life.size()>=20 and not slot.is_empty()

func allows(p: Vector3, radius: float) -> bool:
    if not slot.is_empty():
        var center: Vector3 = slot.pos
        var gap: float = slot.size + radius
        if (p.x-center.x)**2+(p.z-center.z)**2 < gap*gap: return false
    var r := LIFE_RADIUS+radius
    for q in pockets:
        var dx := p.x-q.x
        var dz := p.z-q.z
        if dx*dx+dz*dz < r*r: return false
    return true
