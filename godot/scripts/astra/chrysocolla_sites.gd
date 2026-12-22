## Work in specimen coordinates. The chart may be nearly vertical, so
## a clear patch of the bed isn't necessarily clear for an upright plant.
extends RefCounted

const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const K := Bed.SCALE
const VIEW := Bed.VIEW
const UP := Vector3(0,VIEW.z,-VIEW.y)
const GRID := 112

var bed: Bed
var surfaces := {}
var rest := []
var outlines: Array[PackedVector2Array] = []
var used := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var mask := PackedInt32Array()
var space := PackedInt32Array()
var cell: float
var offset: Vector2

func _init(sd: int, b: Bed) -> void:
    bed = b
    rng.seed = sd ^ 0x57419d3a
    surfaces.rock = b.skin
    surfaces.ore = b.deposit
    rest.append(b.rock.positions)

func include(key: String, vertices: PackedVector3Array) -> void:
    var tm := TriangleMesh.new()
    tm.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*vertices)
    surfaces[key] = tm
    rest.append(vertices)

func blocked(p: Vector3, dir: Vector3) -> bool:
    var eye := (p+dir*0.00055)*K
    for name in surfaces:
        if not surfaces[name].intersect_segment(eye,eye+dir*(5.2*K)).is_empty():
            return true
    return false

# Rank real shoulders by exposure and by the space above them. Accessory
# groups can grow across the contact, but should leave the main window free.
func shoulder(kind: String, side: float, avoid: Vector3, size: float) -> Array:
    var layer := bed.blue if kind=="ore" else bed.rock
    var points := layer.positions
    var end := bed.ore_end if kind=="ore" else points.size()
    var best := -INF
    var seat := []
    for i in range(0,end,39):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var n := (c-a).cross(b-a).normalized()
        if n.length_squared()<0.5: continue
        var p := (a+b+c)/3.0
        var gain := n.dot(VIEW)
        var gap := (p-avoid).cross(VIEW).length()
        var value := gain*0.49+0.29*p.z+0.32*n.y+0.18*p.y+side*p.x*0.78
        value -= 0.81*absf(p.x-0.44*side)+0.23*absf(p.y)
        value += 1.18*smoothstep(0.13,0.65,gap)+rng.randf()*0.22
        if size>0:
            value += 0.39*gain+0.47*p.z+0.36*p.y+0.19*n.y-0.59*maxf(0.0,absf(p.x)-0.66)
        if value+2.6<best: continue
        if not blocked(p,VIEW): value+=1.61
        else: value-=1.5
        if not blocked(p,n): value+=0.25
        if size>0:
            var axis := (n*0.47+VIEW*0.26+Vector3.UP*0.78+Vector3.RIGHT*0.29*side).normalized()
            var tip := p+axis*size
            if not blocked(tip,VIEW): value+=0.39
            if not blocked(p.lerp(tip,0.53),VIEW): value+=0.29
            if not blocked(p,axis): value+=0.32
        if value>best:
            seat = [p,n]
            best = value
    return seat

# Find an actual visible facet close to the anatomical target. Even when
# a flake is missing, a callout must end on the surviving lip of the cut.
func mark(target: Vector3, kind := "ore", spread := 0.28) -> Array:
    var mesh: TriangleMesh = surfaces[kind]
    var best := -INF
    var chosen := []
    for i in 156:
        var radius := 0.0052*pow(float(i),1.116)
        if radius>spread and best>0.0: break
        var shift := Vector2.from_angle(i*2.39996323)*radius
        var center := (target+Vector3.RIGHT*shift.x+UP*shift.y)*K
        var hit := mesh.intersect_segment(center+VIEW*4.8*K,center-VIEW*4.8*K)
        if hit.is_empty(): continue
        var p: Vector3 = hit.position/K
        var n: Vector3 = hit.normal
        if n.dot(VIEW)<0.0: n = -n
        var gap := 1.0
        for other in used:
            var delta := p-other
            gap = minf(gap,Vector2(delta.x,delta.dot(UP)).length())
        var value := 0.48*n.dot(VIEW)-1.9*radius-0.32*target.distance_to(p)
        value += 1.07*smoothstep(0.06,spread,gap)
        # A first hit right on an edge can be the far side of the
        # same rolled lip. Test back towards the eye on every surface.
        if blocked(p,VIEW): value -= 4.0
        if value>best:
            chosen = [p,n.normalized()]
            best = value
    if chosen.is_empty():
        # Very small companion faces can fall between the search rays.
        chosen = [target,VIEW]
    used.append(chosen[0])
    return [chosen]

func labels(chips: Dictionary, targets: Dictionary) -> Dictionary:
    var pins := {}
    # Constrained features get first choice. A colour can point anywhere
    # on the old coat, far enough from those features in projection.
    for key in targets:
        var entry: Array = targets[key]
        pins[key] = mark(entry[0],entry[1],entry[2])
    if chips.has("chrysocolla_spindle"):
        var p := bed.center*bed.span
        pins.chrysocolla_spindle = mark(bed.frame*Vector3(p.x,p.y,0.28),"ore",0.31)
    if chips.has("atypical"):
        pins.atypical = mark(bed.frame*bed.peak,"ore",0.24)
    for key in chips:
        if not pins.has(key):
            pins[key] = mark(bed.frame*bed.peak,"ore",0.44)
    return pins

# Rasterise a conservative shadow of every solid. A rectangle contributes
# only four corner differences, independent of how many cells it spans.
func _block(a: Vector3,b: Vector3) -> void:
    var left := clampi(floori((a.x-offset.x)/cell),1,GRID-2)
    var right := clampi(floori((b.x-offset.x)/cell),1,GRID-2)+1
    var top := clampi(floori((a.z-offset.y)/cell),1,GRID-2)*GRID
    var bottom := (clampi(floori((b.z-offset.y)/cell),1,GRID-2)+1)*GRID
    mask[top+left] += 1
    mask[top+right] -= 1
    mask[bottom+left] -= 1
    mask[bottom+right] += 1

func _reserve(faces: PackedVector3Array) -> void:
    for i in range(0,faces.size(),3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        _block(a.min(b).min(c),a.max(b).max(c))

# Mask the whole height of each ridge. A moss tip placed under a high
# overhang may fit at rest but pass into the stone as the crown sways.
# Give the common bridge horizontal runs of the occupied projection
# instead of re-wrapping a continuous sheet as thousands of little gems.
func _columns() -> void:
    var counts := mask.duplicate()
    for y in range(1,GRID-1):
        var left := 0
        for x in range(1,GRID):
            var i := y*GRID+x
            counts[i] += counts[i-1]+counts[i-GRID]-counts[i-GRID-1]
            if counts[i]>0 and x<GRID-1:
                if left==0: left = x
            elif left>0:
                var a := offset+Vector2(left,y)*cell
                var b := offset+Vector2(x,y+1)*cell
                outlines.append(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]))
                left = 0

func _footing(p: Vector3) -> bool:
    # Recheck on both sides of the stem. A ray grazing a flake's very
    # edge can land on rock beneath it, leaving the crown under the lip.
    var u := Vector3.RIGHT*(0.29*cell*K)
    var v := Vector3.BACK*(0.29*cell*K)
    var up := Vector3.UP*4.0*K
    var center := bed.skin.intersect_segment(p*K+up,p*K-up)
    if center.is_empty() or p.distance_squared_to(center.position/K)>1e-8: return false
    for offset_v: Vector3 in [u,-u,v,-v]:
        var q := p*K+offset_v
        var top := bed.skin.intersect_segment(q+up,q-up)
        if top.is_empty() or absf(p.y-top.position.y/K)>cell*1.03: return false
    return true

func _sites(bounds: AABB) -> Array:
    cell = maxf(bounds.size.x,bounds.size.z)/(GRID-5)
    var middle := bounds.get_center()
    offset = Vector2(middle.x,middle.z)-Vector2.ONE*(cell*GRID*0.5)
    mask.resize(GRID*GRID)
    space.resize(GRID*GRID)
    _reserve(bed.blue.positions)
    for i in range(1,rest.size()): _reserve(rest[i])
    if Survey.crowns: _columns()
    # A root may sit over a buried fold, but never over a ledge or a void.
    # Measure changes in height only on the upper envelope of this rock.
    var choices := []
    var up := Vector3.UP*4.0*K
    var heights := PackedFloat32Array()
    heights.resize(GRID*GRID)
    for y in range(1,GRID-1):
        for x in range(1,GRID-1):
            var i := y*GRID+x
            mask[i] += mask[i-1]+mask[i-GRID]-mask[i-GRID-1]
            if mask[i]>0: continue
            var xy := offset+Vector2(x+0.5,y+0.5)*cell
            var ray := Vector3(xy.x,0,xy.y)*K
            var hit := bed.skin.intersect_segment(ray+up,ray-up)
            if hit.is_empty(): continue
            var p: Vector3 = hit.position/K
            var n: Vector3 = hit.normal
            heights[i] = p.y
            if n.y<0.24: continue
            if space[i-1]>0 and absf(heights[i-1]-p.y)>cell*2.7: continue
            if space[i-GRID]>0 and absf(heights[i-GRID]-p.y)>cell*2.7: continue
            if not _footing(p): continue
            space[i] = 1+mini(mini(space[i-1],space[i-GRID]),mini(space[i-GRID-1],space[i-GRID+1]))
            if blocked(p,n): continue
            var open := not blocked(p,VIEW)
            choices.append([p,n,i,open])
    for y in range(GRID-2,0,-1):
        for x in range(GRID-2,0,-1):
            var i := y*GRID+x
            if space[i]==0: continue
            var gap := mini(mini(space[i+1],space[i+GRID]),mini(space[i+GRID+1],space[i+GRID-1]))
            space[i] = mini(space[i],gap+1)
    return choices

func publish(root: Node3D, bounds: AABB) -> void:
    Survey.publish(root,bed.blue.positions,rest)
    if Survey.ground: root.set_meta("life_top",[bed.skin,K])
    var options := _sites(bounds)
    var slot := {}
    var best := -INF
    var center := Vector2.ZERO
    var occupied := 0.0
    var order: Array[Vector2] = []
    for i in options.size():
        var row: Array = options[i]
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var r := cell*(space[row[2]]-0.53)
        var reach := 1.0+2.1*Vector2(n.x,n.z).length()
        var fit := minf(0.181,r/reach)
        var view := 1.0 if row[3] else 0.0
        var value := fit*(0.63+0.38*view+0.14*p.z+0.31*n.y)
        if value>best:
            best = value
            slot = {pos=p,normal=n,size=fit}
            center = Vector2(p.x,p.z)
            occupied = fit*reach
        row[2] = r
        var weight := 2.61*r+0.22*n.y+0.27*view+0.086*p.z+0.29*rng.randf()
        order.append(Vector2(-weight,i))
    if not slot.is_empty(): root.set_meta("companion_slot",slot)
    if Survey.crowns:
        if occupied>0.0:
            var disk := PackedVector2Array()
            for i in 32: disk.append(center+Vector2.from_angle(i*TAU/32.0)*occupied*1.006)
            outlines.append(disk)
        root.set_meta("life_field",{outlines=outlines})
    order.sort()
    var dense := []
    var sparse := []
    for pair in order:
        var entry: Array = options[int(pair.y)]
        var p: Vector3 = entry[0]
        var radius := minf(entry[2],Vector2(p.x,p.z).distance_to(center)-occupied)
        if radius<0.005: continue
        var site := [p,entry[1],radius]
        if dense.size()<520 or rng.randf()<0.18: dense.append(site)
        if sparse.size()>=44: continue
        var free := true
        for other: Array in sparse:
            if p.distance_squared_to(other[0])<0.011:
                free = false
                break
        if free: sparse.append(site)
    root.set_meta("life_spots",sparse)
    root.set_meta("life_area",dense)
