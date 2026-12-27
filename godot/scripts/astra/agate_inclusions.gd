## Deposits and healed cavities in the last, more transparent chalcedony.
## All dimensions are measured in the section, before seating the stone.
extends RefCounted

const Section := preload("res://scripts/astra/agate_section.gd")
const Body := preload("res://scripts/astra/agate_body.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")

static func film(sd: int, chips: Dictionary) -> float:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x1183ac
    if rng.randf() >= 0.126:
        return 0.0
    var deposit := Rainbow.new()
    deposit.area = 1.0 if rng.randf() < 0.037 else rng.randf_range(0.13, 0.46)
    chips["irid"] = deposit.label()
    return deposit.area

static func coat(root: Node3D, sd: int, body: Body, mat: ShaderMaterial, area: float) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x3981ac
    var axis := Vector2.from_angle(rng.randf_range(-PI, PI))
    var along := axis.orthogonal()
    var stretch := rng.randf_range(1.34, 2.45)
    var s := body.s
    var spot := Section.point(s.peak) + along * s.depth * 0.58
    var focus := s.peak
    var best := INF
    for k in Section.COUNT:
        if body.ids[k] < 0 or s.wall[k] < 0.043 or s.age[k] >= body.cavity:
            continue
        var cost := Section.point(k).distance_squared_to(spot) + 1.12*absf(s.age[k]-0.45*s.depth)
        if cost < best:
            best = cost
            focus = k
    # The cut has no facet fans. Fit the nominal ellipse to the requested
    # fraction of its actual surface before feathering the edge. Each
    # triangle distributes its area equally between its three corners.
    var origin := Section.point(focus)
    var histogram := PackedFloat32Array()
    histogram.resize(4096)
    var distance_bin := PackedInt32Array()
    distance_bin.resize(body.verts.size()>>1)
    distance_bin.fill(-1)
    for k in Section.COUNT:
        if body.ids[k] < 0 or s.wall[k] <= 0.0 or s.age[k] > body.cavity:
            continue
        var v := Section.point(k) - origin
        var delta := Vector2(v.dot(axis), v.dot(along)*stretch)
        distance_bin[body.ids[k]>>1] = mini(4095, int(delta.length()*512.0))
    var total := 0.0
    for j in range(0, body.indices.size(), 6):
        var a := body.verts[body.indices[j]]
        var b := body.verts[body.indices[j+1]]
        var c := body.verts[body.indices[j+2]]
        var weight := (b-a).cross(c-a).length()
        for i in 3:
            var bin := distance_bin[body.indices[j+i]>>1]
            if bin >= 0:
                histogram[bin] += weight
                total += weight
    var left := total*area
    var radius := 0.0
    for j in histogram.size():
        if histogram[j] > 0.0 and left <= histogram[j]:
            radius = (j + left/histogram[j])/512.0
            break
        left -= histogram[j]
    root.set_meta("irid_area", area)
    mat.set_shader_parameter("irid_area", area)
    mat.set_shader_parameter("film", Vector4(origin.x, origin.y, maxf(0.01,radius), stretch))
    mat.set_shader_parameter("film_axis", axis)
    return body.target(focus)

static func draw(sd: int, chips: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x537aa9
    var roll := rng.randf()
    if roll < 0.30:
        chips[Dendrite.KEY] = Dendrite.LABEL
    elif roll < 0.56:
        chips["enhydro"] = "Enhydro"

static func bind(root: Node3D, sd: int, body: Body, mat: ShaderMaterial, wet: bool) -> Array:
    # Place the inclusion in a surviving lobe. Measure the rock contact,
    # broken edges and front-to-back clearance separately from layer age.
    var s := body.s
    var centre := s.peak
    var space := 0.0
    var high := 0.0
    for k in Section.COUNT:
        if body.ids[k] < 0 or s.age[k] < 0.46*s.depth:
            continue
        var r := minf(body.edge[k], minf(s.wall[k], body.top[k]-body.base[k]))
        var score := r + s.age[k]*0.38
        if score > high:
            centre = k
            space = r
            high = score
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x2ceb47
    var p := Section.point(centre)
    var radius := clampf(0.92*space, 0.11, 0.61)
    if wet:
        radius *= 0.9
        var water := Enhydro.new()
        var origin := Vector3(p.x, p.y, body.top[centre] - 0.57*radius)
        var bounds: Array[Plane] = [Plane(Vector3.RIGHT, 1.0), Plane(Vector3.LEFT, 1.0),
                Plane(Vector3.UP, 0.96), Plane(Vector3.DOWN, 0.96), Plane(Vector3.BACK, 0.48),
                Plane(Vector3.FORWARD, minf(0.72, (origin.z-body.base[centre])/radius - 0.05))]
        water.name = "Water"
        water.transform = Transform3D(s.basis, s.basis*origin)
        water.shape(bounds, radius, rng.randf(), rng.randf(), s.direction, Basis.IDENTITY)
        # With one subsidiary lens the shader needs at most two
        # eight-plane clips in addition to the twelve host intervals.
        if water.satellites.size() > 1:
            water.satellites.resize(1)
        water.seal(mat)
        mat.set_shader_parameter("lake", Vector4(origin.x, origin.y, origin.z, radius))
        root.add_child(water)
        var at := origin + water.origin*radius
        return body.target(Section.index(Vector2(at.x, at.y)))
    var side := Vector2.from_angle(-s.turn + rng.randf_range(-0.49, 0.49))
    var tone := Dendrite.Tone
    var form := Dendrite.Habit
    Dendrite.bind(mat, sd, {
        tones=[tone.BLACK, tone.MANGANESE, tone.BLACK, tone.MANGANESE, tone.GOLD],
        habits=[form.PLUME, form.CORAL, form.WIRE, form.MOSS, form.PLUME],
        scale=Vector2(3.63, 0.97)})
    mat.set_shader_parameter("colony", Vector4(p.x, p.y, body.top[centre] - radius*0.34, radius*0.53))
    mat.set_shader_parameter("dendrite_axis", side)
    return body.target(centre)
