## A convex growth cut by half-spaces. Plane normals point outwards.
## Keep the actual planes for transmitted rays, including chip angles.
extends RefCounted

var cuts: Array[Plane] = []
var faces: Array[PackedVector3Array] = []
var corners := PackedVector3Array()
var loops: Array[PackedInt32Array] = []

func cut(p: Vector3, distance := 1.0) -> void:
    cuts.append(Plane(p.normalized(), distance/p.length()))

func pair(p: Vector3) -> void:
    cut(p)
    cut(-p)

func support(dir: Vector3) -> float:
    var extent := -INF
    for p in corners:
        extent = maxf(extent,p.dot(dir))
    return extent

func corner(p: Vector3) -> int:
    for i in corners.size():
        if p.distance_squared_to(corners[i]) < 0.00000004:
            return i
    corners.append(p)
    return corners.size()-1

# Inset first, then offset each flat face by the fillet radius. Matching
# edge indices makes even the bevels and corner caps a closed solid.
func intersect(inset := 0.0) -> void:
    corners.clear()
    faces.clear()
    loops.clear()
    for i in cuts.size():
        var plane := cuts[i]
        var n := plane.normal
        var center := n*(plane.d-inset)
        var u := n.cross(Vector3.UP if absf(n.y)<0.88 else Vector3.RIGHT).normalized()*9.0
        var v := n.cross(u)
        var poly := PackedVector3Array([center-u-v,center+u-v,center+u+v,center-u+v])
        for j in cuts.size():
            if j == i: continue
            if poly.size()<3: break
            var clip := cuts[j]
            var out := PackedVector3Array()
            var a := poly[-1]
            var da := clip.distance_to(a)+inset
            for b in poly:
                var db := clip.distance_to(b)+inset
                if (da>0.0)!=(db>0.0):
                    out.append(a.lerp(b,da/(da-db)))
                if db<=0:
                    out.append(b)
                a = b
                da = db
            poly = out
        var indices := PackedInt32Array()
        var clean := PackedVector3Array()
        if poly.size()>=3:
            for p in poly:
                var k := corner(p)
                if not indices.has(k):
                    indices.append(k)
                    clean.append(corners[k])
        if clean.size()<3:
            clean.clear()
            indices.clear()
        faces.append(clean)
        loops.append(indices)

# COLOR.rg = seed and weathering, b = face / cleavage / rounded edge,
# alpha = small offset between neighbouring growth terraces.
func emit(batch: RefCounted, radius: float, key: Vector2, variation: Color, chip_index := 12) -> void:
    var edges := {}
    var caps: Array[PackedVector3Array] = []
    for c in corners.size():
        caps.append(PackedVector3Array())
    var rim := variation
    rim.b = 1.0
    for i in faces.size():
        var face := faces[i]
        if face.size()<3: continue
        var n := cuts[i].normal
        var delta := n*radius
        var patina := variation
        patina.a = fposmod(variation.a+0.381966*i,1.0)
        if i>=chip_index: patina.b = 0.55
        # The common film measures area from a fan with one shared hub.
        var hub := Vector3.ZERO
        for p in face: hub += p
        hub = hub/face.size()+delta
        for k in face.size():
            batch.local_tri(hub,face[k-1]+delta,face[k]+delta,n,patina,key)
        if radius<=0.0: continue
        var ring := loops[i]
        for j in ring.size():
            var a := ring[j-1]
            var b := ring[j]
            caps[b].append(n)
            var edge_id := mini(a,b)*256+maxi(a,b)
            if not edges.has(edge_id):
                edges[edge_id] = n
                continue
            var m: Vector3 = edges[edge_id]
            var p := corners[a]
            var q := corners[b]
            batch.local_tri(p+delta,q+delta,p+m*radius,n+m,rim,key)
            batch.local_tri(q+delta,q+m*radius,p+m*radius,n+m,rim,key)
    if radius<=0.0: return
    for i in caps.size():
        var normals := caps[i]
        if normals.size()<3: continue
        var p := corners[i]
        var axis := Vector3.ZERO
        for n in normals: axis += n
        axis = axis.normalized()
        if normals.size()==3:
            batch.local_tri(p+normals[0]*radius,p+normals[1]*radius,p+normals[2]*radius,axis,rim,key)
        else:
            var u := axis.cross(normals[0]).normalized()
            var v := axis.cross(u)
            var angles := {}
            for n in normals: angles[atan2(v.dot(n),u.dot(n))]=n
            var order := angles.keys()
            order.sort()
            for k in order.size():
                var a: Vector3 = angles[order[k-1]]
                var b: Vector3 = angles[order[k]]
                batch.local_tri(p+a*radius,p+b*radius,p+axis*radius,axis,rim,key)
