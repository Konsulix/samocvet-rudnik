## A convex growth envelope followed by rectangular, re-entrant cleavage.
## The two lists have different roles. Once the first notch is made the
## envelope stays fixed, and each new wall is trimmed by earlier notches.
extends RefCounted

const AXIS := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
const EPS := 0.000002

class Face:
    var p: PackedVector3Array
    var n: Vector3
    var kind: float

    func _init(poly: PackedVector3Array, outward: Vector3, finish: float) -> void:
        p = poly
        n = outward
        kind = finish

var faces: Array[Face] = []
var shell: Array[Plane] = []
var missing: Array[AABB] = []

static func rect(at: Vector3, u: Vector3, v: Vector3) -> PackedVector3Array:
    return PackedVector3Array([at-u-v,at+u-v,at+u+v,at-u+v])

static func centre(poly: PackedVector3Array) -> Vector3:
    var sum := Vector3.ZERO
    for p in poly: sum += p
    return sum / poly.size()

func _init() -> void:
    for k in 3:
        for s: float in [-1.0,1.0]:
            var n: Vector3 = AXIS[k] * s
            var u: Vector3 = AXIS[(k+1)%3]
            faces.append(Face.new(rect(n,u,n.cross(u)),n,0.0))
            shell.append(Plane(n,1.0))

## Clip an envelope once. Collect on-plane edge vertices for the new face.
func cut(axis: Vector3, distance: float, kind: float) -> void:
    var n := axis.normalized()
    var d := distance / axis.length()
    var rim: Array[Vector3] = []
    for i in range(faces.size()-1,-1,-1):
        var face := faces[i]
        var rest := PackedVector3Array()
        var a := face.p[-1]
        var da := n.dot(a) - d
        for b in face.p:
            var db := n.dot(b) - d
            if (da > EPS) != (db > EPS):
                var p := a.lerp(b,clampf(da/(da-db),0,1))
                var seen := false
                for other in rim:
                    if p.distance_squared_to(other) < 1.0e-11:
                        seen = true
                        p = other
                        break
                if not seen: rim.append(p)
                if p.distance_squared_to(a) > 1.0e-11 and p.distance_squared_to(b) > 1.0e-11:
                    rest.append(p)
            if db <= EPS: rest.append(b)
            a = b
            da = db
        if rest.size() < 3: faces.remove_at(i)
        else: face.p = rest
    if rim.size() < 3: return
    var c := centre(PackedVector3Array(rim))
    var u := (rim[0]-c).normalized()
    var v := n.cross(u)
    rim.sort_custom(func(a: Vector3,b: Vector3)->bool:
        return atan2((a-c).dot(v),(a-c).dot(u)) < atan2((b-c).dot(v),(b-c).dot(u)))
    faces.append(Face.new(PackedVector3Array(rim),n,kind))
    shell.append(Plane(n,d))

static func clip(p: PackedVector3Array, n: Vector3, d: float) -> PackedVector3Array:
    var out := PackedVector3Array()
    if p.size() < 3: return out
    var a := p[-1]
    var da := a.dot(n)-d
    for b in p:
        var db := b.dot(n)-d
        if (da > EPS) != (db > EPS):
            var q := a.lerp(b,clampf(da/(da-db),0,1))
            if q.distance_squared_to(a) > 1e-11 and q.distance_squared_to(b) > 1e-11:
                out.append(q)
        if db <= EPS: out.append(b)
        a = b
        da = db
    return out

static func outside(p: PackedVector3Array, box: AABB, out: Array[PackedVector3Array]) -> void:
    var lo := p[0]
    var hi := lo
    for q in p:
        lo = lo.min(q)
        hi = hi.max(q)
    if lo.x >= box.end.x or lo.y >= box.end.y or lo.z >= box.end.z or \
        hi.x <= box.position.x or hi.y <= box.position.y or hi.z <= box.position.z:
        out.append(p)
        return
    for k in 3:
        for s: float in [-1.0,1.0]:
            var n: Vector3 = AXIS[k]*s
            var d := box.end[k] if s > 0 else -box.position[k]
            if (hi[k] if s > 0 else -lo[k]) <= d + EPS: continue
            var piece := clip(p,-n,-d)
            if piece.size() >= 3: out.append(piece)
            p = clip(p,n,d)
            if p.size() < 3: return

func notch(box: AABB) -> void:
    var result: Array[Face] = []
    var stock: Array[PackedVector3Array] = []
    for face in faces:
        stock.clear()
        outside(face.p, box, stock)
        for p in stock: result.append(Face.new(p,face.n,face.kind))
    for k in 3:
        for s: float in [-1.0,1.0]:
            var n: Vector3 = AXIS[k]*s
            var c := box.get_center() + box.size * n * 0.5
            if absf(c[k]) >= 1.0: continue
            var u: Vector3 = AXIS[(k+1)%3]
            var v := n.cross(u)
            var p := rect(c,u*box.size*0.5,v*box.size*0.5)
            for plane in shell:
                p = clip(p,plane.normal,plane.d)
                if p.size() < 3: break
            if p.size() < 3: continue
            stock = [p]
            for old in missing:
                var parts: Array[PackedVector3Array] = []
                for polygon in stock: outside(polygon,old,parts)
                stock = parts
                if stock.is_empty(): break
            for polygon in stock: result.append(Face.new(polygon,-n,0.34))
    missing.append(box)
    faces = result

func support(n: Vector3) -> float:
    var reach := -INF
    for f in faces:
        for p in f.p: reach = maxf(reach,p.dot(n))
    return reach
