## Common alignment for the Fire Horizon. Keep a broad face towards the
## studio while allowing the individual crystal to twist around its axis.
extends "res://scripts/astra/skull_mineral.gd"

static func facing(axis: Vector3, turn: float) -> Basis:
    var right := axis.cross(VIEW)
    if right.length_squared()<0.0001: right=axis.cross(Vector3.UP)
    right=right.normalized().rotated(axis,turn)
    return Basis(right,axis,right.cross(axis).normalized())

# The landmark is in the opening. The foot stays on the displaced scan.
static func outward(s: Site) -> Vector3:
    if s.focus!=Vector3.ZERO and s.p.distance_squared_to(s.focus)>0.0001:
        return s.p.direction_to(s.focus)
    return s.axis

# Indexed species keep their native vertex layouts. Use the actual face
# centres for callouts and unpack only the positions needed by life.
static func pin_faces(s: Site, at: Vector3, pos: PackedVector3Array, indices: PackedInt32Array, first: int) -> void:
    var best := -INF
    for i in range(first,indices.size(),3):
        var a := pos[indices[i]]
        var b := pos[indices[i+1]]
        var c := pos[indices[i+2]]
        var n := (c-a).cross(b-a).normalized()
        if n==Vector3.ZERO: continue
        var mid := (a+b+c)/3.0
        var score := VIEW.dot(mid-at)+s.r*0.52*n.dot(VIEW)-0.78*mid.distance_to(at)
        if score>best:
            best=score
            s.hit=[mid,n]

static func survey(root: Node3D, pos: PackedVector3Array, indices: PackedInt32Array) -> float:
    var tris := PackedVector3Array()
    tris.resize(indices.size())
    var six := 0.0
    for i in range(0,indices.size(),3):
        var a := pos[indices[i]]
        var b := pos[indices[i+1]]
        var c := pos[indices[i+2]]
        tris[i]=a
        tris[i+1]=b
        tris[i+2]=c
        six+=a.dot(b.cross(c))
    root.get_meta("survey_crystals").append(tris)
    return absf(six)/6.0
