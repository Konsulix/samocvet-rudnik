## Indexed shells. Keep the CPU triangles in the same order as the draw
## indices for volume, the garden, picking and the butterfly's approach.
extends RefCounted

var points := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var uv := PackedVector2Array()
var details := PackedVector2Array()
var indices := PackedInt32Array()
var faces := PackedVector3Array()
var ids := PackedVector2Array()
var outlines: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []
var volume := 0.0
var _six := 0.0
var _first := 0
var _start := 0

func vertex(p: Vector3, tint: Color, local := Vector3.ZERO, mode := 0.0) -> int:
    var i := points.size()
    points.append(p)
    normals.append(Vector3.ZERO)
    tints.append(tint)
    uv.append(Vector2(local.x,local.y))
    details.append(Vector2(local.z,mode))
    return i

func triangle(i: int, j: int, k: int) -> void:
    var a := points[i]
    var b := points[j]
    var c := points[k]
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-21: return
    normals[i]+=n
    normals[j]+=n
    normals[k]+=n
    indices.append(i)
    indices.append(j)
    indices.append(k)
    faces.append(a)
    faces.append(b)
    faces.append(c)
    _six+=a.dot(n)

# Both rings run from +X towards +Z. A pole is a one-element ring.
func bridge(low: PackedInt32Array, high: PackedInt32Array) -> void:
    if low.is_empty(): return
    if low.size()==1:
        for i in high.size(): triangle(low[0],high[i],high[i-1])
    elif high.size()==1:
        for i in low.size(): triangle(low[i-1],low[i],high[0])
    else:
        for i in low.size():
            var a := low[i-1]
            var b := low[i]
            var c := high[i-1]
            var d := high[i]
            if points[a].distance_squared_to(points[d])<points[b].distance_squared_to(points[c]):
                triangle(a,b,d)
                triangle(a,d,c)
            else:
                triangle(a,b,c)
                triangle(b,d,c)

# Each closed solid has its own outline. Shadows of neighbouring fingers
# can overlap without closing the channel between their projections.
func seal(footprint := true) -> void:
    var flat := PackedVector2Array()
    for i in range(_first,points.size()):
        normals[i]=normals[i].normalized()
        if footprint: flat.append(Vector2(points[i].x,points[i].z))
    volume+=absf(_six)/6.0
    if footprint:
        var hull := Geometry2D.convex_hull(flat)
        var box := Rect2(hull[0],Vector2.ZERO)
        for q in hull: box=box.expand(q)
        var keys := PackedVector2Array()
        keys.resize(faces.size()-_start)
        keys.fill(Vector2(outlines.size(),0))
        ids.append_array(keys)
        outlines.append(hull)
        bounds.append(box)
    _first=points.size()
    _start=faces.size()
    _six=0.0

func finish(parent: Node3D, label: String, mat: Material, base := false) -> void:
    if indices.is_empty(): return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=points
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_COLOR]=tints
    data[Mesh.ARRAY_TEX_UV]=uv
    data[Mesh.ARRAY_TEX_UV2]=details
    data[Mesh.ARRAY_INDEX]=indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var instance := MeshInstance3D.new()
    instance.name=label
    instance.mesh=mesh
    instance.set_meta("base" if base else "crystal",true)
    parent.add_child(instance)
