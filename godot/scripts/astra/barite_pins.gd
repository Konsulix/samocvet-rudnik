## Project each intended landmark onto the visible side of the growth.
## The adapter can use these anchors even before the studio is created.
extends RefCounted

const Coats := preload("res://scripts/astra/barite_coats.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Guest := preload("res://scripts/astra/barite_guest.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Plan := preload("res://scripts/astra/barite_plan.gd")
const SCALE := Bed.RAY_SCALE
const EYE := Vector3(-0.1563,0.0454,0.9867)
const FRONT := Vector3(0,0.19988322,0.97981973)
const OFFSETS := [Vector2.ZERO, Vector2(0,0.06),Vector2(-0.06,0),Vector2(0.06,0),Vector2(0,-0.06),
    Vector2(0.09,0.09),Vector2(-0.09,0.09),Vector2(0.09,-0.09),Vector2(-0.09,-0.09),
    Vector2(0,0.18),Vector2(-0.18,0),Vector2(0.18,0),Vector2(0,-0.18),
    Vector2(0.17,0.17),Vector2(-0.17,0.17),Vector2(0.17,-0.17),Vector2(-0.17,-0.17)]


static func _clear(p: Vector3,n: Vector3,dir: Vector3,objects: Array[TriangleMesh]) -> bool:
    if n.dot(dir)<=0.001: return false
    var a := (p+dir*0.0016)*SCALE
    var b := (p+dir*5.0)*SCALE
    for other in objects:
        if not other.intersect_segment(a,b).is_empty(): return false
    return true


static func _merit(p: Vector3,n: Vector3,prior: PackedVector3Array,objects: Array[TriangleMesh]) -> float:
    if not _clear(p,n,EYE,objects): return -INF
    var score := 0.41*n.dot(EYE)+0.13*p.z
    if not _clear(p,n,FRONT,objects): score -= 3.0
    for q in prior:
        score -= maxf(0.0,0.37-(q-p).cross(EYE).length())*4.0
    return score


static func _locate(mesh: TriangleMesh, point: Vector3, prior: PackedVector3Array,
        objects: Array[TriangleMesh]) -> Array:
    var best := -INF
    var marker := []
    for uv: Vector2 in OFFSETS:
        var anchor := point+Vector3(uv.x,uv.y,0)
        var eye := (anchor+EYE*5.0)*SCALE
        var contact := mesh.intersect_segment(eye,(anchor-EYE*5.0)*SCALE)
        if contact.is_empty(): continue
        var p: Vector3 = contact.position/SCALE
        var n: Vector3 = contact.normal
        var score := _merit(p,n,prior,objects)-2.15*uv.length()-0.48*p.distance_to(point)
        if score>best:
            best = score
            marker = [p,n]
    return marker


# Test exposed portions of the actual growth band. Estimate parallax at
# mid-thickness from the tangential component of the ray inside barite.
static func _zone(group: Habit, prior: PackedVector3Array, objects: Array[TriangleMesh],
        in_band: bool) -> Array:
    var best := -INF
    var marker := []
    var band := group.plan.band
    for table in group.plates:
        var h := table.half
        if table.role!=0.0 or h.y<0.165: continue
        var local := table.axes.transposed()*EYE
        if absf(local.z)<0.19: continue
        var width := (band.y+table.phase*band.z)*lerpf(0.64,1.0,smoothstep(0.16,0.70,h.z/h.x))
        var first := band.x+(table.phase-0.50)*0.084
        var age := first+width*0.49
        if not in_band:
            age = first*0.54 if first>0.42 else first+width+0.29
        var shift := local*h.z*0.57
        var slope := table.slope
        for across: float in [0.0,0.31,-0.31,0.60,-0.60,0.79,-0.79]:
            var x := h.x*across
            var cap := minf(table.cuts.x-x*slope.x,table.cuts.y+x*slope.x)/slope.y
            var y := minf(h.y,cap)-age*h.y
            var a := Vector3(x+shift.x,y+shift.y,0)
            if absf(a.x)>=h.x or absf(a.y)>=h.y: continue
            var side := Vector3.BACK*signf(local.z)
            var hit := table.outline.surface(a,side)
            if hit[0].dot(side)<h.z*0.85: continue
            var p: Vector3 = table.center+table.axes*hit[0]
            var n: Vector3 = table.axes*hit[1]
            var score := _merit(p,n,prior,objects)+0.66*h.y+0.12*p.y-0.23*absf(across)
            if score>best:
                best = score
                marker = [p,n]
    return marker


static func fit(group: Habit, spar: PackedVector3Array, bed: Bed, guest: Guest,
        coat: Coats = null) -> void:
    var grains: TriangleMesh = coat.survey if coat else null
    var crystal: TriangleMesh
    var objects: Array[TriangleMesh] = []
    if bed:
        crystal = bed.cast
        objects.append(bed.survey)
    else:
        crystal = TriangleMesh.new()
        crystal.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*spar)
    objects.append(crystal)
    var prior := PackedVector3Array()
    if guest: objects.append(guest.survey)
    if grains: objects.append(grains)
    var plan := group.plan
    var grown := group.grown
    var order := [Plan.GUESTS[plan.guest],"druzy","zoned","phantom","iris_veil","irid",
        Plan.HABITS[plan.form],Plan.COLORS[plan.color]]
    for key in order:
        if not grown.has(key): continue
        var pin := []
        if key=="zoned":
            pin = _zone(group,prior,objects,true)
        elif plan.zone!=Plan.Zone.NONE and key==Plan.COLORS[plan.color]:
            pin = _zone(group,prior,objects,false)
        if pin.is_empty():
            var mesh := guest.survey if guest and key==guest.key else crystal
            if key=="druzy": mesh = grains
            pin = _locate(mesh,grown[key][0][0],prior,objects)
        if key=="druzy" and (pin.is_empty() or not _clear(pin[0],pin[1],FRONT,objects)):
            # After a corner is lost, the surviving grains can form a
            # narrow chain between the sparse projection probes.
            var batch := coat.grains
            for i in range(0,batch.positions.size(),3):
                if batch.coords[i].y<0.99: continue
                var normal := batch.normals[i]
                if normal.dot(EYE)<0.26: continue
                var point := (batch.positions[i]+batch.positions[i+1]+batch.positions[i+2])/3.0
                if _clear(point,normal,EYE,objects) and _clear(point,normal,FRONT,objects):
                    pin = [point,normal]
                    break
        if not pin.is_empty():
            grown[key] = [pin]
            prior.append(pin[0])


# The living druse withdraws. The thread should end on an exposed
# edge of its socket even before the first bud has appeared.
static func socket(root: Node3D, group: Habit, rock: Bed) -> void:
    if not group.grown.has("sprout"): return
    var objects: Array[TriangleMesh] = [rock.survey,rock.cast]
    var center: Vector3 = group.grown["sprout"][0][0]
    var sockets := PackedVector3Array([center])
    for part in root.get_children():
        if not part.has_meta("sprout"): continue
        var mat: ShaderMaterial = part.material_override
        var size: Vector2 = mat.get_shader_parameter("bud_extent")
        sockets.append(part.position+part.basis.y*size.x*0.77)
    var best := -INF
    var mark := []
    for p in sockets:
        var anchor := _locate(rock.survey,p,PackedVector3Array(),objects)
        if anchor.is_empty(): continue
        var q: Vector3 = anchor[0]
        var score := _merit(q,anchor[1],PackedVector3Array(),objects)
        score -= 2.6*q.distance_to(p)+0.49*p.distance_to(center)
        if score>best:
            mark = anchor
            best = score
    if not mark.is_empty(): group.grown["sprout"] = [mark]
