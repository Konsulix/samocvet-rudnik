## Secondary quartz on the exposed interior. Each root is a barycentric
## sample of an actual triangle of the host, including the steep side walls.
extends RefCounted

const Section := preload("res://scripts/astra/agate_section.gd")
const Body := preload("res://scripts/astra/agate_body.gd")
const MIST := preload("res://assets/astra/agate_mist.png")
const N := Section.N
const CAP := 2048
static var glass := load("res://shaders/astra/agate_quartz.gdshader") as Shader

var points := PackedVector3Array()
var local_xy := PackedVector2Array()
var local_z := PackedVector2Array()
var frames := PackedFloat32Array()
var tones := PackedColorArray()
var indices := PackedInt32Array()
var ring := PackedVector2Array()
var template := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var count := 0
var mark := []
var best := -INF
var focus: Vector2
var field_radius: float
var width: float
var bright: float
var frame: Basis
var bounds: AABB
var volume := 0.0
var faces := PackedVector3Array()

func _init(seed_v: int, body: Body, external_sites := false) -> void:
    rng.seed = seed_v ^ 0x2509ec07
    for i in 6:
        ring.append(Vector2.from_angle((i - 0.5) * TAU / 6.0))
        var j := (i + 1) % 6
        template.append_array(PackedInt32Array([i, i+6, j, j, i+6, j+6, i+6, 12, j+6]))
        if i >= 1 and i < 5:
            template.append_array(PackedInt32Array([0, i, i+1]))
    if external_sites: return
    if not body:
        return
    frame = body.s.basis
    var centre := Section.point(body.s.peak)
    field_radius = body.s.depth - body.cavity
    focus = centre + Vector2.from_angle(rng.randf_range(0.0, TAU)) * field_radius * 0.79
    width = clampf(0.011 + field_radius * 0.034, 0.015, 0.024) * rng.randf_range(0.90, 1.19)
    bright = rng.randf_range(0.48, 0.93)
    _elders(body, centre)
    # Traverse in a permutation so a very large druse cannot exhaust the
    # allowance at one end. The densest scattering sits below the rim.
    var cursor := body.s.peak
    for step in Section.COUNT:
        var k := cursor
        cursor = (cursor + 193) % Section.COUNT
        if body.s.age[k] < body.cavity - 0.002 or body.ids[k] < 0:
            continue
        if body.ids[k+1] < 0 or body.ids[k+N] < 0 or body.ids[k+N+1] < 0:
            continue
        var near := Section.point(k).distance_to(focus)
        var big := 1.0 - smoothstep(0.0, field_radius * 0.99, near)
        var depth := clampf((body.s.age[k] - body.cavity) / field_radius, 0.0, 1.0)
        var size := width * (0.81 + big * 0.48 - 0.27 * depth)
        var skylight := smoothstep(-0.22, 0.20, body.top[k])
        var light := clampf(0.29 + 0.62 * skylight + 0.14 * big - 0.15 * depth, 0.0, 1.0)
        _sprout(body, k, k + N, k + 1, size, big, light)
        _sprout(body, k + 1, k + N, k + N + 1, size, big, light)
        if count >= CAP:
            break
    if mark.is_empty():
        mark = body.target(body.s.peak)

func _elders(body: Body, centre: Vector2) -> void:
    # A short run of longer points grew first. Locate the actual opening,
    # since a folded band can push the nearest usable wall quite far back.
    var closest := INF
    var first := body.s.peak
    for i in Section.COUNT:
        if body.ids[i] < 0 or body.s.age[i] < body.cavity:
            continue
        var score := Section.point(i).distance_to(focus) + absf(body.top[i] - 0.083) * 0.87
        if score < closest:
            closest = score
            first = i
    var anchor := Section.point(first)
    var inward := (centre - anchor).normalized()
    if inward.length_squared() < 0.6:
        inward = Vector2.UP
    var across := inward.orthogonal()
    var scale := minf(0.29, maxf(0.11, centre.distance_to(anchor) * 0.7 + 0.3 * field_radius))
    var lead := scale * rng.randf_range(0.166, 0.237)
    var count_side := rng.randi_range(1, 3)
    var slant := rng.randf_range(-0.32, 0.32)
    for j in range(-count_side, count_side + 1):
        var at := anchor + across * (j * lead * 1.37) + inward * rng.randf_range(-0.015, 0.021)
        var k := Section.index(at)
        if body.ids[k] < 0 or body.s.age[k] < body.cavity - 0.021 or body.top[k] < -0.02:
            k = first
        var root := body.verts[body.ids[k]]
        var v := inward + across * (slant + 0.26 * j + rng.randf_range(-0.17, 0.17))
        var axis := (frame * Vector3(v.x, v.y, rng.randf_range(0.36, 0.78))).normalized()
        var n := body.normals[body.ids[k]]
        if n.dot(axis) < 0.32:
            axis = (axis + 0.91 * n).normalized()
        var r := lead if j == 0 else lead * rng.randf_range(0.53, 0.93)
        var stem := rng.randf_range(2.42, 3.62)
        var cap := rng.randf_range(0.97, 1.39)
        var length := (stem + cap) * r
        if length > best:
            best = length
            mark = [root + axis * length, axis]
        _crystal(root, axis, r, stem, cap, 1.0)

func _sprout(body: Body, a: int, b: int, c: int, size: float, big: float, light: float) -> void:
    var p := body.verts[body.ids[a]]
    var u := body.verts[body.ids[b]] - p
    var v := body.verts[body.ids[c]] - p
    var n := v.cross(u)
    var area := n.length() * 0.5
    var coverage := (1.22 - light * 0.41 + big * 0.21) * area
    var number := mini(4, floori(coverage / (PI * size * size) + rng.randf()))
    if number == 0:
        return
    n = n.normalized()
    var up := frame.z
    for i in number:
        if count >= CAP:
            return
        var ju := rng.randf()
        var jv := rng.randf()
        if ju + jv > 1.0:
            ju = 1.0 - ju
            jv = 1.0 - jv
        var root := p + u * ju + v * jv
        var jitter := Vector3(rng.randf_range(-0.49, 0.49), rng.randf_range(-0.49, 0.49), rng.randf_range(-0.32, 0.32))
        var dir := (n + up * (0.26 + 0.51 * big) + jitter).normalized()
        var r := size * rng.randf_range(0.58, 1.47)
        var stem := rng.randf_range(0.10, 0.85) + big * rng.randf_range(0.09, 2.01)
        if rng.randf() < 0.086:
            stem += 0.69
            r *= 1.18
        var cap := rng.randf_range(0.74, 1.27)
        var height := (stem + cap) * r
        var score := height * (0.63 + dir.z * 0.37) * (0.54 + light * 0.46)
        if score > best:
            best = score
            mark = [root + dir * height, dir]
        _crystal(root, dir, r, stem, cap, light)

func _crystal(root: Vector3, axis: Vector3, r: float, stem: float, cap: float, light: float) -> void:
    var x := axis.cross(Vector3.UP if absf(axis.y) < 0.86 else Vector3.RIGHT).normalized()
    x = x.rotated(axis, rng.randf_range(0.0, TAU))
    var y := axis.cross(x)
    var q := Basis(x, y, axis).get_rotation_quaternion()
    var shade := clampf(light * rng.randf_range(0.74, 1.14), 0.0, 1.0)
    var tint := Color(cap / 1.5, shade, clampf(10.0 * r, 0.0, 1.0), rng.randf())
    var first := points.size()
    var foot := root - axis * (0.84 * r)
    var base := stem + 0.84
    # Regular hexagonal prism and its pyramidal termination.
    volume += 2.59807621135 * r * r * r * (base + cap / 3.0)
    for j in 13:
        var corner := ring[j % 6] if j < 12 else Vector2.ZERO
        var z := 0.0 if j < 6 else (base if j < 12 else base + cap)
        points.append(foot + r * (x * corner.x + y * corner.y + axis * z))
        local_xy.append(corner)
        local_z.append(Vector2(z, base))
        tones.append(tint)
        frames.append(q.x)
        frames.append(q.y)
        frames.append(q.z)
        frames.append(q.w)
    for j in template:
        indices.append(first + j)
        faces.append(points[first + j])
    count += 1

func _stone(phase: float, surrounding: Color) -> MeshInstance3D:
    var mat := ShaderMaterial.new()
    mat.shader = glass
    mat.set_shader_parameter("grain", MIST)
    mat.set_shader_parameter("light_admit", bright)
    mat.set_shader_parameter("phase", phase)
    mat.set_shader_parameter("surrounding", surrounding)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_TEX_UV] = local_xy
    arrays[Mesh.ARRAY_TEX_UV2] = local_z
    arrays[Mesh.ARRAY_COLOR] = tones
    arrays[Mesh.ARRAY_CUSTOM0] = frames
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [],
            {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
    mesh.surface_set_material(0, mat)
    bounds = mesh.get_aabb()
    var stone := MeshInstance3D.new()
    stone.name = "Quartz"
    stone.set_meta("crystal", true)
    stone.mesh = mesh
    return stone

func add(root: Node3D, phase: float, surrounding: Color) -> void:
    if not points.is_empty():
        var stone := _stone(phase, surrounding)
        if root.has_meta("survey_crystals"): stone.set_meta("crystal",true)
        root.add_child(stone)

# The living druse repeats the last quartz generation in the open air.
# Several smaller points share part of the elder's foot. Each keeps its
# own cut, refracted chord and record of the host's older deposits.
static func bud(root: Node3D, stream: RandomNumberGenerator, r: float, length: float,
        phase: float, surrounding: Color, years: ImageTexture) -> MeshInstance3D:
    var cluster := new(stream.randi(), null)
    cluster.bright = 0.77
    var radius := 0.73*r
    var cap := stream.randf_range(1.11, 1.38)
    cluster._crystal(Vector3.UP*radius*0.84, Vector3.UP, radius,
            length*0.87/radius - cap - 0.84, cap, 1.0)
    var angle := stream.randf()*TAU
    for i in stream.randi_range(3, 5):
        angle += stream.randf_range(1.28, 2.45)
        var side := Vector3(cos(angle), 0.0, sin(angle))
        var rad := r*stream.randf_range(0.23, 0.42)
        var at := side*radius*0.62 + Vector3.UP*r*stream.randf_range(0.48, 1.58)
        var n := (Vector3.UP + side*stream.randf_range(0.11, 0.27)).normalized()
        cluster._crystal(at, n, rad, stream.randf_range(2.21, 4.25), 1.08, 0.89)
    var bud_mesh: MeshInstance3D = cluster._stone(phase, surrounding)
    bud_mesh.name = "Sprig"
    bud_mesh.remove_meta("crystal")
    bud_mesh.material_override = bud_mesh.mesh.surface_get_material(0)
    bud_mesh.material_override.set_shader_parameter("bud_years", years)
    bud_mesh.set_meta("sprout_faces", cluster.faces)
    root.add_child(bud_mesh, true)
    return bud_mesh
