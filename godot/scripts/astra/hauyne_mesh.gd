## Clockwise Godot indices from counterclockwise construction polygons.
## Every batch has one surface and the same vertex layout, including the host.
extends RefCounted

var positions := PackedVector3Array()
var normals := PackedVector3Array()
var coords := PackedVector2Array()
var traits := PackedVector2Array()
var tint := PackedColorArray()
var indices := PackedInt32Array()

func point(p: Vector3, n: Vector3, st: Vector2, uv2: Vector2, color: Color) -> int:
    var i := positions.size()
    positions.append(p)
    normals.append(n)
    coords.append(st)
    traits.append(uv2)
    tint.append(color)
    return i

func tri(a: int, b: int, c: int) -> void:
    indices.append(a)
    indices.append(c)
    indices.append(b)

func quad(a: int, b: int, c: int, d: int) -> void:
    tri(a,b,c)
    tri(a,c,d)

func finish(parent: Node3D, label: String, mat: Material) -> void:
    if indices.is_empty():
        return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = positions
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_TEX_UV] = coords
    data[Mesh.ARRAY_TEX_UV2] = traits
    data[Mesh.ARRAY_COLOR] = tint
    data[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    parent.add_child(node)
