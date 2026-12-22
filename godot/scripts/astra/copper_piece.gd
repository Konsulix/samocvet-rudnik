## Keep optical coordinates in the mineral's own space. The host needs
## the very same triangles in its frame for mass, contact and picking.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")

var mesh: Mesh
var pose: Transform3D
var batch := Batch.new()

# The slot is a radius across the ledge and 2.1 radii high. Scale the
# finished instance so its material keeps the original crystal planes.
static func fit(root: Node3D, faces: PackedVector3Array, size: float) -> void:
    var radius := 0.0
    for p in faces:
        radius=maxf(radius,maxf(Vector2(p.x,p.z).length(),p.y/2.1))
    root.get_child(0).scale=Vector3.ONE*(size*0.99/radius)
    root.set_meta("companion_faces",faces)

func _init(key: String, sd: int, size: float, frame: Transform3D) -> void:
    # Resolve at build time because several species host one another.
    var builder := load("res://scripts/astra/"+key+".gd") as GDScript
    var piece: Node3D=builder.companion_piece(sd,size)
    var part := piece.get_child(0) as MeshInstance3D
    mesh=part.mesh
    pose=frame*part.transform
    var faces: PackedVector3Array=piece.get_meta("companion_faces")
    batch.positions=pose*faces
    piece.free()

# Pin finders use the outward normal of each triangle, including on
# indexed, smooth shells whose vertex normals only exist for shading.
func facets() -> Batch:
    var points := batch.positions
    batch.normals.resize(points.size())
    for i in range(0,points.size(),3):
        var n := (points[i+2]-points[i]).cross(points[i+1]-points[i]).normalized()
        for j in 3: batch.normals[i+j]=n
    return batch

func finish(root: Node3D, label: String, key := "", crystal := true) -> void:
    var part := MeshInstance3D.new()
    part.name=label
    part.mesh=mesh
    part.transform=pose
    if crystal: part.set_meta("crystal",true)
    if not key.is_empty(): part.set_meta("gene",key)
    root.add_child(part)
