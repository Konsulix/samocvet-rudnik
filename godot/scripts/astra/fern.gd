## Fossil Fern. No scene tree access, GPU readback or per-frame work.
extends RefCounted

const TITLE := "Fossil Fern"

const Bedding = preload("res://scripts/astra/fern_bedding.gd")
const Strata = preload("res://scripts/astra/fern_strata.gd")
const Frond = preload("res://scripts/astra/fern_frond.gd")
const Nightwing = preload("res://scripts/astra/fern_nightwing.gd")
const Reprise = preload("res://scripts/astra/fern_reprise.gd")
const Guest = preload("res://scripts/astra/fern_guest.gd")

# Fresh split, old rind, healed seam, background tint.
const HOSTS := [
    ["293a40", "624732", "877359", "43838e"],
    ["a18a69", "6c4a34", "cfb691", "896141"],
    ["493237", "74432d", "94694c", "7c4554"],
]

# Low, mid, light, oxidation, vein, metal fraction.
const MINERALS := [
    ["79401a", "e9ad48", "ffe5a0", "754632", "fff0bc", 0.72],
    ["191922", "3e2e2a", "674538", "703e23", "d49651", 0.21],
    ["3a5164", "90adaf", "e1d3b6", "76483b", "f7e7c2", 0.54],
    ["7a2c20", "ec7440", "ffce7f", "306357", "ffde93", 0.64],
    ["1e3753", "2e9fa8", "afe5ac", "7a453d", "f7d888", 0.69],
]

const BADGES := [
    ["fern_pyrite", "Pyrite"],
    ["fern_carbon", "Carbon film"],
    ["fern_mica", "White mica"],
    ["fern_copper", "Copper"],
    ["fern_peacock", "Peacock ore"],
]

const HABITS := [
    ["fern_plume", "Plume"],
    ["fern_thicket", "Thicket"],
    ["fern_crozier", "Crozier"],
    ["fern_fans", "Maidenhair"],
    ["fern_nightwing", "Nightwing"],
    ["fern_reprise", "Reprise"],
]

## Separate rolls so changing the number of segments in a leaf does not
## re-roll the rock, its mineralogy, or the choice of a later associate.
static func plan(seed_v: int) -> Vector4i:
    var dice := RandomNumberGenerator.new()
    dice.seed = seed_v ^ 0x67BF371DE55
    var style := [30, 54, 72, 88].bsearch(dice.randi_range(1, 100))
    var habit := [31, 52, 70, 84, 93].bsearch(dice.randi_range(1, 100))
    var host := 0
    var from_outcrop := dice.randf()
    match style:
        0: host = 2 if from_outcrop < 0.22 else 0
        1: host = 1
        2: host = 2 if from_outcrop < 0.70 else 0
        3: host = 0
        4: host = 2
    var companion := 0
    if habit < 4:
        var roll := dice.randi_range(1, 100)
        if roll <= 18:
            companion = 1
        elif roll <= 39:
            companion = 2
    return Vector4i(habit, style, host, companion)

static func build(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = "Fern"
    var dice := RandomNumberGenerator.new()
    dice.seed = seed_v ^ 0xD5C2138B03
    var recipe := plan(seed_v)
    var growth := recipe.x
    var style := recipe.y
    var host := recipe.z
    var rock_rng := RandomNumberGenerator.new()
    rock_rng.seed = dice.randi()
    var botany := RandomNumberGenerator.new()
    botany.seed = dice.randi()
    var bed := Bedding.new(rock_rng)
    var plant: Frond
    match growth:
        4: plant = Nightwing.new(bed, botany)
        5: plant = Reprise.new(bed, botany)
        _: plant = Frond.new(bed, botany)
    match growth:
        0: plant.plume()
        1: plant.thicket()
        2: plant.fiddlehead()
        3: plant.maidenhair()
        4: (plant as Nightwing).grow()
        5: (plant as Reprise).grow()
    var guest: Guest
    if recipe.w:
        var guest_rng := RandomNumberGenerator.new()
        guest_rng.seed = seed_v ^ 0x4FF2CDC136
        guest = Guest.new(bed, guest_rng)
        if recipe.w == 1: guest.damselfly()
        else: guest.pocket()
    bed.bake()
    var strata := Strata.new(bed, rock_rng, host)
    strata.build()
    var shift := Vector2(dice.randf(), dice.randf())
    var silt := load("res://assets/astra/fern_silt.png") as Texture2D
    var matrix := ShaderMaterial.new()
    matrix.shader = load("res://shaders/astra/fern_split.gdshader") as Shader
    matrix.set_shader_parameter("silt", silt)
    matrix.set_shader_parameter("grit", load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    matrix.set_shader_parameter("negative", bed.contact)
    matrix.set_shader_parameter("frame", bed.frame)
    matrix.set_shader_parameter("shift", shift)
    matrix.set_shader_parameter("shale", Color(HOSTS[host][0]))
    matrix.set_shader_parameter("host", host)
    matrix.set_shader_parameter("rind", Color(HOSTS[host][1]))
    matrix.set_shader_parameter("seam", Color(HOSTS[host][2]))
    var angle := dice.randf() * TAU
    matrix.set_shader_parameter("angle", angle)
    matrix.set_shader_parameter("wear", dice.randf_range(0.61, 1.0))
    if recipe.w == 2:
        var direction := guest.towards * guest.size
        matrix.set_shader_parameter("pocket", Vector4(guest.site.x, guest.site.y, direction.x, direction.y))
    strata.rock.attach(root, "Split", matrix)
    var press := ShaderMaterial.new()
    press.shader = load("res://shaders/astra/fern_cast.gdshader") as Shader
    press.set_shader_parameter("film", load("res://assets/astra/fern_film.png"))
    press.set_shader_parameter("silt", silt)
    press.set_shader_parameter("ground", Color(HOSTS[host][0]))
    press.set_shader_parameter("shift", shift)
    press.set_shader_parameter("angle", angle)
    var palette: Array = MINERALS[style]
    press.set_shader_parameter("deep", Color(palette[0]))
    press.set_shader_parameter("field", Color(palette[1]))
    press.set_shader_parameter("light", Color(palette[2]))
    press.set_shader_parameter("oxide", Color(palette[3]))
    press.set_shader_parameter("vein", Color(palette[4]))
    press.set_shader_parameter("metal", palette[5])
    press.set_shader_parameter("iridescent", style == 4)
    if growth == 4:
        press.set_shader_parameter("winged", true)
        press.set_shader_parameter("ocelli", (plant as Nightwing).marks)
    press.set_shader_parameter("loss", dice.randf_range(0.49, 1.2))
    if growth == 5:
        var imprint := press.duplicate() as ShaderMaterial
        imprint.set_shader_parameter("mould", true)
        imprint.set_shader_parameter("negative", bed.contact)
        imprint.set_shader_parameter("frame", bed.frame)
        (plant as Reprise).negative.attach(root, "Counterpart", imprint)
        press.set_shader_parameter("rising", true)
        press.set_shader_parameter("bed_slope", bed.tilt)
    plant.cast.attach(root, "Frond", press)
    var habit: String = HABITS[growth][0]
    var mineral: String = BADGES[style][0]
    var genes := {habit: HABITS[growth][1], mineral: BADGES[style][1]}
    var normal := Vector3(-bed.tilt.x, -bed.tilt.y, 1.0).normalized()
    var grown := {habit: [[plant.pins.habit, normal]], mineral: [[plant.pins.mineral, normal]]}
    if guest:
        var find := ShaderMaterial.new()
        find.shader = load("res://shaders/astra/fern_guest.gdshader") as Shader
        find.set_shader_parameter("film", load("res://assets/astra/fern_film.png"))
        find.set_shader_parameter("shift", shift)
        find.set_shader_parameter("bed_slope", bed.tilt)
        find.set_shader_parameter("ground", Color(HOSTS[host][0]))
        find.set_shader_parameter("pale_rock", host == 1)
        find.set_shader_parameter("cool", style == 0 or style == 3)
        guest.relief.attach(root, "Guest", find)
        var companion := "fern_damsel" if recipe.w == 1 else "fern_cubes"
        genes[companion] = "Damselfly" if recipe.w == 1 else "Pyrite cubes"
        grown[companion] = [[guest.pin, normal]]
    root.set_meta("astra_genes", genes)
    root.set_meta("grown", grown)
    root.set_meta("glow", Color(HOSTS[host][3]))
    return root
