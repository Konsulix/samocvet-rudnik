## Fossil Fern. No scene tree access, GPU readback or per-frame work.
extends RefCounted

const TITLE := "Fossil Fern"

const Bedding = preload("res://scripts/astra/skull_fern_bedding.gd")
const Frond = preload("res://scripts/astra/skull_fern_frond.gd")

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

static func film(style: int, host: int, shift: Vector2, angle: float, silt: Texture2D) -> ShaderMaterial:
    var press := ShaderMaterial.new()
    press.shader = load("res://shaders/astra/skull_fern_cast.gdshader") as Shader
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
    return press
