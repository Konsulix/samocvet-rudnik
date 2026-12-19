## Project the deposit into the dominant crystal and assign card pins
## to visible triangles in the completed specimen.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Growth := preload("res://scripts/astra/calcite_growth.gd")
const Companion := preload("res://scripts/astra/calcite_companion.gd")
const EYE := Vector3(0,0.205,1)

var seam: Seam
var growth: Growth
var glass: Batch
var guest: Companion
var genes := {}
var grown := {}
var plume := Basis.IDENTITY
var focus := Vector3.ZERO
var missed := 0

func _init(spar: Batch, nursery: Growth, ore: Companion) -> void:
    glass = spar
    growth = nursery
    guest = ore
    seam = nursery.seam
    if seam.group!=Seam.Group.CREST:
        var key: String = ["","double_point","swallowtail","nailheads","iceland_spar","vug"][seam.group]
        var fraction: float = [0.0,0.68,0.39,0.91,0.51,0.34][seam.group]
        var index := 1 if seam.group in [Seam.Group.TWIN,Seam.Group.VUG] else 0
        var gem := seam.gems[index]
        var point := gem.to_root(Vector3.UP*gem.length_y*fraction)
        _pin(key,Seam.GROUP_NAMES[seam.group],glass,index,point,gem.radius)
    if seam.deposit!=Seam.Deposit.NONE:
        var key: String = ["","iron_ghost","ink_fern","snow_bands"][seam.deposit]
        var gem := seam.gems[0]
        var point := gem.center+Vector3.UP*gem.radius*0.28
        if seam.deposit==Seam.Deposit.OXIDE:
            point = _inside(gem)
        elif seam.deposit==Seam.Deposit.HEMATITE:
            point = gem.to_root(Vector3.UP*gem.length_y*0.36)
        _pin(key,Seam.DEPOSIT_NAMES[seam.deposit],glass,0,point,gem.radius)
    elif seam.group==Seam.Group.SPAR:
        _inside(seam.gems[0])
    if guest:
        var key := "azurite" if seam.companion==Seam.Companion.AZURITE else "copper_lace"
        _pin(key,Seam.COMPANION_NAMES[seam.companion],guest.ore,-1,guest.tip,guest.extent)

func _exit(gem: Habit, p: Vector3,d: Vector3) -> Plane:
    var hit := Plane(d,INF)
    for plane in gem.planes:
        var rate := plane.normal.dot(d)
        if rate>0.00001:
            var t := -plane.distance_to(p)/rate
            if t<hit.d:
                hit = Plane(plane.normal,t)
    return hit

# Intersect the ordinary ray with a finite growth or cleavage sheet. Place
# it well behind the entrance facet so that the offset image of
# the extraordinary mode crosses the same sheet at a different point.
func _inside(gem: Habit) -> Vector3:
    var inv := gem.frame.transposed()
    var to_eye := inv*EYE.normalized()
    var q := Vector3.UP*gem.length_y*0.13
    var face := _exit(gem,q,to_eye)
    var entry := q+to_eye*face.d
    var n := face.normal
    var cos_v := to_eye.dot(n)
    var eta := 1.0/1.658
    var d := -eta*to_eye+n*(eta*cos_v-sqrt(1.0-eta*eta*(1.0-cos_v*cos_v)))
    var back := _exit(gem,entry,d)
    var spar := seam.group==Seam.Group.SPAR
    var depth := 0.86 if spar else 0.56+0.22*seam.ink.y
    focus = entry+d*back.d*depth
    if seam.deposit==Seam.Deposit.NONE:
        return gem.to_root(entry)
    var normal := inv*Vector3(seam.ink.x,seam.ink.w,1).normalized()
    if spar:
        normal = normal.lerp(gem.axes[0].normalized(),0.93).normalized()
    var up := inv*Vector3.UP
    if seam.group==Seam.Group.LANCE:
        up = up.lerp(Vector3.UP,0.42)
    var horizontal := up.cross(normal).normalized()
    var vertical := normal.cross(horizontal)
    var scale_v := Vector2(0.546,0.39)
    if spar:
        # A small tilt exposes the separation on the long stems too.
        horizontal = horizontal.rotated(normal,seam.ink.w*0.91)
        vertical = normal.cross(horizontal)
        scale_v = Vector2(0.52,0.53)
    if seam.group==Seam.Group.LANCE: scale_v = Vector2(0.36,0.49)
    plume = Basis(horizontal*scale_v.x,-vertical*scale_v.y,normal)
    return gem.to_root(entry)

func _obstructed(points: PackedVector3Array, p: Vector3) -> bool:
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        if minf(a.x,minf(b.x,c.x))>p.x or maxf(a.x,maxf(b.x,c.x))<p.x:
            continue
        if Geometry3D.ray_intersects_triangle(p,EYE,a,b,c)!=null:
            return true
    return false

func _visible(p: Vector3,owner: int) -> bool:
    var start := p+EYE*0.00051
    for j in seam.gems.size():
        if j!=owner and seam.gems[j].blocks(start,EYE.normalized()):
            return false
    if guest and _obstructed(guest.ore.positions,start):
        return false
    if _obstructed(growth.young.positions,start):
        return false
    var indices := seam.bed.indices
    var points := seam.bed.points
    for k in range(0,indices.size(),3):
        var a := points[indices[k]]
        var b := points[indices[k+1]]
        var c := points[indices[k+2]]
        if maxf(a.y,maxf(b.y,c.y))<p.y:
            continue
        if minf(a.x,minf(b.x,c.x))>p.x or maxf(a.x,maxf(b.x,c.x))<p.x:
            continue
        if Geometry3D.ray_intersects_triangle(start,EYE,a,b,c)!=null:
            return false
    return true

func _pin(key: String,title: String,source: Batch,id: int,target: Vector3,size_v: float) -> void:
    var choices: Array[Vector2] = []
    var eye := EYE.normalized()
    var positions := source.positions
    for i in range(0,positions.size(),3):
        if id>=0 and (roundi(source.coords[i].x)!=id or source.tints[i].b>0.9):
            continue
        var n := source.normals[i]
        var facing := n.dot(eye)
        if facing<0.084:
            continue
        var p := (positions[i]+positions[i+1]+positions[i+2])/3.0
        var offset := (p-target)/size_v
        var cost := offset.cross(eye).length_squared()+0.014*offset.length_squared()+0.069*(1.0-facing)
        if id<0:
            cost -= 0.27*offset.dot(eye)
        if key=="nailheads":
            cost += 0.54*(1.0-n.dot(seam.gems[id].frame.y))
        for other in grown:
            var previous: Vector3 = grown[other][0][0]
            var gap := (p-previous).cross(eye).length()
            cost += 1.26*(1.0-smoothstep(0.055,0.34,gap))
        choices.append(Vector2(cost,i))
    choices.sort()
    var fallback := []
    for option in choices:
        var i := int(option.y)
        var p := (positions[i]+positions[i+1]+positions[i+2])/3.0
        if fallback.is_empty():
            fallback = [p,source.normals[i]]
        if _visible(p,id):
            genes[key] = title
            grown[key] = [[p,source.normals[i]]]
            return
    missed += 1
    if not fallback.is_empty():
        genes[key] = title
        grown[key] = [fallback]
