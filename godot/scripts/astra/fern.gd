## Fossil Fern. No scene tree access, GPU readback or per-frame work.
extends RefCounted

const TITLE := "Fossil Fern"

const Bedding = preload("res://scripts/astra/fern_bedding.gd")
const Strata = preload("res://scripts/astra/fern_strata.gd")
const Frond = preload("res://scripts/astra/fern_frond.gd")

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
    ["486275", "abc4bf", "ffebc9", "8e564a", "fff6da", 0.55],
    ["7a2c20", "ec7440", "ffce7f", "306357", "ffde93", 0.64],
]

const BADGES := [
    ["fern_pyrite", "Pyrite"],
    ["fern_carbon", "Carbon film"],
    ["fern_mica", "White mica"],
    ["fern_copper", "Copper"],
]

static func build(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = "Fern"
    var dice := RandomNumberGenerator.new()
    dice.seed = seed_v ^ 0x67BF371DE55
    var style := dice.randi_range(0, 3)
    var host := [0, 1, 2, 0][style] as int
    var rock_rng := RandomNumberGenerator.new()
    rock_rng.seed = dice.randi()
    var botany := RandomNumberGenerator.new()
    botany.seed = dice.randi()
    var bed := Bedding.new(rock_rng)
    var plant := Frond.new(bed, botany)
    plant.plume()
    bed.bake()
    var strata := Strata.new(bed, rock_rng)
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
    matrix.set_shader_parameter("rind", Color(HOSTS[host][1]))
    matrix.set_shader_parameter("seam", Color(HOSTS[host][2]))
    var angle := dice.randf() * TAU
    matrix.set_shader_parameter("angle", angle)
    matrix.set_shader_parameter("wear", dice.randf_range(0.61, 1.0))
    strata.rock.attach(root, "Split", matrix)
    var press := ShaderMaterial.new()
    press.shader = load("res://shaders/astra/fern_cast.gdshader") as Shader
    press.set_shader_parameter("film", load("res://assets/astra/fern_film.png"))
    press.set_shader_parameter("silt", silt)
    press.set_shader_parameter("shift", shift)
    press.set_shader_parameter("angle", angle)
    var palette: Array = MINERALS[style]
    press.set_shader_parameter("deep", Color(palette[0]))
    press.set_shader_parameter("field", Color(palette[1]))
    press.set_shader_parameter("light", Color(palette[2]))
    press.set_shader_parameter("oxide", Color(palette[3]))
    press.set_shader_parameter("vein", Color(palette[4]))
    press.set_shader_parameter("metal", palette[5])
    press.set_shader_parameter("loss", dice.randf_range(0.49, 1.2))
    plant.cast.attach(root, "Frond", press)
    var habit := "fern_plume"
    var mineral: String = BADGES[style][0]
    root.set_meta("astra_genes", {habit: "Plume", mineral: BADGES[style][1]})
    root.set_meta("grown", {habit: [[plant.pins.habit, Vector3.BACK]], mineral: [[plant.pins.mineral, Vector3.BACK]]})
    root.set_meta("glow", Color(HOSTS[host][3]))
    return root
