## Flat facets. Positions and normals live in the space of the returned node.
## UV is measured along the lattice, even on pieces left by a cleavage cut.
extends RefCounted

var pos := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var colors := PackedColorArray()
var along := PackedFloat32Array()
var indices := PackedInt32Array()

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
var fan := false
var sugar := false
var hosts: Array[Facets] = []
var film := PackedVector2Array()

var origin := Vector3.ZERO
var frame := Basis.IDENTITY
var half := Vector3.ONE
var body := -1

func place(p: Vector3, axes: Basis, size: Vector3, number: int) -> void:
    origin = p
    frame = axes
    half = size
    body = number
    if sugar and body>=0: hosts.append(Facets.new(p,axes,size[size.max_axis_index()]))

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
    if sugar and body>=0 and shade.b<.83 and n.dot(frame.transposed()*Vector3(0,.21,1))>.0:
        var host := hosts[-1]
        var poly := PackedVector3Array()
        for p in points: poly.append(p*half/host.radius)
        host.add(poly,n)
    var normal := frame * n
    var tangent := frame * u
    var start := pos.size()
    if fan and body>=0 and shade.b<.83:
        # The common coating measures and shades each triangle radially.
        # Add a common centre to this face, leaving its boundary intact.
        var centre := Vector3.ZERO
        for p in points: centre += p
        var f := PackedVector3Array([centre/points.size()])
        f.append_array(points)
        f.append(points[0])
        points = f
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

func triangles() -> PackedVector3Array:
    var points := PackedVector3Array()
    points.resize(indices.size())
    for i in indices.size(): points[i] = pos[indices[i]]
    return points

func volume() -> float:
    var six := 0.0
    for i in range(0,indices.size(),3):
        six += pos[indices[i]].dot(pos[indices[i+1]].cross(pos[indices[i+2]]))
    return absf(six)/6.0

func oxidize(layer: Rainbow, sd: int) -> void:
    var triangles := Batch.new()
    for i in indices:
        triangles.vertex(pos[i],normals[i],colors[i],Vector2(along[4*i+3],0))
    layer.coat(sd,triangles,1.0,.37 if fan else 1.0)
    if not triangles.film.is_empty():
        film.resize(pos.size())
        for i in indices.size(): film[indices[i]] = triangles.film[i]
    fan = false

func finish(parent: Node3D, label: String, mat: Material, tag: String) -> void:
    if indices.is_empty(): return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = pos
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_COLOR] = colors
    data[Mesh.ARRAY_TEX_UV] = uv
    if not film.is_empty():
        # The young cubes are added after the old faces were coated.
        film.resize(pos.size())
        data[Mesh.ARRAY_TEX_UV2] = film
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
