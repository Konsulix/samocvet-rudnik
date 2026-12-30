## A mineralogical log. Each sample stores the scattering colour and
## extinction of one stage of growth. Positions in the log are not UVs.
extends RefCounted

const LEN := 1024
const PALETTE_NAMES := ["Blue ice", "Soundings", "Polar dusk", "Sea smoke"]
const KEYS := ["blue_ice", "soundings", "polar_dusk", "sea_smoke"]
const GLOW := ["365d86", "286b73", "514c79", "526275"]
const RAMPS := [
    ["0a142d", "122948", "285989", "6eafcb", "badceb", "fff8ed"],
    ["031320", "073643", "146266", "60ada3", "b7dacf", "fbf2df"],
    ["100d23", "242241", "443b69", "887da6", "cfc3d6", "fff6ed"],
    ["111321", "1f2c39", "405667", "7c9daa", "c4cbd0", "fff6e8"],
    ["2e161b", "602220", "963821", "c4642e", "e9ad67", "ffe7c6"]
]

var rng := RandomNumberGenerator.new()
var log_map: ImageTexture
var core: Color
var milkiness: float
var iron_middle := 0.0
var iron_width := 0.0

func _init(seed_v: int, palette: int, iron: bool, n: int) -> void:
    # Fluids change between episodes. Keep a dark interruption even in
    # heavily clouded specimens, and preserve the colour of the last fill.
    rng.seed = seed_v ^ 0x7f613020
    milkiness = 0.62 * pow(rng.randf(), 2.64)
    var gap := rng.randi_range(0, n - 1)
    var amber := rng.randf()
    core = _sample(palette, minf(0.82, rng.randf_range(0.16, 0.69) + 0.33 * milkiness))
    core.a = rng.randf_range(0.08, 0.96)
    rng.seed = seed_v ^ 0x632ecf8
    var flux := PackedFloat32Array([0.0])
    var total := 0.0
    for i in n:
        total += rng.randf_range(0.50, 1.91)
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
        var dark := rng.randf_range(0.02, 0.29)
        var milk := rng.randf_range(0.37, 0.74)
        var lace := rng.randi_range(2, 8)
        var stop := rng.randf_range(0.43, 0.75)
        var stripe := rng.randf_range(0.046, 0.148)
        var clear := rng.randf_range(0.065, 0.29)
        var haze := rng.randf_range(0.21, 0.59)
        var fog := rng.randf_range(0.46, 0.94)
        var fold := rng.randf_range(0.49, 2.2)
        var reverse := rng.randf() < 0.37
        var quiet := rng.randf() < 0.28
        if i == n - 1:
            reverse = false
        if i == white:
            fog = 0.99
            stripe = 0.178
            quiet = false
        if ochre == i:
            iron_middle = flux[i] + width * 0.47
            iron_width = width
            milk = 0.74
            dark = 0.15
            quiet = false
        for j in range(roundi(flux[i] * LEN), roundi(flux[i + 1] * LEN)):
            var t := (float(j) / LEN - flux[i]) / width
            if reverse:
                t = 1.0 - t
            var wave := TAU * (lace * t + 0.17 * sin(7.0 * t))
            var f := pow(clampf(0.5 + 0.5 * cos(wave), 0.0, 1.0), 3.0)
            var silk := pow(0.5 + 0.5 * cos(2.84 * wave + sin(t * 41.0)), 4.0)
            var throb := pow(smoothstep(0.04, stop, t), fold)
            var c := lerpf(dark, milk, 0.79 * throb)
            c += (0.148 * f + 0.077 * silk) * throb
            c -= 0.216 * smoothstep(stop, 0.81, t)
            var a := lerpf(clear, haze, throb) + 0.25 * f * throb
            var cap := smoothstep(0.91 - stripe, 0.94 - stripe, t) * (1.0 - smoothstep(0.9, 0.932, t))
            if quiet:
                cap *= 0.27
            c = lerpf(c, fog + 0.065 * f - 0.091 * silk, cap)
            a = lerpf(a, 0.94, cap)
            if t > 0.953 and t < 0.976 and not quiet:
                c = minf(0.99, fog + 0.14)
                a = 0.92
            var tab := 4 if i == ochre else palette
            if tab == 4:
                c = 0.79 * c + 0.077 + 0.11 * amber
            else:
                var veil := milkiness * (1.0 if i != gap else 0.14)
                c += veil * maxf(0.0, 0.92 - c) * (0.78 + 0.26 * throb)
                a += 0.42 * veil * maxf(0.0, 0.79 - a)
            var value := _sample(tab, c)
            if tab == 4:
                value.g *= 0.83 + 0.33 * amber
                value.b *= 0.94 + 0.32 * amber
            value.a = a
            image.set_pixel(j, 0, value)
    image.generate_mipmaps()
    log_map = ImageTexture.create_from_image(image)

static func _sample(tab: int, t: float) -> Color:
    t = clampf(t * 5.0, 0.0, 4.999)
    var low := floori(t)
    return Color(RAMPS[tab][low]).lerp(Color(RAMPS[tab][low + 1]), t - low)
