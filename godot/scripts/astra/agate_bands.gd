## A mineralogical log. Each sample stores the scattering colour and
## extinction of one stage of growth. Positions in the log are not UVs.
extends RefCounted

const LEN := 1024
const PALETTE_NAMES := ["Blue ice", "Soundings", "Polar dusk", "Sea smoke"]
const GLOW := ["365d86", "286b73", "514c79", "526275"]
const RAMPS := [
    ["101d3c", "164173", "4487b6", "90c4dd", "c6e4ee", "fffaf0"],
    ["071d2c", "094659", "247f89", "75c5be", "c3e4d8", "faf3e6"],
    ["150f2a", "323263", "666094", "9c99c5", "d7cde0", "fff6f1"],
    ["18202c", "293c50", "5a798e", "95b2bd", "d7dadb", "fff8e9"],
    ["2e1a21", "71372e", "af5130", "dc8751", "efc78c", "ffe7c6"]
]

var rng := RandomNumberGenerator.new()
var log_map: ImageTexture
var iron_middle := 0.0
var pearl := 0.0
var layers := 0

func _init(seed_v: int, palette: int, iron: bool, n: int) -> void:
    rng.seed = seed_v ^ 0x632ecf8
    layers = n
    var flux := PackedFloat32Array([0.0])
    var total := 0.0
    for i in n:
        total += rng.randf_range(0.52, 1.65)
        flux.append(total)
    for i in n + 1:
        flux[i] /= total
    var ochre := rng.randi_range(0, n - 2) if iron else -1
    var white := rng.randi_range(1, n - 1)
    if white == ochre:
        white = n - 1
    var image := Image.create_empty(LEN, 1, false, Image.FORMAT_RGBA8)
    for i in n:
        var width := flux[i + 1] - flux[i]
        var dark := rng.randf_range(0.01, 0.37)
        var milk := rng.randf_range(0.51, 0.91)
        var lace := rng.randi_range(2, 8)
        var stop := rng.randf_range(0.43, 0.75)
        var stripe := rng.randf_range(0.072, 0.156)
        var clear := rng.randf_range(0.10, 0.34)
        var haze := rng.randf_range(0.21, 0.59)
        if i == white:
            milk = 0.97
            stripe = 0.21
            pearl = flux[i] + width * 0.87
        if ochre == i:
            iron_middle = flux[i] + width * 0.47
        for j in range(roundi(flux[i] * LEN), roundi(flux[i + 1] * LEN)):
            var t := (float(j) / LEN - flux[i]) / width
            var f := pow(clampf(0.5 + 0.5 * cos(TAU * (lace * t + 0.15 * sin(7.0 * t))), 0.0, 1.0), 3.0)
            var throb := smoothstep(0.0, stop, t)
            var c := lerpf(dark, milk, 0.69 * throb)
            c += 0.14 * f * throb
            c -= 0.27 * smoothstep(stop, 0.82, t)
            var a := lerpf(clear, haze, throb) + 0.22 * f * throb
            var cap := smoothstep(0.92 - stripe, 0.94 - stripe, t) * (1.0 - smoothstep(0.918, 0.94, t))
            c = lerpf(c, maxf(0.83, milk) + 0.08 * f, cap)
            a = lerpf(a, 0.94, cap)
            if t > 0.96 and t < 0.987:
                c = 0.99
                a = 0.89
            var tab := 4 if i == ochre else palette
            if tab == 4:
                c = 0.69 * c + 0.13
            var value := _sample(tab, c)
            value.a = a
            image.set_pixel(j, 0, value)
    image.generate_mipmaps()
    log_map = ImageTexture.create_from_image(image)

static func _sample(tab: int, t: float) -> Color:
    t = clampf(t * 5.0, 0.0, 4.999)
    var low := floori(t)
    return Color(RAMPS[tab][low]).lerp(Color(RAMPS[tab][low + 1]), t - low)
