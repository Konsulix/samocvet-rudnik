## Attach a callout to the centroid and outward normal of a triangle
## with the right coating. Prefer a broad front-facing, unobscured facet.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Shadow := preload("res://scripts/astra/hematite_shadow.gd")
const EYE := Vector3(0,0.26,0.966)

static func locate(cut: Cut, field: Shadow, end: int, focus: Vector3,
        spare: Vector3) -> Dictionary:
    var points := {}
    var taken := PackedVector2Array()
    var batch := cut.body
    var names := cut.roll.badges.keys()
    var main: String = Roll.KEYS[cut.roll.form]
    for name: String in names:
        var best := -INF
        var position := Vector3.ZERO
        var normal := Vector3.BACK
        var guest := name=="hematite_spar"
        var red := name=="hematite_red"
        var film := name=="hematite_peacock"
        var lo := end if guest else 0
        var hi := batch.positions.size() if guest else end
        for i in range(lo,hi,3):
            var role := int(batch.optical[4*i+3])
            if guest and role!=Cut.Face.SPAR: continue
            if role in [Cut.Face.EDGE,Cut.Face.BEVEL,Cut.Face.BREAK]: continue
            var mica := batch.rotations[4*i+1]
            var tint := batch.rotations[4*i+3]
            if red and mica<0.44: continue
            if film and (tint<0.26 or mica>0.48 or role==Cut.Face.SECTION): continue
            var a := batch.positions[i]
            var b := batch.positions[i+1]
            var c := batch.positions[i+2]
            var p := (a+b+c)/3.0
            var n := batch.normals[i]
            var facing := n.dot(EYE-p*0.154)
            if facing<0.03: continue
            if name==main:
                if cut.roll.form==Roll.Form.ORBIT and p.length_squared()>0.36*0.36: continue
                if cut.roll.form==Roll.Form.ASCENT and p.y<0.23: continue
            var area := (b-a).cross(c-a).length()
            var breadth := minf(1.0,6.1*sqrt(area))
            var score := 0.67*breadth+0.73*facing+0.41*p.z
            if name==main: score -= 2.45*p.distance_squared_to(focus)
            elif guest: score -= 8.0*p.distance_squared_to(spare)
            elif red: score += 1.53*mica+0.25*batch.rotations[i*4]
            elif film: score += 1.67*tint+0.21*p.y
            var uv := Vector2(p.x,p.y-0.27*p.z)
            for other in taken:
                score -= 1.62*(1.0-smoothstep(0.13,0.54,uv.distance_to(other)))
            if score+5.0<=best: continue
            score += 5.0*field.visible(p)
            if score>best:
                best = score
                position = p
                normal = n
        if best>-INF:
            taken.append(Vector2(position.x,position.y-0.27*position.z))
            points[name] = [[position,normal]]
    return points
