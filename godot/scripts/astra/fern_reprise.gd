## A petrifaction peels off its own counter-cast. Every tooth is kept
## in register until the two surfaces part at the foot of the rachis.
extends "res://scripts/astra/fern_frond.gd"

var negative := Surface.new()
var starts := PackedInt32Array()
var rows := PackedInt32Array()
var anchor: Vector2
var tangent: Vector2
var length_v: float
var side: float
var angle: float
var arch: float

func _link(step: int, n: int, left: Vector2, right: Vector2) -> void:
    super._link(step, n, left, right)
    if step == 0:
        starts.append(cast.points.size() - n)
        rows.append(n)

func _rise(p: Vector2) -> Vector3:
    var rel := p - anchor
    var u := clampf(rel.dot(tangent) / length_v, 0.0, 1.0)
    var across := side * rel.dot(tangent.orthogonal())
    var free := smoothstep(0.025, 0.207, u)
    var twist := angle * (0.70 + 0.47 * smoothstep(0.07, 0.90, u)) * smoothstep(0.012, 0.104, u)
    var q := anchor + rel.rotated(-side * twist)
    var fold := (0.12 + arch * sin(u*2.57) + 0.25 * across
        + 0.038 * sin(u*TAU) + 0.091 * sin(across*6.2 + u*2.7)
        + 0.23 * smoothstep(0.79, 1.0, u))
    return bed.at(q, maxf(0.041, fold) * free)

func _lift(pin: Vector3) -> Vector3:
    var p := Vector2(pin.x, pin.y)
    return _rise(p) + Vector3.BACK * (pin.z - bed.height(p) + 0.007)

func _peel() -> void:
    var n := cast.points.size()
    var faces := cast.triangles.size()
    negative.triangles = cast.triangles.duplicate()
    negative.coord = cast.coord.duplicate()
    negative.params = cast.params.duplicate()
    negative.dye = cast.dye.duplicate()
    for i in n:
        var p := Vector2(cast.points[i].x, cast.points[i].y)
        var h := bed.height(p)
        var relief := cast.points[i].z - h
        # The mould retains low rims but has the midrib pressed inward.
        negative.points.append(Vector3(p.x, p.y, h + 0.007 - minf(0.0058, 0.41 * relief)))
        var lifted := _rise(p)
        var thick := 0.0066 if cast.params[i].x == STIPE else 0.0031
        cast.points[i] = lifted + Vector3.BACK * (thick + relief * 1.14)
        cast.point(lifted - Vector3.BACK * (thick + 0.41 * relief),
            cast.coord[i], cast.params[i], cast.dye[i])
    for i in range(0, faces, 3):
        cast.triangles.append(n + cast.triangles[i + 2])
        cast.triangles.append(n + cast.triangles[i + 1])
        cast.triangles.append(n + cast.triangles[i])
    # Seal both margins and both ends of every lifted rib and blade.
    starts.append(n)
    for k in rows.size():
        var step := rows[k]
        var start := starts[k]
        var end := starts[k + 1] - step
        for i in range(start, end, step):
            var j := i + step - 1
            cast.quad(i, n+i, n+i+step, i+step)
            cast.quad(j, j+step, n+j+step, n+j)
        for i in step - 1:
            var a := start + i
            var b := end + i
            cast.quad(a, a+1, n+a+1, n+a)
            cast.quad(b, n+b, n+b+1, b+1)
    # A softer cast shadow from the key lamp, separate from the sharp
    # bedding imprint. Only the original frond determines the stone hull.
    for p in bed.widths:
        var q := _rise(p)
        var plane := Vector2(q.x, q.y)
        var clearance := q.z - bed.height(plane)
        bed.lifted.append(plane + Vector2(0.42,-0.65) * clearance)
    pins["habit"] = _lift(pins["habit"])
    pins["mineral"] = _lift(pins["mineral"])

func grow() -> void:
    embedded = false
    side = -1.0 if rng.randi() & 1 else 1.0
    angle = r(0.57, 0.77)
    arch = r(0.35, 0.514)
    anchor = Vector2(side * r(0.04, 0.26), -1.03)
    var apex := Vector2(side * r(-0.74, -0.46), 0.92)
    tangent = anchor.direction_to(apex)
    length_v = anchor.distance_to(apex)
    var line := Axis.new(anchor, anchor + Vector2(-0.19 * side, 0.61),
        apex + Vector2(0.34 * side, -0.68), apex)
    feather(line, rng.randi_range(7, 8), r(0.478, 0.565), r(0.18, 0.56), 0.023, 0.188)
    pins["habit"] = bed.at(line.at(0.71), 0.019)
    _peel()
