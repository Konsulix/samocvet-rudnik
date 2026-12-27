## Svalbard agate. All geometry and lookup data belong to this specimen.
extends RefCounted

const TITLE := "Svalbard Agate"
const Section := preload("res://scripts/astra/agate_section.gd")
const Body := preload("res://scripts/astra/agate_body.gd")
const Bands := preload("res://scripts/astra/agate_bands.gd")
const Quartz := preload("res://scripts/astra/agate_quartz.gd")
const Frost := preload("res://scripts/astra/agate_frost.gd")
const MIST := preload("res://assets/astra/agate_mist.png")
const STONE := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const BUMP := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const ROCKS := ["Basalt", "Tuff", "Scoria"]
static var silica := load("res://shaders/astra/agate.gdshader") as Shader

static func traits(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x47ac2829
    var u := rng.randf()
    var i := 0 if u < 0.28 else (1 if u < 0.49 else (2 if u < 0.67 else (3 if u < 0.82 else 4)))
    var shape: String = Section.FORMS[i]
    var tone := rng.randf()
    var palette := 0 if tone < 0.38 else (1 if tone < 0.65 else (2 if tone < 0.84 else 3))
    var rock := rng.randi_range(0, 2)
    var hollow := rng.randf_range(0.52, 0.70) if rng.randf() < 0.47 else 1.4
    var iron := rng.randf() < 0.27
    var layers := rng.randi_range(4, 6)
    if shape == "rift" or hollow < 1.0:
        layers -= 1
    var phase := rng.randf_range(0.0, 8.0)
    rng.seed = seed_v ^ 0x300ac691
    var episode := rng.randf()
    var woven := shape == "rift" and episode < 0.28
    var winter := shape in ["spire", "bastion"] and episode < 0.12
    if woven:
        hollow = 1.4
        layers = 3
    if winter:
        hollow = 1.4
        layers = 3
    var chips := {}
    if woven:
        chips["agate_braid"] = "Time braid"
    if winter:
        chips["agate_frost"] = "Living frost"
    if hollow < 1.0:
        chips["agate_cave"] = "Quartz cave"
    if iron:
        chips["agate_iron"] = "Carnelian"
    return {shape=shape, palette=palette, rock=rock, hollow=hollow, iron=iron,
            layers=layers, chips=chips, phase=phase, woven=woven, winter=winter}

static func genes(seed_v: int) -> Dictionary:
    return traits(seed_v).chips

static func build(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    var plan := traits(seed_v)
    var section := Section.new(seed_v, plan.shape, plan.woven)
    var body := Body.new(seed_v, section, plan.hollow)
    var bands := Bands.new(seed_v, plan.palette, plan.iron, plan.layers)
    var mat := ShaderMaterial.new()
    mat.shader = silica
    mat.set_shader_parameter("frame_basis", section.basis)
    mat.set_shader_parameter("field", body.field)
    mat.set_shader_parameter("grain", MIST)
    mat.set_shader_parameter("lava", STONE)
    mat.set_shader_parameter("lava_bump", BUMP)
    mat.set_shader_parameter("years", bands.log_map)
    mat.set_shader_parameter("uv_scale", section.texture_scale)
    mat.set_shader_parameter("rock", plan.rock)
    mat.set_shader_parameter("wear", body.polish)
    mat.set_shader_parameter("phase", plan.phase)
    mat.set_shader_parameter("depth", section.depth)
    mat.set_shader_parameter("vug", body.cavity)
    var horizon := minf(0.87 * section.depth, body.cavity)
    if plan.winter:
        horizon = 0.384 * section.depth
    mat.set_shader_parameter("horizon", horizon)
    body.add(root, mat)
    var grown := {}
    if plan.woven:
        var image := Image.create_from_data(Section.N, Section.N, false, Image.FORMAT_RGBAF, section.braid.to_byte_array())
        image.convert(Image.FORMAT_RGBAH)
        mat.set_shader_parameter("internal", ImageTexture.create_from_image(image))
        mat.set_shader_parameter("woven", true)
        grown["agate_braid"] = [body.target(section.crossing)]
    if plan.winter:
        var frost := Frost.new(seed_v, section)
        frost.bind(mat)
        grown["agate_frost"] = [body.target(frost.target)]
    if plan.hollow < 1.0:
        var quartz := Quartz.new(seed_v, body)
        quartz.add(root, plan.phase)
        grown["agate_cave"] = [quartz.mark]
    if plan.iron:
        grown["agate_iron"] = [_sample(body, horizon * bands.iron_middle, Vector2(-0.25, 0.38))]
    root.set_meta("astra_genes", plan.chips)
    root.set_meta("grown", grown)
    root.set_meta("face", true)
    root.set_meta("face_at", 0.0)
    root.set_meta("sway", 0.48)
    root.set_meta("glow", Color(Bands.GLOW[plan.palette]))
    root.set_meta("composition", plan.shape)
    root.set_meta("astra_palette", Bands.PALETTE_NAMES[plan.palette])
    root.set_meta("rock_mineral", ROCKS[plan.rock])
    return root

static func _sample(body: Body, age: float, point: Vector2) -> Array:
    var nearest := body.s.peak
    var best := INF
    for ix in Section.COUNT:
        if body.ids[ix] < 0 or body.s.wall[ix] < 0.0:
            continue
        var distance := absf(body.s.age[ix] - age) * 5.0 + Section.point(ix).distance_squared_to(point)
        if distance < best:
            nearest = ix
            best = distance
    return body.target(nearest)
