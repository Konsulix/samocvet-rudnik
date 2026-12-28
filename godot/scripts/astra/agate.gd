## Svalbard agate. All geometry and lookup data belong to this specimen.
extends RefCounted

const TITLE := "Svalbard Agate"
const Section := preload("res://scripts/astra/agate_section.gd")
const Body := preload("res://scripts/astra/agate_body.gd")
const Bands := preload("res://scripts/astra/agate_bands.gd")
const Quartz := preload("res://scripts/astra/agate_quartz.gd")
const Frost := preload("res://scripts/astra/agate_frost.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const Sites := preload("res://scripts/astra/agate_sites.gd")
const Inclusions := preload("res://scripts/astra/agate_inclusions.gd")
const MIST := preload("res://assets/astra/agate_mist.png")
const STONE := preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg")
const BUMP := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const ROCKS := ["Basalt", "Tuff", "Scoria"]
static var silica := load("res://shaders/astra/agate.gdshader") as Shader

static func traits(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x47ac2829
    var u := rng.randf()
    var i := 0 if u < 0.28 else (1 if u < 0.49 else (2 if u < 0.67 else (3 if u < 0.82 else 4)))
    i = Atypical.choose(u, 0.579, 0.063, [Section.FORMS.find("vent")], i)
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
    var woven := shape == "rift" and episode < 0.132
    var winter := shape in ["spire", "bastion"] and episode < 0.052
    var water := (shape == "shelf" and episode < 0.70
            or shape in ["spire", "bastion"] and episode >= 0.12 and episode < 0.27)
    var eyes := shape not in ["shelf", "vent"] and episode >= 0.82
    if shape == "bastion" and episode >= 0.27 and episode < 0.70 and hollow > 1.0:
        shape = "crown"
        layers = 4
    if woven or winter or shape == "vent":
        hollow = 1.4
        layers = 3
    elif water or eyes:
        hollow = 1.4
        layers = rng.randi_range(4, 5)
    elif (shape == "rift" and episode < 0.28
            or shape in ["spire", "bastion"] and episode < 0.12):
        # The share released by the two impossible finds seals normally.
        hollow = 1.4
    var chips := {}
    var loose := (shape not in ["crown", "vent"] and hollow > 1.0
            and not woven and not winter and Floater.occurs(seed_v, 0.114))
    if shape == "vent":
        chips[Atypical.KEY] = Atypical.LABEL
    if loose:
        chips["floater"] = "Floater"
    if woven:
        chips["agate_braid"] = "Time braid"
    if winter:
        chips["agate_frost"] = "Living frost"
    if shape == "crown":
        chips["agate_crown"] = "Botryoidal"
    if hollow < 1.0:
        chips["agate_cave"] = "Quartz cave"
    elif not eyes and not water and not woven and not winter and shape not in ["vent", "crown"]:
        Inclusions.draw(seed_v, chips)
    if iron:
        chips["zoned"] = "Zoned"
    if palette in [1, 2]:
        chips[Bands.KEYS[palette]] = Bands.PALETTE_NAMES[palette]
    var area := 0.0 if winter or woven else Inclusions.film(seed_v, chips)
    if not loose and not winter and not woven and chips.size() < 5:
        rng.seed = seed_v ^ 0x1918ca
        if rng.randf() < 0.127 and _matrix(seed_v, false).kind == "wide":
            chips["sprout"] = "Living druse"
    return {shape=shape, palette=palette, rock=rock, hollow=hollow, iron=iron, loose=loose,
            layers=layers, chips=chips, phase=phase, woven=woven, winter=winter, water=water, eyes=eyes, film=area}

static func genes(seed_v: int) -> Dictionary:
    return traits(seed_v).chips

static func _matrix(seed_v: int, loose: bool) -> Dictionary:
    if loose:
        return {kind="none", open=0.0}
    # Fraction of the projected lava bed outside the mineral shadows.
    return RockShare.roll(seed_v ^ 0x77ed32a9, Vector3(0.61, 0.67, 0.69))

static func rock_share(seed_v: int) -> Dictionary:
    return _matrix(seed_v, traits(seed_v).loose)

static func _horizon(plan: Dictionary, body: Body) -> float:
    if body.s.crown: return 0.41
    if plan.chips.has("enhydro"): return 0.50 * body.s.depth
    if plan.chips.has("inkspots"): return 0.43 * body.s.depth
    if plan.winter: return 0.384 * body.s.depth
    return minf(0.87 * body.s.depth, body.cavity)

static func material(plan: Dictionary, body: Body, bands: Bands) -> ShaderMaterial:
    var section := body.s
    var mat := ShaderMaterial.new()
    mat.shader = silica
    mat.set_shader_parameter("frame_basis", section.basis)
    mat.set_shader_parameter("field", body.field)
    mat.set_shader_parameter("grain", MIST)
    mat.set_shader_parameter("lava", STONE)
    mat.set_shader_parameter("lava_bump", BUMP)
    mat.set_shader_parameter("years", bands.log_map)
    mat.set_shader_parameter("core", bands.core)
    mat.set_shader_parameter("uv_scale", section.texture_scale)
    mat.set_shader_parameter("rock", plan.rock)
    mat.set_shader_parameter("loose", plan.loose)
    mat.set_shader_parameter("wear", body.polish)
    mat.set_shader_parameter("phase", plan.phase)
    mat.set_shader_parameter("depth", section.depth)
    mat.set_shader_parameter("vug", body.cavity)
    mat.set_shader_parameter("horizon", _horizon(plan, body))
    if plan.chips.has("inkspots") or plan.chips.has("enhydro"):
        mat.set_shader_parameter("pool_hue", Color(Bands.RAMPS[plan.palette][3]))
    return mat

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    if LifeSurvey.prefetch.is_valid():
        LifeSurvey.prefetch.call(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    var plan := traits(seed_v)
    var section := Section.new(seed_v, plan.shape, plan.woven)
    var integ := clampi(int(opts.get("integ", 100)), 0, 100)
    var share := _matrix(seed_v, plan.loose)
    var body := Body.new(seed_v, section, plan.hollow, integ, share.kind)
    var bands := Bands.new(seed_v, plan.palette, plan.iron, plan.layers)
    var mat := material(plan, body, bands)
    var horizon := _horizon(plan, body)
    body.add(root, mat)
    var grown := {}
    if plan.film > 0.0:
        grown["irid"] = [Inclusions.coat(root, seed_v, body, mat, plan.film)]
    for key in ["inkspots", "enhydro"]:
        if plan.chips.has(key):
            grown[key] = [Inclusions.bind(root, seed_v, body, mat, key == "enhydro")]
    if plan.shape == "vent":
        var lip := section.mouth + section.offset - Vector2(0.0, section.throat_size.y)
        grown[Atypical.KEY] = [_sample(body, 0.091, lip)]
    if plan.loose:
        Floater.publish(root)
        grown["floater"] = [_sample(body, 0.06, Vector2(-0.51, 0.51))]
    if section.crown:
        section.crown.bind(mat, plan.palette)
        grown["agate_crown"] = [body.target(Section.index(section.crown.focus))]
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
    if plan.water:
        _levels(seed_v, body, mat)
    if plan.eyes:
        _tubes(seed_v, body, mat)
    var quartz_volume := 0.0
    var quartz_faces := PackedVector3Array()
    if plan.hollow < 1.0:
        var quartz := Quartz.new(seed_v, body)
        quartz.add(root, plan.phase, Color(Bands.RAMPS[plan.palette][3]))
        grown["agate_cave"] = [quartz.mark]
        quartz_volume = quartz.volume
        quartz_faces = quartz.faces
        body.bounds = body.bounds.merge(quartz.bounds)
    var span := body.bounds.get_longest_axis_size()
    root.set_meta("mass", {rock=body.rock_volume * 1.47, min=body.silica_volume * 2.60 + quartz_volume * 2.65,
            units=body.silica_volume + quartz_volume, span=span})
    LifeSurvey.publish(root, body.silica_faces, [body.rock_faces, quartz_faces])
    if not plan.loose:
        Sites.publish(root, body, quartz_faces)
    if plan.chips.has("sprout"):
        var hue := Color(Bands.RAMPS[plan.palette][3])
        var make := Quartz.bud.bind(plan.phase, hue, bands.log_map)
        var anchor := Sprout.grow(root, seed_v, make, span*0.047, hue)
        if not anchor.is_empty():
            grown["sprout"] = [anchor]
            Sites.guard_buds(root)
    if plan.iron:
        mat.set_shader_parameter("carnelian", Vector2(bands.iron_middle, 1.0 / bands.iron_width))
        grown["zoned"] = [_sample(body, horizon * bands.iron_middle, Vector2(-0.25, 0.38))]
    if plan.palette in [1, 2]:
        var cool := 0.71 if absf(bands.iron_middle - 0.71) > 0.19 else 0.26
        grown[Bands.KEYS[plan.palette]] = [_sample(body, horizon * cool, Vector2(0.41, -0.19))]
    root.set_meta("astra_genes", plan.chips)
    root.set_meta("grown", grown)
    root.set_meta("face", true)
    root.set_meta("face_at", 0.0)
    root.set_meta("sway", 0.48)
    root.set_meta("glow", Color(Bands.GLOW[plan.palette]))
    root.set_meta("composition", plan.shape)
    root.set_meta("palette", Bands.KEYS[plan.palette])
    root.set_meta("rock_share", share)
    root.set_meta("astra_palette", Bands.PALETTE_NAMES[plan.palette])
    root.set_meta("rock_mineral", "" if plan.loose else ROCKS[plan.rock])
    return root

static func _levels(seed_v: int, body: Body, mat: ShaderMaterial) -> void:
    # Find the floor in the orientation the rock had when it filled.
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x37a3941
    var s := body.s
    var axis := Vector2.DOWN.rotated(-s.turn + rng.randf_range(-0.15, 0.15))
    var low := 2.0
    var high := -2.0
    for k in Section.COUNT:
        if s.age[k] < s.depth * 0.17 or body.ids[k] < 0:
            continue
        var h := Section.point(k).dot(axis)
        low = minf(low, h)
        high = maxf(high, h)
    var span := (high - low) * rng.randf_range(0.39, 0.55)
    mat.set_shader_parameter("levels", Vector4(axis.x, axis.y, low, span))

static func _tubes(seed_v: int, body: Body, mat: ShaderMaterial) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x858ef4
    var s := body.s
    var at := Section.point(s.peak)
    if s.form != "twins":
        at = at.lerp(s.offset, 0.57)
    var radius := 0.32 * s.depth + 0.028
    var aim := Vector2.from_angle(rng.randf_range(0.0, TAU))
    var centres := PackedVector2Array()
    # Successive mouths favour the region of the first one, without
    # collapsing together or straddling a freshly broken edge.
    for j in 3:
        var best := INF
        var chosen := s.peak
        var spot := at + aim * radius * (0.63 if j == 0 else (1.43 if j == 1 else 1.71))
        var rad := radius * (1.0 if j == 0 else (0.68 if j == 1 else 0.46))
        for k in Section.COUNT:
            if s.age[k] < s.depth * 0.41 or body.ids[k] < 0 or body.top[k] < 0.075:
                continue
            var p := Section.point(k)
            var score := p.distance_to(spot) - 0.58 * s.age[k] + 2.51 * maxf(0.0, 1.33 * rad - body.edge[k])
            for other in centres:
                score += 1.43 * maxf(0.0, radius + rad * 0.62 - p.distance_to(other))
            if score < best:
                best = score
                chosen = k
        var mouth := Section.point(chosen)
        centres.append(mouth)
        mat.set_shader_parameter("pipe_" + str(j), Vector3(mouth.x, mouth.y, 1.0 / rad))
        aim = aim.rotated(rng.randf_range(1.43, 2.84))
    mat.set_shader_parameter("bore", aim * rng.randf_range(0.18, 0.42))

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
