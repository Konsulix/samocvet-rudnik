## Clockwise Godot indices from counterclockwise construction polygons.
## Every batch has one surface and the same vertex layout, including the host.
extends RefCounted

const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Flat := preload("res://scripts/astra/batch.gd")
var film := PackedVector2Array()
var box := AABB()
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

## A front face may be buried under the next flake of the same mineral.
## Project its callout outwards on the CPU, before arrays go to the renderer.
func exposed(pin: Array) -> Array:
    var p: Vector3 = pin[0]
    var direction := (Vector3(0,0.68,5.7)-p).normalized()
    var origin := p+direction*0.0004
    var best := 0.0
    var result := pin
    for k in range(0,indices.size(),3):
        var a := positions[indices[k]]
        var b := positions[indices[k+1]]
        var c := positions[indices[k+2]]
        if maxf(a.z,maxf(b.z,c.z))<origin.z: continue
        var hit: Variant = Geometry3D.ray_intersects_triangle(origin,direction,a,b,c)
        if hit==null: continue
        var depth := p.distance_squared_to(hit)
        if depth<=best: continue
        var normal := (c-a).cross(b-a).normalized()
        if normal.dot(direction)<=0.01: continue
        best = depth
        result = [hit,normal]
    return result

## The shared film works on triangle fans without indices. Expand only
## for coated finds, flag rolled edges and fresh breaks as uncoatable,
## then scatter the mask back onto the original, indexed surface.
func coat(sd: int, chance: float) -> Rainbow:
    var flat := Flat.new()
    flat.positions = faces()
    flat.coords.resize(indices.size())
    flat.tints.resize(indices.size())
    flat.normals.resize(indices.size())
    for i in range(0,indices.size(),3):
        var j := indices[i]
        flat.normals[i] = normals[j]
        flat.coords[i] = Vector2(traits[j].x,0.0)
        flat.tints[i] = Color(0,0,1.0 if tint[j].g>0.0 else 0.0)
    var rainbow := Rainbow.new()
    rainbow.coat(sd,flat,chance,0.055)
    if not flat.film.is_empty():
        film.resize(positions.size())
        for i in indices.size(): film[indices[i]] = flat.film[i]
    return rainbow

func faces() -> PackedVector3Array:
    var result := PackedVector3Array()
    result.resize(indices.size())
    for i in indices.size(): result[i] = positions[indices[i]]
    return result

func finish(parent: Node3D, label: String, mat: Material) -> MeshInstance3D:
    if indices.is_empty():
        return null
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = positions
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_TEX_UV] = coords
    data[Mesh.ARRAY_TEX_UV2] = traits
    data[Mesh.ARRAY_COLOR] = tint
    data[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    var flags := 0
    if not film.is_empty():
        data[Mesh.ARRAY_CUSTOM0] = film.to_byte_array().to_float32_array()
        flags = Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
    mesh.surface_set_material(0,mat)
    var node := MeshInstance3D.new()
    node.name = label
    node.mesh = mesh
    parent.add_child(node)
    box = mesh.get_aabb()
    return node
