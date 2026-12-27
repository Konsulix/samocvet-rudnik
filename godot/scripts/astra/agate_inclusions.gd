## Deposits and healed cavities in the last, more transparent chalcedony.
## All dimensions are measured in the section, before seating the stone.
extends RefCounted

const Section := preload("res://scripts/astra/agate_section.gd")
const Body := preload("res://scripts/astra/agate_body.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")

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
