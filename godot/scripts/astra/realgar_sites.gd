## Project each label through the finished cluster, from the direction
## of the front inspection view. Search the preferred crystal first.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const Molt := preload("res://scripts/astra/realgar_molt.gd")
const LOOK := Vector3(0.0,0.18,1.0)
const FORM := 0
const COLOR := 1
const ACCENT := 2
const VISITOR := 3

var eye := LOOK.normalized()
var bodies: Array[Habit] = []
var screens := PackedVector4Array()
var used := PackedVector3Array()
var plan: Group
var realgar := 0
var rind: Molt

func locate(group: Group, guest: Guest, peel: Molt = null) -> void:
    plan = group
    rind = peel
    bodies.assign(plan.bodies)
    realgar = bodies.size()
    if guest:
        bodies.append_array(guest.bodies)
    for gem in bodies:
        var c := gem.spot(Vector3.UP*gem.high*0.5)
        var span := gem.radius*(gem.high*0.5+1.86)
        screens.append(Vector4(c.x,c.y,c.z,span*span))
    var shape := plan.shape
    var best := plan.hero
    var form_point: Array
    if rind:
        form_point = _on_molt()
    else:
        form_point = _choose(1,FORM,0.5) if shape==Group.Form.TIME else _choose(best,FORM,plan.focus)
    plan.badge(Group.FORM[shape],Group.FORM_NAME[shape],form_point)
    var special := []
    if plan.mark:
        if plan.mark==2 and plan.sections:
            var part := bodies[plan.phantom_section]
            var level := (0.682*part.intact.y-part.intact.x)/part.high
            special = _choose(plan.phantom_section,ACCENT,clampf(level,0.23,0.84))
        else:
            special = _choose(best,ACCENT,0.93 if plan.mark==1 else 0.58)
    plan.badge(Group.TONE[plan.palette],Group.TONE_NAME[plan.palette],_choose(best,COLOR,0.42))
    if guest:
        plan.badge(Group.GUEST[plan.guest],Group.GUEST_NAME[plan.guest],_choose(realgar,VISITOR,0.76))
    if plan.mark:
        plan.badge(Group.MARK[plan.mark],Group.MARK_NAME[plan.mark],special)

func _on_molt() -> Array:
    var best := -INF
    var result := []
    for candidate in rind.pins:
        var p: Vector3 = candidate[0]
        var n: Vector3 = candidate[1]
        var score := n.dot(eye)+p.x*plan.hand*0.52+p.y*0.29
        if score<=best:
            continue
        var hit := _front(p)
        if hit.is_empty() or (p-hit[1]).dot(eye)>0.0:
            result = candidate
            best = score
    if result.is_empty():
        return _choose(plan.hero,FORM,plan.focus)
    used.append(result[0])
    return result

func _choose(preferred: int, role: int, level: float) -> Array:
    var owner := bodies[preferred]
    var best := -INF
    var result := owner.pin(level)
    var first := realgar if role == VISITOR else 0
    var last := bodies.size() if role == VISITOR else plan.major
    var shifts := [0.0,0.11,-0.13] if role != ACCENT else [0.0,-0.048,0.039]
    for j in range(first-1,last):
        if j == preferred:
            continue
        if j >= first and best > 1.44 and role != COLOR:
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
                if (role == VISITOR) != (id>=realgar):
                    continue
                if role != COLOR and id != i:
                    continue
                var pos: Vector3 = hit[1]
                if rind and rind.occludes(pos):
                    continue
                var n: Vector3 = hit[2]
                var spacing := 1.0
                for other in used:
                    var gap := (pos-other).cross(eye).length()
                    spacing = minf(spacing,gap/0.32)
                var normal := n.dot(eye)
                var score := 0.35*normal+0.83*spacing+minf(1.0,gem.radius/owner.radius)*0.43
                score -= absf(shift)*1.5+absf(x)*0.21
                if i==preferred:
                    score += 0.21 if role==COLOR else 0.38
                if role == COLOR and id >= plan.major:
                    score -= 0.33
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
