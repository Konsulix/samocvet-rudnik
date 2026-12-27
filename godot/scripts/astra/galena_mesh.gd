## Flat facets. Positions and normals live in the space of the returned node.
## UV is measured along the lattice, even on pieces left by a cleavage cut.
extends RefCounted

var pos := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var colors := PackedColorArray()
var along := PackedFloat32Array()
var indices := PackedInt32Array()

var origin := Vector3.ZERO
var frame := Basis.IDENTITY
var half := Vector3.ONE
var body := -1

func place(p: Vector3, axes: Basis, size: Vector3, number: int) -> void:
    origin = p
    frame = axes
    half = size
    body = number

func vertex(p: Vector3, n: Vector3, u: Vector3, st: Vector2, c: Color) -> void:
    pos.append(p)
    normals.append(n)
    colors.append(c)
    uv.append(st)
    along.append(u.x)
    along.append(u.y)
    along.append(u.z)
    along.append(body)

## Polygons are convex and counterclockwise about the outward normal.
func patch(points: PackedVector3Array, outward: Vector3, shade: Color) -> void:
    if points.size() < 3: return
    var n := (outward / half).normalized()
    var i := n.abs().min_axis_index()
    var u := Vector3.ZERO
    u[i] = 1.0
    u = u.slide(n).normalized()
    var v := n.cross(u)
    var normal := frame * n
    var tangent := frame * u
    var start := pos.size()
    for p in points:
        var w := p * half
        vertex(origin + frame * w, normal, tangent, Vector2(w.dot(u), w.dot(v)), shade)
    for k in range(1, points.size() - 1):
        var sign_d := (points[k] - points[0]).cross(points[k+1] - points[0]).dot(outward)
        if absf(sign_d) < 1.0e-10: continue
        indices.append(start)
        indices.append(start + k + int(sign_d > 0.0))
        indices.append(start + k + int(sign_d < 0.0))

func facet(a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3, shade: Color) -> void:
    var n := (c - a).cross(d - b)
    if n.length_squared() < 1.0e-16: return
    n = n.normalized()
    if n.dot(facing) < 0.0: n = -n
    patch(PackedVector3Array([a,b,c,d]),n,shade)

func finish(parent: Node3D, label: String, mat: Material, tag: String) -> void:
    if indices.is_empty(): return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = pos
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_COLOR] = colors
    data[Mesh.ARRAY_TEX_UV] = uv
    data[Mesh.ARRAY_CUSTOM0] = along
    data[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {},
        Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    mesh.surface_set_material(0,mat)
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    node.set_meta(tag,true)
    parent.add_child(node)
