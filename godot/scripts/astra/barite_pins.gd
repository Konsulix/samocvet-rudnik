## Project each intended landmark onto the visible side of the growth.
## The adapter can use these anchors even before the studio is created.
extends RefCounted

const Bed := preload("res://scripts/astra/barite_bed.gd")
const Guest := preload("res://scripts/astra/barite_guest.gd")
const SCALE := Bed.RAY_SCALE
const EYE := Vector3(0,0.19988322,0.97981973)
const UP := Vector3(0,0.97981973,-0.19988322)
const OFFSETS := [Vector2.ZERO, Vector2(0,0.06),Vector2(-0.06,0),Vector2(0.06,0),Vector2(0,-0.06),
    Vector2(0.09,0.09),Vector2(-0.09,0.09),Vector2(0.09,-0.09),Vector2(-0.09,-0.09),
    Vector2(0,0.18),Vector2(-0.18,0),Vector2(0.18,0),Vector2(0,-0.18)]


static func _locate(mesh: TriangleMesh, point: Vector3, prior: PackedVector3Array,
        blockers: Array[TriangleMesh]) -> Array:
    var best := -INF
    var marker := []
    for uv: Vector2 in OFFSETS:
        var anchor := point+Vector3.RIGHT*uv.x+UP*uv.y
        var eye := (anchor+EYE*5.0)*SCALE
        var contact := mesh.intersect_segment(eye,(anchor-EYE*5.0)*SCALE)
        if contact.is_empty(): continue
        var p: Vector3 = contact.position/SCALE
        var n: Vector3 = contact.normal
        var hidden := false
        for other in blockers:
            if not other.intersect_segment(eye,contact.position).is_empty():
                hidden = true
                break
        if hidden: continue
        var score := 0.24*n.dot(EYE)-2.15*uv.length()-0.48*p.distance_to(point)
        for q in prior:
            score -= maxf(0.0,0.25-(q-p).cross(EYE).length())*4.0
        if score>best:
            best = score
            marker = [p,n]
    return marker


static func fit(grown: Dictionary, spar: PackedVector3Array, bed: Bed, guest: Guest) -> void:
    var crystal: TriangleMesh
    var blockers: Array[TriangleMesh] = []
    if bed:
        crystal = bed.cast
        blockers.append(bed.survey)
    else:
        crystal = TriangleMesh.new()
        crystal.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*spar)
    var prior := PackedVector3Array()
    var guest_blocks: Array[TriangleMesh] = []
    if guest:
        blockers.append(guest.survey)
        guest_blocks.assign([crystal,bed.survey])
    for key in grown:
        var is_guest: bool = guest != null and key==guest.key
        var pin := _locate(guest.survey if is_guest else crystal,grown[key][0][0],prior,
            guest_blocks if is_guest else blockers)
        if not pin.is_empty():
            grown[key] = [pin]
            prior.append(pin[0])
