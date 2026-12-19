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
var wall_triangle := -1

func _init(spar: Batch, nursery: Growth, ore: Companion) -> void:
    glass = spar
    growth = nursery
    guest = ore
    seam = nursery.seam
    if seam.group==Seam.Group.VUG:
        _wall()
    if seam.group!=Seam.Group.CREST and wall_triangle<0:
        var key: String = ["","double_point","swallowtail","nailheads","iceland_spar","vug"][seam.group]
        var fraction: float = [0.0,0.68,0.39,0.91,0.51,0.34][seam.group]
        var index := 1 if seam.group in [Seam.Group.TWIN,Seam.Group.VUG] else 0
        var gem := seam.gems[index]
        var point := gem.to_root(Vector3.UP*gem.length_y*fraction)
        if seam.group==Seam.Group.SPAR:
            point = gem.center+Vector3(-0.96,0.31,0.27)*gem.radius
        elif seam.group==Seam.Group.TWIN:
            var other := seam.gems[0]
            var axis := (other.center-gem.center).normalized()
            var root := (other.center+gem.center)*0.5
            var up := Vector3.UP.slide(axis).normalized()
            var tip := 0.0
            for poly in gem.faces:
                for v in poly:
                    var q := gem.to_root(v)-root
                    if absf(q.dot(axis))<gem.radius*0.03:
                        tip = maxf(tip,q.dot(up))
            point = root+up*tip*0.83
        _pin(key,Seam.GROUP_NAMES[seam.group],glass,index,point,gem.radius)
    if seam.deposit!=Seam.Deposit.NONE:
        var key: String = ["","iron_ghost","ink_fern","snow_bands"][seam.deposit]
        var gem := seam.gems[0]
        var point := gem.center+Vector3.UP*gem.radius*0.28
        if seam.deposit==Seam.Deposit.OXIDE:
            point = _inside(gem)-Vector3.UP*gem.radius*0.18
        elif seam.deposit==Seam.Deposit.HEMATITE:
            var altitude := -0.31 if seam.group==Seam.Group.LANCE else 0.36
            point = gem.to_root(Vector3.UP*gem.length_y*altitude)
        _pin(key,Seam.DEPOSIT_NAMES[seam.deposit],glass,0,point,gem.radius)
    elif seam.group==Seam.Group.SPAR:
        _inside(seam.gems[0])
    if guest:
        var key := "azurite" if seam.companion==Seam.Companion.AZURITE else "copper_lace"
        _pin(key,Seam.COMPANION_NAMES[seam.companion],guest.ore,-1,guest.tip,guest.extent)

# Show the concave wall between the opposed teeth. Try one face per
# patch to avoid testing a whole run of neighbours hidden by one tooth.
# If every opening is covered, use the tooth growing into the cavity.
func _wall() -> void:
    var bed := seam.bed
    var points := bed.points
    var order := bed.indices
    var eye := EYE.normalized()
    var best := {}
    for k in range(0,order.size(),3):
        var a := points[order[k]]
        if a.z>0.065 or absf(a.x)>0.58*bed.width:
            continue
        var b := points[order[k+1]]
        var c := points[order[k+2]]
        var p := (a+b+c)/3.0
        var height := (p.y-bed.slope*p.x+bed.pitch*p.z)/bed.hollow
        if height<0.064 or height>0.88:
            continue
        var n := (c-a).cross(b-a).normalized()
        var facing := eye.dot(n)
        if facing<0.32:
            continue
        var x := p.x/bed.width
        var z := p.z/bed.depth
        var cost := Vector3(x,height-0.37,0.54*(z+0.59)).length_squared()+0.098*(1.0-facing)
        var patch := Vector2i(roundi(x*10.0),roundi((p.y-p.z*0.205)*10.0))
        if not best.has(patch) or cost<best[patch].x:
            best[patch] = Vector2(cost,k)
    var sites := best.values()
    sites.sort()
    var attempts := 0
    for item: Vector2 in sites:
        var k := int(item.y)
        var a := points[order[k]]
        var b := points[order[k+1]]
        var c := points[order[k+2]]
        var p := (a+b+c)/3.0
        if guest and p.distance_squared_to(guest.origin)<0.05:
            continue
        var blocked := false
        for g in seam.gems:
            if g.blocks(p,eye,0.035):
                blocked = true
                break
        if blocked:
            continue
        if _visible(p,-1):
            var n := (c-a).cross(b-a).normalized()
            wall_triangle = k
            genes["vug"] = Seam.GROUP_NAMES[Seam.Group.VUG]
            grown["vug"] = [[p,n]]
            return
        attempts += 1
        if attempts>=10:
            break

func _exit(gem: Habit, p: Vector3,d: Vector3) -> Plane:
    var hit := Plane(d,INF)
    for plane in gem.planes:
        var rate := plane.normal.dot(d)
        if rate>0.00001:
            var t := -plane.distance_to(p)/rate
            if t<hit.d:
                hit = Plane(plane.normal,t)
    return hit

func _ordinary(view: Vector3,n: Vector3) -> Vector3:
    var k := view.dot(n)
    var eta := 1.0/1.658
    return -eta*view+n*(eta*k-sqrt(1.0-eta*eta*(1.0-k*k)))

# Score the actual ordinary chord at a possible pin. For the iron shell
# use the mean growth radii, since the etched texture lives on the GPU.
func _deposit_cost(gem: Habit,point: Vector3,face: Vector3) -> float:
    var inv := gem.frame.transposed()
    var p := inv*(point-gem.center)/gem.radius
    var ray := _ordinary(inv*EYE.normalized(),inv*face)
    var end := _exit(gem,p,ray).d
    if seam.deposit==Seam.Deposit.OXIDE:
        var denominator := ray.dot(plume.z)
        if absf(denominator)<0.0001:
            return 4.0
        var distance := (focus-p).dot(plume.z)/denominator
        if distance<0.0 or distance>end:
            return 4.0
        var here := plume.transposed()*(p+ray*distance-focus)
        var lean: float = [-0.07,0.19,-0.26][int(seam.ink.z)]
        return 6.7*Vector2(here.x+lean*0.23,here.y-0.125).length_squared()
    if seam.deposit==Seam.Deposit.MILK:
        var n := Vector3(seam.ink.x*1.4,1.0,seam.ink.w).normalized()
        var a := n.dot(gem.frame*p)
        var b := n.dot(gem.frame*(p+ray*end))
        var miss := maxf(minf(a,b)-0.32,0.32-maxf(a,b))
        return 1.9*smoothstep(-0.02,0.21,miss)
    var inner := 0.53+0.19*gem.tone
    var outer := inner+0.056
    var lo := Vector2.ZERO
    var hi := Vector2.ONE*end
    p -= Vector3(gem.tone-0.5,0.9*seam.ink.x,0.6*seam.ink.w)*0.25
    # Only the original habit grew the ghost. Later cuts expose it.
    var sides := 14 if gem.kind==Habit.Form.RHOMB else 18
    for j in sides:
        var plane := gem.planes[j]
        var rate := ray.dot(plane.normal)
        var span := Vector2(inner,outer)*plane.d-Vector2.ONE*p.dot(plane.normal)
        if rate>0.00001:
            hi = hi.min(span/rate)
        elif rate< -0.00001:
            lo = lo.max(span/rate)
        elif span.y<0.0:
            return 3.0
    var core := maxf(0.0,hi.x-lo.x)
    var shell := maxf(0.0,hi.y-lo.y)
    return 2.4*(1.0-smoothstep(0.015,0.24,shell-core))+0.53*smoothstep(0.031,0.43,core)

# Intersect the ordinary ray with a finite growth or cleavage sheet. Place
# it well behind the entrance facet so that the offset image of
# the extraordinary mode crosses the same sheet at a different point.
func _inside(gem: Habit) -> Vector3:
    var inv := gem.frame.transposed()
    var to_eye := inv*EYE.normalized()
    var q := Vector3.UP*gem.length_y*0.13
    var face := _exit(gem,q,to_eye)
    var entry := q+to_eye*face.d
    var d := _ordinary(to_eye,face.normal)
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
    var choices: Array[Vector3] = []
    var inside := key in ["iron_ghost","ink_fern","snow_bands"]
    var samples := PackedFloat32Array([0.24,0.52,0.81]) if inside else PackedFloat32Array([2.0/3.0])
    var eye := EYE.normalized()
    var positions := source.positions
    for i in range(0,positions.size(),3):
        if id>=0:
            var owner := roundi(source.coords[i].x)
            if owner!=id and not (key=="swallowtail" and owner==0):
                continue
            if source.tints[i].b>0.9:
                continue
        var n := source.normals[i]
        var facing := n.dot(eye)
        if facing<0.084:
            continue
        var edge := (positions[i+1]+positions[i+2])*0.5
        for weight in samples:
            var p := positions[i].lerp(edge,weight)
            var offset := (p-target)/size_v
            var cost := offset.cross(eye).length_squared()+0.014*offset.length_squared()+0.069*(1.0-facing)
            if id<0:
                cost -= 0.27*offset.dot(eye)
            elif inside:
                cost += _deposit_cost(seam.gems[id],p,n)
            elif key=="nailheads":
                cost += 0.54*(1.0-n.dot(seam.gems[id].frame.y))
            for other in grown:
                var previous: Vector3 = grown[other][0][0]
                var gap := (p-previous).cross(eye).length()
                cost += 1.26*(1.0-smoothstep(0.055,0.4,gap))
            choices.append(Vector3(cost,i,weight))
    choices.sort()
    var fallback := []
    for option in choices:
        var i := int(option.y)
        var p := positions[i].lerp((positions[i+1]+positions[i+2])*0.5,option.z)
        if fallback.is_empty():
            fallback = [p,source.normals[i]]
        var owner := roundi(source.coords[i].x) if id>=0 else -1
        if _visible(p,owner):
            genes[key] = title
            grown[key] = [[p,source.normals[i]]]
            return
    missed += 1
    if not fallback.is_empty():
        genes[key] = title
        grown[key] = [fallback]
