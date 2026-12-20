## Convex cleavage in a unit box. Each cut reuses the same rim vertices on
## the neighbouring faces. Both the bed and its crystals can be sectioned.
extends RefCounted

var planes: Array[Plane] = []
var faces: Array[PackedVector3Array] = []

func _init() -> void:
    for side in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
        for direction: float in [-1.0,1.0]:
            var n: Vector3 = side*direction
            var u := Vector3(n.z,n.x,n.y)
            var v := n.cross(u)
            planes.append(Plane(n,1.0))
            faces.append(PackedVector3Array([n+u+v,n-u+v,n-u-v,n+u-v]))

func cut(axis: Vector3, d: float) -> void:
    var plane := Plane(axis.normalized(),d/axis.length())
    var rim := PackedVector3Array()
    for i in faces.size():
        var poly := faces[i]
        if poly.is_empty():
            continue
        var next := PackedVector3Array()
        var a := poly[-1]
        var da := plane.distance_to(a)
        for b in poly:
            var db := plane.distance_to(b)
            if (da>0.000001) != (db>0.000001):
                # Compute both sides of a cut edge from its inside endpoint.
                var t := clampf(da/(da-db),0.0,1.0)
                var p := a.lerp(b,t) if da<=0.000001 else b.lerp(a,clampf(db/(db-da),0.0,1.0))
                var seen := false
                for other in rim:
                    if p.distance_squared_to(other)<1.0e-11:
                        seen = true
                        p = other
                        break
                if not seen:
                    rim.append(p)
                if p.distance_squared_to(a)>1.0e-11 and p.distance_squared_to(b)>1.0e-11:
                    next.append(p)
            if db<=0.000001:
                next.append(b)
            a = b
            da = db
        faces[i] = next if next.size()>=3 else PackedVector3Array()
    if rim.size()<3:
        return
    var centre := mean(rim)
    var u := (rim[0]-centre).normalized()
    var v := plane.normal.cross(u)
    var order: Array[Vector3] = []
    order.assign(rim)
    order.sort_custom(func(a: Vector3,b: Vector3)->bool:
        return atan2((a-centre).dot(v),(a-centre).dot(u)) < atan2((b-centre).dot(v),(b-centre).dot(u)))
    planes.append(plane)
    faces.append(PackedVector3Array(order))

static func mean(points: PackedVector3Array) -> Vector3:
    var centre := Vector3.ZERO
    for p in points:
        centre += p
    return centre/float(points.size())

func support(n: Vector3) -> float:
    var depth := -INF
    for face in faces:
        for p in face:
            depth = maxf(depth,n.dot(p))
    return depth

func reach(d: Vector3) -> float:
    var distance := INF
    for plane in planes:
        var rate := plane.normal.dot(d)
        if rate>0.000001:
            distance = minf(distance,plane.d/rate)
    return distance
