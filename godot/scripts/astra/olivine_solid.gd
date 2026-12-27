## A convex fragment in unit-box coordinates. Keep the polygonal faces:
## the broad windows, little chips and terminal facets can then be dressed
## separately. All face loops have right-handed outward normals.
extends RefCounted

var faces: Array[PackedVector3Array] = []
var planes: Array[Plane] = []

func _init() -> void:
    for side: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
        for hand: float in [-1.0, 1.0]:
            var n := hand*side
            var u := Vector3(n.z,n.x,n.y)
            var v := n.cross(u)
            faces.append(PackedVector3Array([n+u+v,n-u+v,n-u-v,n+u-v]))
            planes.append(Plane(n,1.0))

func slice(n: Vector3, offset: float) -> void:
    var cut := Plane(n.normalized(),offset/n.length())
    var rim := PackedVector3Array()
    for i in faces.size():
        var poly := faces[i]
        if poly.is_empty(): continue
        var a := poly[-1]
        var da := cut.distance_to(a)
        var loop := PackedVector3Array()
        for b in poly:
            var db := cut.distance_to(b)
            if (da>0.0)!=(db>0.0):
                # Interpolate starting at the same endpoint in both faces.
                var p := a.lerp(b,da/(da-db)) if da<=0.0 else b.lerp(a,db/(db-da))
                if p.distance_squared_to(a)<1e-12: p=a
                if p.distance_squared_to(b)<1e-12: p=b
                if p!=a and p!=b: loop.append(p)
                if not rim.has(p): rim.append(p)
            if db<=0.0: loop.append(b)
            a=b
            da=db
        faces[i] = loop if loop.size()>=3 else PackedVector3Array()
    if rim.size()<3: return
    var centre := mean(rim)
    var x := (rim[0]-centre).normalized()
    var y := cut.normal.cross(x)
    var order: Array[Vector3] = []
    order.assign(rim)
    order.sort_custom(func(a: Vector3,b: Vector3)->bool:
        return atan2((a-centre).dot(y),(a-centre).dot(x)) < atan2((b-centre).dot(y),(b-centre).dot(x)))
    planes.append(cut)
    faces.append(PackedVector3Array(order))

static func mean(loop: PackedVector3Array) -> Vector3:
    var mid := Vector3.ZERO
    for v in loop: mid+=v
    return mid/float(loop.size())

func support(n: Vector3) -> float:
    var h := -INF
    for face in faces:
        for v in face: h=maxf(h,n.dot(v))
    return h

func entry(origin: Vector3, ray: Vector3) -> float:
    var near := -INF
    var far := INF
    for cut in planes:
        var q := ray.dot(cut.normal)
        var gap := -cut.distance_to(origin)
        if q>1e-6: far=minf(far,gap/q)
        elif q< -1e-6: near=maxf(near,gap/q)
        elif gap<0.0: return INF
    return near if near<far else INF

func inside(p: Vector3) -> bool:
    for cut in planes:
        if cut.is_point_over(p): return false
    return true
