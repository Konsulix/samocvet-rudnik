## Attach a callout to the centroid and outward normal of a triangle
## with the right coating. Prefer a broad front-facing, unobscured facet.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Shadow := preload("res://scripts/astra/hematite_shadow.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const EYE := Vector3(0,0.216,0.976)

static func locate(cut: Cut, field: Shadow, parts: Array, end: int, focus: Vector3,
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
        var shortlist: Array = []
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
            # Blood mica is the scarlet sector of the orbit, not the
            # permanent powder and few small scales on the iron kernel.
            if red and cut.roll.form==Roll.Form.ORBIT and p.length_squared()<0.13: continue
            var n := batch.normals[i]
            var facing := n.dot(EYE-p*0.154)
            if facing<0.03: continue
            if name==main:
                if cut.roll.form==Roll.Form.ORBIT and p.length_squared()>0.36*0.36: continue
                if cut.roll.form==Roll.Form.ASCENT and p.y<0.23: continue
                # The midplane of a pulsing ligament hardly moves with the banks.
                if cut.roll.form==Roll.Form.PULSE and (mica<0.5 or batch.rotations[4*i]<0.984): continue
                if cut.roll.form==Roll.Form.FALSE_MIRROR and role!=Cut.Face.MIRROR: continue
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
            if score+5.0<=best-1.68: continue
            score += 5.0*field.visible(p)
            if score>best-1.68:
                # Keep the best face in each neighbourhood. This also gives
                # a distinct second choice if a thin overhang hides the first.
                var cell := Vector2i((uv*9.0).floor())
                var slot := -1
                for j in shortlist.size():
                    if shortlist[j][3]==cell:
                        slot = j
                        break
                var rank := [score,p,n,cell]
                if slot>=0:
                    if shortlist[slot][0]<score: shortlist[slot]=rank
                elif shortlist.size()<8:
                    shortlist.append(rank)
                else:
                    var weak := 0
                    for j in range(1,8):
                        if shortlist[j][0]<shortlist[weak][0]: weak=j
                    if shortlist[weak][0]<score: shortlist[weak]=rank
            if score>best:
                best = score
                position = p
                normal = n
        if best>-INF:
            shortlist.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
            # At a plate junction the brightest three candidates can all
            # lie under the same lip. Stop at the first exposed one.
            for j in shortlist.size():
                var hit := _front(parts,shortlist[j][1],shortlist[j][2],name)
                if not hit.is_empty():
                    position = hit[0]
                    normal = hit[1]
                    break
            taken.append(Vector2(position.x,position.y-0.27*position.z))
            points[name] = [[position,normal]]
    return points

# Resolve sub-voxel overlap against the real metal and host triangles.
# A film may only move to an equally coated face, never to the bare rim.
static func _front(parts: Array, target: Vector3, normal: Vector3, name: String) -> Array:
    var ray := (EYE-target*0.149).normalized()
    var from := target+0.00005*ray
    var depth := target.dot(ray)
    var surface := [target,normal]
    var match_tag := true
    for batch: Batch in parts:
        var v := batch.positions
        var norm := batch.normals
        for i in range(0,v.size(),3):
            # Cull using triangle winding, as the rendered faces do.
            # The interpolated optical normal can lean away at the rim.
            if (v[i+2]-v[i]).cross(v[i+1]-v[i]).dot(ray)<=0.0: continue
            var p: Variant = Geometry3D.ray_intersects_triangle(from,ray,v[i],v[i+1],v[i+2])
            if p==null or p.dot(ray)<=depth: continue
            depth = p.dot(ray)
            surface = [p,norm[i]]
            if batch.optical.is_empty():
                match_tag = false
                continue
            var face := int(batch.optical[i*4+3])
            var red := batch.rotations[i*4+1]
            var coat := batch.rotations[i*4+3]
            match name:
                "hematite_red": match_tag = red>=0.44
                "hematite_peacock": match_tag = coat>=0.26 and red<0.48 and face!=Cut.Face.SECTION
                "hematite_spar": match_tag = face==Cut.Face.SPAR
                "hematite_pulse": match_tag = red>=0.5 and batch.rotations[i*4]>0.95
                "hematite_false_mirror": match_tag = face==Cut.Face.MIRROR
                _: match_tag = face!=Cut.Face.SPAR
    return surface if match_tag else []
