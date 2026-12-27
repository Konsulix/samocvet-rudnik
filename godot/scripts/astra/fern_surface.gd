## A CPU-side stream of ribbons. UV and UV2 carry coordinates in the
## individual leaflet or the rupture face. No vertex colours are lit directly.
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
    data[Mesh.ARRAY_INDEX] = triangles
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
    mesh.surface_set_material(0, mat)
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
