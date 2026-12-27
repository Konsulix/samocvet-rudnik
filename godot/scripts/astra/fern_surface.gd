## Indexed, closed shells. The authoring order is right-handed.
extends RefCounted

var points := PackedVector3Array()
var coord := PackedVector2Array()
var params := PackedVector2Array()
var dye := PackedColorArray()
var triangles := PackedInt32Array()

func point(p: Vector3, uv: Vector2, uv2: Vector2, tint: Color) -> void:
    points.append(p)
    coord.append(uv)
    params.append(uv2)
    dye.append(tint)

func quad(a: int, b: int, c: int, d: int) -> void:
    triangles.append(a)
    triangles.append(b)
    triangles.append(c)
    triangles.append(a)
    triangles.append(c)
    triangles.append(d)

func join(width: int, closed := false) -> void:
    var start := points.size() - width
    for i in range(start, start + width - 1):
        quad(i - width, i, i + 1, i - width + 1)
    if closed:
        quad(start - 1, start + width - 1, start, start - width)

func attach(parent: Node3D, label: String, mat: Material) -> void:
    if points.is_empty():
        return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = points
    data[Mesh.ARRAY_TEX_UV] = coord
    data[Mesh.ARRAY_TEX_UV2] = params
    data[Mesh.ARRAY_COLOR] = dye
    var order := triangles.duplicate()
    for i in range(0,order.size(),3):
        order[i+1] = triangles[i+2]
        order[i+2] = triangles[i+1]
    data[Mesh.ARRAY_INDEX] = order
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
    mesh.surface_set_material(0, mat)
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)

## Clockwise triangles, also used by the shared life bridge. Signed
## tetrahedra measure actual shell volume, including broken-away corners.
func facets(pose := Transform3D.IDENTITY) -> PackedVector3Array:
    var vv := pose*points
    var faces := PackedVector3Array()
    faces.resize(triangles.size())
    var i1 := 1 if pose.basis.determinant()<0 else 2
    for i in range(0,triangles.size(),3):
        faces[i] = vv[triangles[i]]
        faces[i+1] = vv[triangles[i+i1]]
        faces[i+2] = vv[triangles[i+3-i1]]
    return faces
