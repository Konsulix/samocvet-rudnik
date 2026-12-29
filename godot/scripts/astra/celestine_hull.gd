## A closed convex cell. All cuts, including the little stepped bevel on the
## edges, are built in crystal coordinates before the instance is batched.
extends RefCounted

var faces: Array[PackedVector3Array] = []
var normals := PackedVector3Array()

func _init(size: Vector3) -> void:
    for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
        var u := Vector3(axis.z,axis.x,axis.y)
        var v := axis.cross(u)
        for side in [-axis,axis]:
            faces.append(PackedVector3Array([(side-u-v)*size,(side+u-v)*size,
                    (side+u+v)*size,(side-u+v)*size]))
            normals.append(side)

# Sutherland-Hodgman in each face. Order the new rim in the cutting plane.
func clip(n: Vector3, limit: float) -> void:
    var rim := PackedVector3Array()
    for i in range(faces.size()-1,-1,-1):
        var face := faces[i]
        var poly := PackedVector3Array()
        var a := face[-1]
        var da := n.dot(a)-limit
        for b in face:
            var db := n.dot(b)-limit
            if (da>0.0) != (db>0.0):
                var p := a.lerp(b,da/(da-db))
                var duplicate := false
                for r in rim:
                    if r.distance_squared_to(p)<1.0e-11:
                        duplicate = true
                        break
                if not duplicate: rim.append(p)
                if da!=0.0 and db!=0.0:
                    poly.append(p)
            if db<=0.0: poly.append(b)
            da = db
            a = b
        if poly.size()<3:
            faces.remove_at(i)
            normals.remove_at(i)
        else:
            faces[i] = poly
    if rim.size()<3: return
    var centre := mean(rim)
    var tangent := (rim[0]-centre).normalized()
    var bitangent := n.normalized().cross(tangent)
    var angles := PackedFloat32Array()
    var sorted := PackedVector3Array()
    for p in rim:
        var angle := atan2((p-centre).dot(bitangent),(p-centre).dot(tangent))
        var at := angles.bsearch(angle)
        angles.insert(at,angle)
        sorted.insert(at,p)
    faces.append(sorted)
    normals.append(n.normalized())

static func mean(face: PackedVector3Array) -> Vector3:
    var centre := Vector3.ZERO
    for p in face: centre += p
    return centre/face.size()

func support(n: Vector3) -> float:
    var d := -INF
    for face in faces:
        for p in face:
            d = maxf(d,p.dot(n))
    return d

func emit(mesh: Batch, tint: Color, uv: Vector2, habit: Vector2, bevel: float) -> void:
    var start := mesh.positions.size()
    for i in faces.size():
        var face := faces[i]
        var n := normals[i]
        if bevel<=0.0:
            for j in range(2,face.size()):
                mesh.local_tri(face[0],face[j-1],face[j],n,tint,uv)
            continue
        # The old vertex is set just inside all three planes. The new ring
        # stays on this face. It catches a real, very narrow reflection.
        var centre := mean(face)
        var rim := PackedVector3Array()
        for p in face:
            rim.append(p.lerp(centre,minf(0.42,bevel/maxf(0.0001,p.distance_to(centre)))))
        var inset := 1.0-0.31*bevel
        for j in face.size():
            var a := face[j-1]*inset
            var b := face[j]*inset
            mesh.local_tri(rim[j-1],a,b,n,tint,uv)
            mesh.local_tri(rim[j],rim[j-1],b,n,tint,uv)
        # Film uses distance from the centre of the face to its rim.
        for j in face.size():
            mesh.local_tri(centre,rim[j-1],rim[j],n,tint,uv)
    for i in mesh.positions.size()-start:
        mesh.film.append(habit)

const Batch := preload("res://scripts/astra/batch.gd")
