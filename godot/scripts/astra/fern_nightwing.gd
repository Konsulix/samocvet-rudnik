## A plant which has evolved the four wings of a nocturnal moth. The two
## halves share a growth plan, not a reflected copy of the same mesh.
extends "res://scripts/astra/fern_frond.gd"

var turn: float
var rise: float
var span: float
var uneven: float
var sweep: float
var tails: float
var marks := PackedVector4Array()

func _at(x: float, y: float, side: float) -> Vector2:
    var factor := 1.0 + side * uneven
    var u := x * span * side * factor
    var v := y * rise + x * (sweep + side * uneven * 0.85)
    return Vector2(u, v).rotated(turn)

func _ray(a: Vector2, d: Vector2, side: float, width: float, node: float, sharp: float) -> void:
    var dist := a.distance_to(d)
    var first := a.direction_to(d).rotated(r(-0.15, 0.31) * side)
    var last := a.direction_to(d).rotated(r(-0.36, 0.07) * side)
    var path := Axis.new(a, a + first * dist * 0.35, d - last * dist * 0.36, d)
    if dist < 0.202:
        blade(path, minf(width * 0.62, dist * 0.24), node, 5, sharp, 0.34)
    else:
        _pinna(path, dist, width, node, sharp, true)

func _forewing(side: float, teeth: int) -> void:
    var axis := Axis.new(_at(0.0, 0.092, side), _at(0.32, 0.32, side),
        _at(0.54, 0.627, side), _at(1.075, 0.787, side))
    for j in teeth:
        var f := (j + r(0.35, 0.57)) / teeth
        var t := 0.04 + f * 0.90
        var start := axis.at(t)
        var x := 0.14 + 0.92 * pow(sin(f * 1.52), 0.95)
        var y := 0.052 - 0.047 * sin(f * PI) + 0.57 * pow(f, 3.8)
        var tip := _at(x + r(-0.021, 0.018), y + r(-0.028, 0.023), side)
        _ray(start, tip, side, r(0.064, 0.084), f, 0.24)
    for j in teeth + 2:
        var t := (j + 0.69) / (teeth + 2)
        var size := r(0.85, 1.16)
        var angle := side * r(1.01, 1.32)
        var leaf: Axis
        if j == teeth + 1:
            # A terminal pinna encloses the end of the costa.
            leaf = Axis.new(axis.at(0.926), axis.at(0.951), axis.d,
                axis.d + axis.direction(1.0).rotated(0.12*angle) * (0.042*size))
        else:
            var a := axis.at(t)
            var tangent := axis.direction(t)
            var length := (0.05 + 0.203 * sin(t * PI)) * size
            var first := tangent.rotated(angle)
            var tip := a + tangent.rotated(side * (0.96 - 0.62 * t)) * length
            leaf = Axis.new(a, a + first * length * 0.38, tip - tangent * length * 0.35, tip)
        blade(leaf, r(0.045, 0.063) * (1.0 - t * 0.39), t, 6, 0.63, 0.36)
    stipe(axis, 0.022, 0.0031, 1.8)
    var ocellus := _at(0.784, 0.378, side)
    marks.append(Vector4(ocellus.x, ocellus.y, 0.156 * span, 0.142 * rise))
    if side > 0.0:
        pins["mineral"] = bed.at(axis.at(0.61), 0.014)

func _hindwing(side: float) -> void:
    var axis := Axis.new(_at(0.0, 0.021, side), _at(0.21, -0.084, side),
        _at(0.59, -0.22, side), _at(0.56, -0.654, side))
    for j in 7:
        var f := (j + 0.50) / 7.0
        var start := axis.at(f * 0.86)
        var x := 0.28 + 0.52 * sin(f * 2.48)
        var y := -0.07 - 0.49 * pow(f, 1.53)
        var tip := _at(x + r(-0.031, 0.033), y + r(-0.02, 0.019), side)
        _ray(start, tip, -side, r(0.065, 0.083), f, 0.225)
    for j in 6:
        var f := (j + 0.31) / 6.0
        var a := axis.at(0.085 + 0.67 * f)
        var tip := _at(0.114 + 0.356 * pow(f, 1.46), -0.30 - 0.347 * sin(f * 1.53), side)
        _ray(a, tip, side, r(0.059, 0.081), f, 0.37)
    var tail := Axis.new(axis.at(0.71), _at(0.625, -0.56, side),
        _at(0.395, -0.663 - tails * 0.54, side), _at(0.57, -0.67 - tails, side))
    blade(tail, 0.052, 0.94, 8, 0.7, 0.28)
    stipe(axis, 0.016, 0.003, 1.7)
    var ocellus := _at(0.375, -0.387, side)
    marks.append(Vector4(ocellus.x, ocellus.y, 0.113 * span, 0.127 * rise))

func _feelers(side: float) -> void:
    var a := _at(0.0, 0.214, side)
    var tip := _at(r(0.22, 0.36), r(0.652, 0.816), side)
    var path := Axis.new(a, _at(0.076, 0.46, side), _at(0.135, 0.584, side), tip)
    for i in 12:
        var t := 0.24 + i * 0.058
        var foot := path.at(t)
        var dir := path.direction(t)
        var length := 0.074 * sin((i + 1.0) * PI / 13.0) + 0.027
        var end := foot + dir.rotated(side * 0.57) * length
        var hair := Axis.new(foot, foot + dir.rotated(side) * length * 0.4,
            end - dir * length * 0.28, end)
        blade(hair, 0.0071, t, 2, 0.97, 0.06)
    stipe(path, 0.0092, 0.0035, 0.97)

func grow() -> void:
    span = r(0.86, 1.09)
    rise = r(0.89, 1.09)
    turn = r(-0.253, 0.29)
    uneven = r(-0.084, 0.082)
    sweep = r(-0.096, 0.093)
    tails = r(0.168, 0.39)
    var teeth := rng.randi_range(8, 9)
    for direction in [-1, 1]:
        var side := float(direction)
        _hindwing(side)
        _forewing(side, teeth)
        _feelers(side)
    # A fertile spike in the place of the abdomen, terminating in a paired bud.
    var spike := Axis.new(_at(r(-0.04, 0.05), -0.534, 1.0), _at(0.0, -0.30, 1.0),
        _at(0.0, 0.049, 1.0), _at(0.0, 0.268, 1.0))
    lower = 0.007
    for side in [-1.0, 1.0]:
        for i in 14:
            var t := 0.04 + 0.061 * i
            var start := spike.at(t)
            var length := 0.053 + 0.095 * sin(1.82 * t)
            var up := spike.direction(t)
            var dir := up.rotated(-float(side) * r(0.35, 0.53))
            var end := start + dir * length
            var seed_leaf := Axis.new(start, start + dir * length * 0.57, end - up * length * 0.44, end)
            blade(seed_leaf, length * 0.253, t, 3, 0.15, 0.11)
    stipe(spike, 0.013, 0.029, 2.0, 0.004)
    pins["habit"] = bed.at(spike.at(0.71), 0.033)
