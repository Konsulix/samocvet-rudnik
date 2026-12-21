## A CPU-side, flat-shaded triangle list. No space or resources shared between builds.
extends RefCounted

var positions := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var coords := PackedVector2Array()
var film := PackedVector2Array()
var optical := PackedFloat32Array()
var rotations := PackedFloat32Array()

# Optional local frame per crystal, packed into two RGBA float attributes.
var frame := Basis.IDENTITY
var rotation := Quaternion.IDENTITY
var scale := 1.0
var origin := Vector3.ZERO
var height := 1.0

func vertex(p: Vector3, n: Vector3, c: Color, uv: Vector2 = Vector2.ZERO) -> void:
    positions.push_back(p)
    normals.push_back(n)
    tints.push_back(c)
    coords.push_back(uv)

func triangle(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, shade: Color, uv: Vector2 = Vector2.ZERO) -> void:
    var n := (b - a).cross(c - a)
    if n.length_squared() < 1e-18:
        return
    n = n.normalized()
    if n.dot(outward) < 0:
        n = -n
        vertex(a, n, shade, uv)
        vertex(b, n, shade, uv)
        vertex(c, n, shade, uv)
    else:
        vertex(a, n, shade, uv)
        vertex(c, n, shade, uv)
        vertex(b, n, shade, uv)

func local_vertex(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void:
    vertex(origin + frame * (p * scale), n, c, uv)
    optical.push_back(p.x)
    optical.push_back(p.y)
    optical.push_back(p.z)
    optical.push_back(height)
    rotations.push_back(rotation.x)
    rotations.push_back(rotation.y)
    rotations.push_back(rotation.z)
    rotations.push_back(rotation.w)

func local_tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, shade: Color, uv: Vector2) -> void:
    var n := (b - a).cross(c - a)
    if n.length_squared() < 1e-13:
        return
    n = (frame * n).normalized()
    if n.dot(frame * outward) < 0:
        n = -n
        local_vertex(a, n, shade, uv)
        local_vertex(b, n, shade, uv)
        local_vertex(c, n, shade, uv)
    else:
        local_vertex(a, n, shade, uv)
        local_vertex(c, n, shade, uv)
        local_vertex(b, n, shade, uv)

# Closed shells share winding even when many crystals are batched.
# Sum signed tetrahedra first so internal faces cancel.
func volume() -> float:
    var six := 0.0
    for i in range(0,positions.size(),3):
        six += positions[i].dot(positions[i+1].cross(positions[i+2]))
    return absf(six)/6.0

func set_mass(root: Node3D, rock: RefCounted, factor: float, density: float) -> void:
    # All batches are authored in root space. Coatings affect the outer
    # dimensions but contribute no bulk to either volume.
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    # Use the same calibrated volumes and densities as the card, but
    # keep model mass independent of the framing scale.
    var host: float = rock.volume()*1.47
    var mineral := volume()*factor
    root.set_meta("mass",{rock = host, min = mineral, span = bounds.get_longest_axis_size(),
            units = host*2.7 + mineral*density})

func finish(parent: Node3D, label: String, mat: Material, tag := "") -> void:
    if positions.is_empty():
        return
    # Optional CPU survey for a composite specimen with several builders.
    if tag=="crystal" and parent.has_meta("survey_crystals"):
        parent.get_meta("survey_crystals").append(positions)
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = positions
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_COLOR] = tints
    data[Mesh.ARRAY_TEX_UV] = coords
    if not film.is_empty(): data[Mesh.ARRAY_TEX_UV2] = film
    var fmt := 0
    if not optical.is_empty():
        data[Mesh.ARRAY_CUSTOM0] = optical
        data[Mesh.ARRAY_CUSTOM1] = rotations
        fmt = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
        fmt |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, fmt)
    mesh.surface_set_material(0, mat)
    var instance := MeshInstance3D.new()
    instance.name = label
    instance.mesh = mesh
    match tag:
        "base": instance.set_meta("base",true)
        "crystal": instance.set_meta("crystal",true)
        "": pass
        _: instance.set_meta("gene",tag)
    parent.add_child(instance)

# Show the named variety even if the viewer limits a busy card to five
# chips. Reorder the display copy only, after generation and valuation.
static func card_badges(badges: Dictionary, palette := "") -> Dictionary:
    if badges.size()<=5: return badges
    var display := {}
    for key in ["planet",palette]:
        if badges.has(key): display[key]=badges[key]
    display.merge(badges)
    return display
