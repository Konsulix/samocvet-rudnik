## Compact surfaces for the matrix, the host and the companion.
## Keep the shared Astra local frame, optical attributes and mass scale.
extends "res://scripts/astra/batch.gd"

var starts := PackedInt32Array([0])
var indices := PackedInt32Array()
var corners: Dictionary[Vector3,int] = {}

# Only called within one facet. The adjoining facet resets the cache
# because it has a different normal, and may be a bevel or a break.
func corner(p: Vector3, n: Vector3, tint: Color, uv: Vector2) -> void:
    var i: int = corners.get(p,-1)
    if i < 0:
        i = positions.size()
        corners[p] = i
        local_vertex(p,n,tint,uv)
    indices.append(i)

func faces() -> PackedVector3Array:
    var result := PackedVector3Array()
    result.resize(indices.size())
    for i in indices.size(): result[i]=positions[indices[i]]
    return result

func volume() -> float:
    var six := 0.0
    for i in range(0,indices.size(),3):
        var a := positions[indices[i]]
        var b := positions[indices[i+1]]
        var c := positions[indices[i+2]]
        six += a.dot(b.cross(c))
    return absf(six)/6.0

func finish(parent: Node3D, label: String, mat: Material, tag := "") -> void:
    if indices.is_empty():
        return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = positions
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_COLOR] = tints
    data[Mesh.ARRAY_INDEX] = indices
    var fmt := 0
    if not coords.is_empty():
        data[Mesh.ARRAY_TEX_UV] = coords
    if not optical.is_empty():
        data[Mesh.ARRAY_CUSTOM0] = optical
        data[Mesh.ARRAY_CUSTOM1] = rotations
        fmt = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
        fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, fmt)
    mesh.surface_set_material(0,mat)
    var instance := MeshInstance3D.new()
    instance.name = label
    instance.mesh = mesh
    if tag in ["base","crystal"]:
        instance.set_meta(tag,true)
    elif tag != "":
        instance.set_meta("gene",tag)
    parent.add_child(instance)
