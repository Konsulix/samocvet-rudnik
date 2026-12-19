## Growth polygons in crystal space. The initial coat follows old faces,
## then any later damage removes grains without advancing the random stream.
extends RefCounted

var center: Vector3
var frame: Basis
var radius: float
var planes: Array[Plane] = []
var growth_faces: Array[PackedVector3Array] = []
var deepest: Array[Plane] = []
var intact := 0
var aged := 0

func _init(p: Vector3, basis: Basis, size: float) -> void:
    center = p
    frame = basis
    radius = size

func add(poly: PackedVector3Array, n: Vector3) -> void:
    if poly.size()<3: return
    growth_faces.append(poly)
    planes.append(Plane(n.normalized(),poly[0]))
    intact += 1
    aged += 1
