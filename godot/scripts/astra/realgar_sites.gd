## Project each label through the finished cluster, from the direction
## of the front inspection view. Search the preferred crystal first.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const LOOK := Vector3(0.0,0.18,1.0)
var eye := LOOK.normalized()
var bodies: Array[Habit] = []
var screens := PackedVector4Array()
var used := PackedVector3Array()
var plan: Group

func locate(group: Group, guest: Guest, fans: RefCounted = null) -> void:
    plan = group
    if plan.badges.is_empty():
        return
    bodies.assign(plan.bodies)
    for gem in bodies:
        var c := gem.spot(Vector3.UP*gem.high*0.5)
        var span := gem.radius*(gem.high*0.5+1.86)
        screens.append(Vector4(c.x,c.y,c.z,span*span))
    if plan.pins.has("irid") and fans:
        var film := _film_pin(fans,plan.pins.irid[0])
        plan.pins["irid"] = [film]
        used.append(film[0])
    var best := plan.hero
    var shape := plan.shape
    if shape >= Group.Form.WREATH:
        var anchor := _choose(1,0.5) if plan.sections else _choose(best,plan.focus)
        plan.pins[Group.FORM[shape]] = [anchor]
    if guest:
        var point := _guest_pin(guest)
        plan.pins[Group.GUEST[plan.guest]] = [point]
        used.append(point[0])
    if plan.mark:
        var special: Array
        if plan.mark==2 and plan.sections:
            var part := bodies[plan.phantom_section]
            var level := (0.682*part.intact.y-part.intact.x)/part.high
            special = _choose(plan.phantom_section,clampf(level,0.23,0.84),true)
        else:
            special = _choose(best,[0.0,0.84,0.62,0.51][plan.mark],true)
        plan.pins[Group.MARK[plan.mark]] = [special]

# The largest coated face can lie behind a younger prism. Check
# alternate fan centres, then a point half way to the coated margin.
func _film_pin(fans: RefCounted, anchor: Array) -> Array:
    var hit := _front(anchor[0])
    if not hit.is_empty() and hit[1].distance_to(anchor[0])<0.003: return anchor
    var best := -INF
    var result := anchor
    var vertices: PackedVector3Array = fans.positions
    var normals: PackedVector3Array = fans.normals
    var film: PackedVector2Array = fans.film
    for i in range(0,vertices.size(),3):
        if not film.is_empty() and film[i].y<=0.0: continue
        var n := normals[i]
        if n.dot(eye)<0.14: continue
        var center := vertices[i]
        var area := (vertices[i+1]-center).cross(vertices[i+2]-center).length()
        var score := area*n.dot(eye)*(0.97+0.41*center.z)
        if score<=best: continue
        var p := center.lerp(vertices[i+1].lerp(vertices[i+2],0.5),0.38)
        hit = _front(p)
        if not hit.is_empty() and hit[1].distance_to(p)<0.003:
            best = score
            result = [p,n]
    return result

# Use a front-facing triangle of the actual companion. A point on the
# axis of an imitated prism would miss the game's unequal calcite teeth.
func _guest_pin(guest: Guest) -> Array:
    var batch := guest.spar.facets() if guest.spar else guest.batch
    var points := batch.positions
    var best := -INF
    var result := []
    for i in range(0,points.size(),3 if guest.spar else 1):
        var n := batch.normals[i]
        if n.dot(eye)<0.12: continue
        var p := (points[i]+points[i+1]+points[i+2])/3.0 if guest.spar else points[i]
        var score := p.y*0.72+0.52*p.z+0.046*n.dot(eye)
        if score<=best: continue
        var hit := _front(p)
        if not hit.is_empty() and (hit[1]-p).dot(eye)>0.002: continue
        best = score
        result = [p,n]
    if result.is_empty(): return [points[0],batch.normals[0]]
    return result

func _choose(preferred: int, level: float, accent := false) -> Array:
    var owner := bodies[preferred]
    var best := -INF
    var result := owner.pin(level)
    var shifts := [0.0,-0.048,0.039] if accent else [0.0,0.11,-0.13]
    var first := 0
    var last := plan.major
    for j in range(first-1,last):
        if j == preferred:
            continue
        if j >= first and best > 1.44:
            break
        var i := preferred if j < first else j
        var gem := bodies[i]
        for shift: float in shifts:
            var h := clampf(level+shift,0.24,0.96)
            for x: float in [0.0,-0.38,0.38]:
                var p := gem.spot(Vector3(x,gem.high*h-gem.lines.x*x,0))
                var hit := _front(p)
                if hit.is_empty():
                    continue
                var id: int = hit[0]
                if id != i:
                    continue
                var pos: Vector3 = hit[1]
                var n: Vector3 = hit[2]
                var spacing := 1.0
                for other in used:
                    var gap := (pos-other).cross(eye).length()
                    spacing = minf(spacing,gap/0.32)
                var normal := n.dot(eye)
                var score := 0.35*normal+0.83*spacing+minf(1.0,gem.radius/owner.radius)*0.43
                score -= absf(shift)*1.5+absf(x)*0.21
                if i==preferred:
                    score += 0.38
                if score > best:
                    best = score
                    result = [pos,n]
    used.append(result[0])
    return result

func _front(p: Vector3) -> Array:
    var best := -INF
    var id := -1
    var face := Vector3.ZERO
    for i in bodies.size():
        var c := screens[i]
        var offset := Vector3(c.x,c.y,c.z)-p
        if offset.cross(eye).length_squared()>c.w:
            continue
        var gem := bodies[i]
        var local := gem.axes.transposed()*(p-gem.origin)/gem.radius
        var ray := gem.axes.transposed()*eye
        var a := -INF
        var b := INF
        var normal := Vector3.ZERO
        for plane in gem.planes:
            var v := plane.normal.dot(ray)
            var room := -plane.distance_to(local)
            if v > 0.000001:
                if room < v*b:
                    b = room/v
                    normal = plane.normal
            elif v < -0.000001:
                a = maxf(a,room/v)
            elif room<0.0:
                a = INF
            if a>=b:
                break
        if b>a and b*gem.radius > best:
            best = b*gem.radius
            id = i
            face = gem.axes*normal
    if id == -1:
        return []
    return [id,p+eye*best,face]
