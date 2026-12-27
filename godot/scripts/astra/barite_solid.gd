## A convex crystal in its own coordinates. Each cut leaves an actual
## polygon, so that a broken edge stays broken in silhouette.
extends RefCounted

const EPS := 0.000001

class Face:
    var n: Vector3
    var loop: PackedVector3Array
    var kind: int

    func _init(normal: Vector3, points: PackedVector3Array, finish: int) -> void:
        n = normal
        loop = points
        kind = finish


var faces: Array[Face] = []


func _init(half: Vector3) -> void:
    for i in 3:
        var n := Vector3.ZERO
        var a := Vector3.ZERO
        var b := Vector3.ZERO
        n[i] = 1.0
        a[(i+1)%3] = half[(i+1)%3]
        b[(i+2)%3] = half[(i+2)%3]
        for s: float in [-1.0, 1.0]:
            var p := s*n*half[i]
            faces.append(Face.new(s*n, PackedVector3Array([
                p-a-b, p-a+b, p+a+b, p+a-b]), 0))


static func _add_unique(points: PackedVector3Array, p: Vector3) -> void:
    for v in points:
        if v.distance_squared_to(p) < EPS*EPS:
            return
    points.append(p)


# Keep n·x <= limit. The plane does not need to be normalised.
func cut(n: Vector3, limit: float, finish := 0) -> void:
    var rim := PackedVector3Array()
    for i in range(faces.size()-1, -1, -1):
        var f := faces[i]
        var points := f.loop
        var a := points[-1]
        var da := n.dot(a)-limit
        var result := PackedVector3Array()
        for b in points:
            var db := n.dot(b)-limit
            if (da < -EPS and db > EPS) or (db < -EPS and da > EPS):
                var p := a.lerp(b, da/(da-db))
                result.append(p)
                _add_unique(rim, p)
            if db <= EPS:
                result.append(b)
                if db >= -EPS:
                    _add_unique(rim, b)
            a = b
            da = db
        if result.size() < 3:
            faces.remove_at(i)
        else:
            f.loop = result
    if rim.size() < 3:
        return
    var center := Vector3.ZERO
    for v in rim:
        center += v
    center /= rim.size()
    var x := (rim[0]-center).normalized()
    var y := n.normalized().cross(x)
    var ordered: Array[Vector3] = []
    ordered.assign(rim)
    ordered.sort_custom(func(a: Vector3, b: Vector3) -> bool:
        var p := a-center
        var q := b-center
        return atan2(p.dot(y),p.dot(x)) < atan2(q.dot(y),q.dot(x)))
    faces.append(Face.new(n.normalized(), PackedVector3Array(ordered), finish))


func extent(n: Vector3) -> float:
    var h := -INF
    for face in faces:
        for v in face.loop:
            h = maxf(h, v.dot(n))
    return h


# First visible plane when approaching from +dir. Used by the callouts
# and for seating overgrowths on already cut faces.
func surface(start: Vector3, dir: Vector3) -> Array:
    var t := INF
    var n := Vector3.ZERO
    for face in faces:
        var rate := dir.dot(face.n)
        if rate > EPS:
            var reach := (face.loop[0]-start).dot(face.n)/rate
            if reach < t:
                t = reach
                n = face.n
    return [start + t*dir, n]
