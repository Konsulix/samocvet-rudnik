## Botanical construction in the split plane. A cubic rachis carries pinnae,
## these in turn carry asymmetrical pinnules with their own ribs and teeth.
extends RefCounted

const Surface = preload("res://scripts/astra/fern_surface.gd")
const Bedding = preload("res://scripts/astra/fern_bedding.gd")
const BLADE := 0
const STIPE := 1
const FINGERS := [-1.0, -0.78, -0.18, 0.0, 0.18, 0.78, 1.0]
const STEM := [-1.0, -0.72, -0.21, 0.19, 0.68, 1.0]

class Axis:
    var a: Vector2
    var b: Vector2
    var c: Vector2
    var d: Vector2

    func _init(start: Vector2, first: Vector2, last: Vector2, tip: Vector2) -> void:
        a = start
        b = first
        c = last
        d = tip

    func at(t: float) -> Vector2:
        return a.bezier_interpolate(b, c, d, t)

    func direction(t: float) -> Vector2:
        return a.bezier_derivative(b, c, d, t).normalized()

    func length() -> float:
        return 0.5 * (a.distance_to(d) + a.distance_to(b) + b.distance_to(c) + c.distance_to(d))

var cast := Surface.new()
var bed: Bedding
var rng: RandomNumberGenerator
var pins := {}
var lower := 0.0

func _init(strata: Bedding, random: RandomNumberGenerator) -> void:
    bed = strata
    rng = random

func r(lo: float, hi: float) -> float:
    return rng.randf_range(lo, hi)

func _link(step: int, n: int, left: Vector2, right: Vector2) -> void:
    if step == 0:
        return
    cast.join(n)
    var start := cast.points.size() - 2 * n
    var a := cast.points[start]
    var b := cast.points[start + n - 1]
    bed.impression(Vector2(a.x, a.y), Vector2(b.x, b.y), left, right)

func stipe(line: Axis, start: float, end: float, order: float, lift := 0.0) -> void:
    var steps := maxi(9, ceili(line.length() * 40.0))
    var hue := r(0.31, 0.7)
    var params := Vector2(STIPE, order)
    for i in steps + 1:
        var t := float(i) / steps
        var center := line.at(t)
        var side := line.direction(t).orthogonal()
        var radius := lerpf(start, end, t) * (1.0 + 0.024 * sin(t * 38.0)) * r(0.954, 1.054)
        var color := Color(t, hue, 0.5, 1.0)
        for u: float in STEM:
            var p := center + side * (u * radius)
            var high := radius * (1.0 - u * u) * 0.78 + 0.0021 + order * 0.0021
            cast.point(bed.at(p, high + lift + lower), Vector2(u, t), params, color)
        _link(i, STEM.size(), center - side * radius, center + side * radius)

## Ruffled margins and slightly offset veins, with unequal laminae on
## the advancing and trailing edges. A lobed pinnule ends in a blunt tip.
func blade(line: Axis, width: float, node: float, lobes: int, point: float,
        cuts: float, bias := 0.0, hue := -1.0) -> void:
    var steps := maxi(11, lobes * 4 + 3)
    var tint := Color(node, r(0.03, 0.97) if hue < 0 else hue, r(0.16, 0.91), 1.0)
    var wave := r(-0.15, 0.15)
    var twist := r(-0.21, 0.21)
    var roll := r(-1.0, 1.0)
    var params := Vector2(BLADE, lobes)
    var thickness := minf(0.011, width * 0.27)
    for i in steps + 1:
        var t := float(i) / steps
        var center := line.at(t)
        var side := line.direction(t).orthogonal()
        var size := width * (0.32 + 0.68 * smoothstep(0.0, 0.16, t))
        size *= pow(maxf(0.00015, 1.0 - pow(t, lerpf(3.2, 1.24, point))), lerpf(0.42, 0.77, point))
        var phase := TAU * (t * lobes + wave)
        var margin := cuts * smoothstep(0.02, 0.22, t) * (1.0 - smoothstep(0.77, 1.0, t))
        var left := size * (1.0 - bias) * r(0.945, 1.049) * (1.0 - margin * pow(0.5 + 0.5 * cos(phase), 2.0))
        var right := size * (1.0 + bias) * r(0.945, 1.049) * (1.0 - margin * pow(0.5 + 0.5 * cos(phase + 1.2), 2.0))
        var ridge := thickness * (0.52 + 0.48 * size / width)
        var fold := twist * sin(t * 5.8) + roll * 0.16
        for u: float in FINGERS:
            var p := center + side * (u * (right if u > 0 else left))
            var v := absf(u)
            var high := 0.0016 + ridge * (0.79 * (1.0 - v * v) + fold * u
                    + 0.34 * maxf(0.0, 1.0 - 5.9 * v) + 0.12 * sin(phase - 2.3 * v) * v)
            cast.point(bed.at(p, lower + high), Vector2(u, t), params, tint)
        _link(i, FINGERS.size(), center - side * left, center + side * right)

func _pinna(line: Axis, reach: float, span: float, node: float, sharp: float) -> void:
    var count := clampi(roundi(reach / (0.060 + 0.016 * node)), 2, 13)
    var gap := reach / count
    var start_width := clampf(0.005 + reach * 0.007, 0.0042, 0.011)
    var lean := r(-0.085, 0.10)
    var hue := r(0.14, 0.86)
    for side in [-1, 1]:
        var hand := float(side)
        for j in count:
            var t := (j + (0.14 if side == 1 else 0.47) + r(-0.075, 0.075)) / count
            if t > 0.89:
                break
            var start := line.at(t)
            var tangent := line.direction(t)
            var extent := minf(span, reach * 0.45) * r(0.87, 1.14) * (1.0 - 0.52 * t)
            extent *= 0.78 + 0.22 * sin(t * PI + 0.64)
            var angle := lerpf(1.34, 0.55, pow(t, 1.44)) + lean + r(-0.09, 0.09)
            var first := tangent.rotated(angle * hand)
            var last := tangent.rotated((angle - r(0.12, 0.56)) * hand)
            var tip := start + last * extent
            var sprig := Axis.new(start, start + first * extent * 0.46, tip - last * extent * 0.31, tip)
            var w := minf(extent * 0.41, gap * (0.493 - t * 0.122)) * r(0.86, 1.12)
            blade(sprig, w, node, clampi(roundi(extent * 38.0), 2, 6), sharp, r(0.10, 0.33),
                0.12 * hand, clampf(hue + r(-0.2, 0.2), 0.0, 1.0))
    var terminal := Axis.new(line.at(0.78), line.at(0.88), line.at(0.97),
        line.d + line.direction(1.0) * gap * 0.63)
    blade(terminal, minf(span * 0.46, gap * 0.37), node, 4, 0.66, 0.19)
    stipe(line, start_width, 0.0018, 1.0)

func feather(line: Axis, pairs: int, breadth: float, sharp: float, width: float) -> void:
    var gap := line.length() * 0.825 / pairs
    var lead := r(-0.14, 0.18)
    var asym := r(-0.09, 0.1)
    var spacing := r(0.16, 0.46)
    for sign_i in [-1, 1]:
        var side := float(sign_i)
        for i in pairs:
            var f := maxf(0.0, (i + (spacing if sign_i > 0 else 0.0) + r(-0.086, 0.086)) / pairs)
            var t := 0.139 + 0.805 * f
            var start := line.at(t)
            var dir := line.direction(t)
            var spread := (0.58 + 0.42 * smoothstep(-0.115, 0.23, f)) * (1.0 - pow(f, 1.78))
            var reach := breadth * spread * r(0.925, 1.076) * (1.0 + side * asym)
            var angle := lerpf(1.51, 0.59, f) + lead + r(-0.074, 0.074)
            var arc := r(0.26, 0.59) * (1.0 - 0.58 * f)
            var ray := dir.rotated(-side * angle)
            var tip := start + dir.rotated(-side * (angle - arc * 0.45)) * reach
            var twig := Axis.new(start, start + ray * reach * 0.38,
                tip - dir.rotated(-side * (angle - arc)) * reach * 0.33, tip)
            var span := gap * (0.64 - 0.19 * f) * r(0.92, 1.08)
            if reach < 0.18:
                blade(twig, span * 0.36, t, 5, sharp, 0.30)
            else:
                _pinna(twig, reach, span, t, sharp)
            if sign_i == 1 and i == floori(pairs * 0.5):
                pins["mineral"] = bed.at(twig.at(0.55), 0.014)
    var terminal := Axis.new(line.at(0.863), line.at(0.91), line.at(0.974), line.d)
    blade(terminal, gap * 0.255, 0.98, 7, 0.76, 0.46)
    stipe(line, width, 0.0022, 2.0, 0.0014)

func plume() -> void:
    var mirror := -1.0 if rng.randi() & 1 else 1.0
    var slant := r(0.15, 0.63) * mirror
    var sweep := r(0.22, 0.58) * mirror
    var mid := r(-0.14, 0.14)
    var line := Axis.new(Vector2(-slant, -1.0),
        Vector2(-slant + sweep, -0.33 + mid),
        Vector2(slant - sweep, 0.50 + mid),
        Vector2(slant, 1.0))
    feather(line, rng.randi_range(7, 10), r(0.615, 0.826), r(0.04, 0.55), r(0.017, 0.023))
    pins["habit"] = bed.at(line.at(0.34), 0.023)
