## Botanical construction in the split plane. A cubic rachis carries pinnae,
## these in turn carry asymmetrical pinnules with their own ribs and teeth.
extends RefCounted

const Surface = preload("res://scripts/astra/skull_fern_surface.gd")
const Bedding = preload("res://scripts/astra/skull_fern_bedding.gd")
const BLADE := 0
const STIPE := 1
const FINGERS := [-1.0, -0.78, -0.18, 0.0, 0.18, 0.78, 1.0]
const STEM := [-1.0, -0.72, -0.21, 0.19, 0.68, 1.0]

class Axis:
    var a: Vector2
    var b: Vector2
    var c: Vector2
    var d: Vector2
    var steps := PackedFloat32Array()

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
        if steps.is_empty():
            steps.append(0.0)
            var last := a
            for i in range(1, 21):
                var p := at(0.05 * i)
                steps.append(steps[-1] + p.distance_to(last))
                last = p
        return steps[-1]

    func station(f: float) -> float:
        var dist := clampf(f, 0.0, 1.0) * length()
        var i := clampi(steps.bsearch(dist), 1, 20)
        return 0.05 * (i - 1 + inverse_lerp(steps[i - 1], steps[i], dist))

var cast := Surface.new()
var bed: Bedding
var rng: RandomNumberGenerator
var pins := {}
var lower := 0.0
var embedded := true
var miniature := false   # closed back and reduced sampling for free-standing casts
var tip_width := 0
var fans := PackedVector3Array()

func _init(strata: Bedding, random: RandomNumberGenerator) -> void:
    bed = strata
    rng = random

func r(lo: float, hi: float) -> float:
    return rng.randf_range(lo, hi)

func close_tip(extra := 0) -> void:
    var end := cast.points.size()-extra-1
    for i in range(end-tip_width,end-1):
        cast.triangles.append(i+1)
        cast.triangles.append(i)
        cast.triangles.append(end)
    tip_width = 0

# Finish the previous strip when the first row of the next one arrives.
# One keel vertex per row is enough to close the two sloping sides.
func _solid(step: int, n: int) -> void:
    var start := cast.points.size()-n
    var a := cast.points[start]
    var b := cast.points[-1]
    var p := a.lerp(b,0.5)
    var middle := start+(n>>1)
    if step==0:
        close_tip(n)
        tip_width = n
        for i in range(start,start+n-1):
            cast.triangles.append(i)
            cast.triangles.append(i+1)
            cast.triangles.append(start+n)
    var keel := bed.at(Vector2(p.x,p.y),-maxf(0.012,0.31*a.distance_to(b)))
    cast.point(keel,Vector2(0,cast.coord[middle].y),cast.params[middle],cast.dye[middle])
    if step>0: cast.join(n+1,true)

func _link(step: int, n: int, left: Vector2, right: Vector2) -> void:
    if miniature:
        _solid(step,n)
        return
    if step == 0:
        return
    cast.join(n)
    var start := cast.points.size() - 2 * n
    var a := cast.points[start]
    var b := cast.points[start + n - 1]
    bed.impression(Vector2(a.x, a.y), Vector2(b.x, b.y), left, right)

func _stipe_row(i: int, center: Vector2, along: Vector2, radius: float,
        t: float, color: Color, order: float, lift: float) -> void:
    var params := Vector2(STIPE, order)
    var side := along.orthogonal()
    for u: float in STEM:
        var p := center + side * (u * radius)
        var high := radius * (1.0 - u * u) * 0.64 + 0.0021 + order * 0.0021
        high += radius * (0.036 * sin(61.0*t+u*5.2) + 0.045*sin(t*19.1))
        high += lift + lower
        if embedded and absf(u) > 0.98:
            high = -0.0016
        if embedded and i == 0:
            p += along * (radius * (0.32*u + 0.26*u*u))
            high = minf(high, 0.001)
        cast.point(bed.at(p, high), Vector2(u, t), params, color)
    _link(i, STEM.size(), center - side * radius, center + side * radius)

func stipe(line: Axis, start: float, end: float, order: float, lift := 0.0) -> void:
    var steps := maxi(9, ceili(line.length() * 40.0))
    if miniature: steps = clampi(ceili(line.length()*18.0),5,18)
    var hue := r(0.31, 0.7)
    for i in steps + 1:
        var t := float(i) / steps
        var radius := lerpf(start, end, t) * (1.0 + 0.024 * sin(t * 38.0)) * r(0.954, 1.054)
        _stipe_row(i, line.at(t), line.direction(t), radius, t, Color(t, hue, 0.5, 1.0), order, lift)

## Ruffled margins and slightly offset veins, with unequal laminae on
## the advancing and trailing edges. A lobed pinnule ends in a blunt tip.
func blade(line: Axis, width: float, node: float, lobes: int, point: float,
        cuts: float, bias := 0.0, hue := -1.0, fertile := false) -> void:
    var steps := maxi(11, lobes * 4 + 3)
    if miniature: steps = clampi(lobes+1,4,8)
    var tint := Color(node, r(0.03, 0.97) if hue < 0 else hue, r(0.16, 0.91), 1.0)
    var wave := r(-0.15, 0.15)
    tint.a = 0.5 + wave
    var twist := r(-0.21, 0.21)
    var roll := r(-1.0, 1.0)
    var params := Vector2(-1.0 if fertile else BLADE, lobes)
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
            high += lower
            if embedded and (v > 0.98 or i == steps):
                high = -0.0014
            cast.point(bed.at(p, high), Vector2(u, t), params, tint)
        _link(i, FINGERS.size(), center - side * left, center + side * right)

func _pinna(line: Axis, reach: float, span: float, node: float, sharp: float, wing := false) -> void:
    var pitch := 0.049 if wing else 0.060 + 0.016 * node
    var count := clampi(roundi(reach / pitch), 2, 14)
    var gap := reach / count
    var start_width := clampf(0.005 + reach * 0.007, 0.0042, 0.011)
    var lean := r(-0.085, 0.10)
    var hue := r(0.14, 0.86)
    for side in [-1, 1]:
        var hand := float(side)
        for j in count:
            var t := (j + (0.31 if side == 1 else 0.62) + r(-0.065, 0.065)) / count
            if t > 0.86:
                break
            var start := line.at(line.station(t))
            var tangent := line.direction(line.station(t))
            var extent := minf(span, reach * 0.41) * r(0.88, 1.11) * (1.0 - 0.52 * t)
            extent *= 0.70 + 0.30 * sin(t * PI + 0.53)
            if wing:
                extent *= 1.24 + 0.28 * t
            var angle := lerpf(1.34, 0.55, pow(t, 1.44)) + lean + r(-0.09, 0.09)
            var first := tangent.rotated(angle * hand)
            var last := tangent.rotated((angle - r(0.12, 0.44)) * hand)
            var tip := start + last * extent
            var sprig := Axis.new(start, start + first * extent * 0.46, tip - last * extent * 0.31, tip)
            var w := minf(extent * 0.38, gap * (0.493 - t * 0.122)) * r(0.86, 1.12)
            blade(sprig, w, node, clampi(roundi(extent * 38.0), 2, 6), sharp, r(0.10, 0.33),
                0.12 * hand, clampf(hue + r(-0.2, 0.2), 0.0, 1.0))
    var last_t := 0.815 if wing else 0.78
    var terminal := Axis.new(line.at(last_t), line.at(0.89), line.at(0.97),
        line.d + line.direction(1.0) * gap * (r(0.18, 0.42) if wing else 0.58))
    blade(terminal, minf(span * 0.46, gap * 0.435), node, 4, r(0.08, 0.63) if wing else 0.58, 0.24)
    stipe(line, start_width, 0.0018, 1.0)

func feather(line: Axis, pairs: int, breadth: float, sharp: float, width: float,
        start_node := 0.129) -> void:
    var gap := line.length() * (0.956 - start_node) / pairs
    var lead := r(-0.14, 0.18)
    var asym := r(-0.09, 0.1)
    var spacing := r(0.16, 0.46)
    for sign_i in [-1, 1]:
        var side := float(sign_i)
        for i in pairs:
            var f := maxf(0.0, (i + (spacing if sign_i > 0 else 0.0) + r(-0.086, 0.086)) / pairs)
            var t := line.station(lerpf(start_node, 0.956, f))
            var start := line.at(t)
            var dir := line.direction(t)
            var spread := (0.58 + 0.42 * smoothstep(-0.115, 0.23, f)) * (1.0 - pow(f, 1.78))
            var reach := breadth * spread * r(0.925, 1.076) * (1.0 + side * asym)
            var angle := lerpf(1.56, 0.65, f) + lead + r(-0.071, 0.065)
            var arc := r(0.26, 0.59) * (1.0 - 0.58 * f)
            var ray := dir.rotated(-side * angle)
            var tip := start + dir.rotated(-side * (angle - arc * 0.45)) * reach
            var twig := Axis.new(start, start + ray * reach * 0.38,
                tip - dir.rotated(-side * (angle - arc)) * reach * 0.33, tip)
            var span := gap * (0.59 - 0.15 * f) * r(0.92, 1.08)
            if reach < 0.18:
                blade(twig, span * 0.36, t, 5, sharp, 0.30)
            else:
                _pinna(twig, reach, span, t, sharp)
            if sign_i == 1 and i == floori(pairs * 0.5):
                pins["mineral"] = bed.at(twig.at(0.55), 0.014)
    var terminal := Axis.new(line.at(line.station(0.85)), line.at(line.station(0.905)), line.at(line.station(0.96)),
        line.d + line.direction(1.0) * gap * 0.33)
    blade(terminal, gap * 0.185, 0.98, 7, 0.68, 0.39)
    stipe(line, width, 0.0022, 2.0, 0.0014)

func plume() -> void:
    var mirror := -1.0 if rng.randi() & 1 else 1.0
    var slant := r(0.15, 0.63) * mirror
    var sweep := r(-0.10, 0.52) * mirror
    var mid := r(-0.14, 0.14)
    var line := Axis.new(Vector2(-slant, -1.0),
        Vector2(-slant + sweep * 0.76, -0.33 + mid),
        Vector2(slant + sweep * 0.67, 0.50 + mid),
        Vector2(slant, 1.0))
    feather(line, rng.randi_range(7, 10), r(0.615, 0.826), r(0.04, 0.55), r(0.017, 0.023))
    pins["habit"] = bed.at(line.at(0.34), 0.023)

## A once-pinnate sword fern. Its neighbours share the root, but have
## different internode lengths, handedness, stop angles and maturity.
func sword(line: Axis, pairs: int, breadth: float, sharp: float, width: float,
        lean: float, mark := false) -> void:
    var length := line.length()
    var gap := length * 0.815 / pairs
    var spacing := r(0.17, 0.49)
    var tone := r(0.15, 0.89)
    var scallop := r(0.08, 0.27)
    for sign_i in [-1, 1]:
        var side := float(sign_i)
        for i in pairs:
            var f := (i + (spacing if sign_i > 0 else 0.11) + r(-0.066, 0.066)) / pairs
            var t := line.station(0.155 + 0.812 * f)
            var dir := line.direction(t)
            var start := line.at(t)
            var expansion := 0.41 + 0.59 * smoothstep(-0.03, 0.23, f)
            var reach := breadth * r(0.90, 1.095) * expansion * (1.0 - 0.78 * pow(f, 2.45))
            var sep := lerpf(1.43, 0.64, f) + r(-0.081, 0.092) + side * lean
            var wave := r(0.19, 0.57)
            var first := dir.rotated(-side * sep)
            var last := dir.rotated(-side * (sep - wave))
            var tip := start + dir.rotated(-side * (sep - wave * 0.54)) * reach
            var leaf := Axis.new(start, start + first * reach * 0.48,
                tip - last * reach * 0.28, tip)
            var wide := minf(0.32 * reach, gap * (0.50 - 0.21 * f)) * r(0.89, 1.09)
            var teeth := clampi(roundi(reach * 32.0), 3, 12)
            var mature := mark and f > 0.11 and f < 0.74 and wide > 0.029
            blade(leaf, wide, f, teeth, sharp, scallop * r(0.72, 1.27),
                side * 0.11, clampf(tone + r(-0.21, 0.21), 0.0, 1.0), mature)
            if mark and sign_i == 1 and i == floori(pairs * 0.43):
                pins["mineral"] = bed.at(leaf.at(0.52), 0.012)
    var last_leaf := Axis.new(line.at(line.station(0.895)), line.at(line.station(0.935)), line.at(line.station(0.97)),
        line.d + line.direction(1.0) * gap * 0.22)
    blade(last_leaf, gap * 0.29, 0.98, 6, 0.69, scallop)
    stipe(line, width, width * 0.14, 1.5)
    if mark:
        pins["habit"] = bed.at(line.at(0.51), 0.022)

func thicket() -> void:
    var hand := -1.0 if rng.randi() & 1 else 1.0
    var gust := r(-0.19, 0.35)
    var apex := Vector2(hand * (gust + r(-0.14, 0.24)), r(0.98, 1.22))
    var root := Vector2(hand * r(-0.47, -0.23), -0.96)
    var crown := Axis.new(root, Vector2(r(-0.12, 0.19) * hand, r(-0.64, -0.44)),
        Vector2(hand * (0.36*gust + r(-0.085, 0.45)), r(0.31, 0.72)), apex)
    var first := Axis.new(Vector2(hand * r(-0.23, -0.03), r(-0.99,-0.83)),
        Vector2(hand * r(0.23,0.44), r(-0.65,-0.33)),
        Vector2(hand * r(0.82,1.09), r(-0.64,-0.23)),
        Vector2(hand * r(0.78, 1.22), r(-0.09, 0.46)))
    var second := Axis.new(Vector2(hand * r(0.05, 0.29), r(-0.98, -0.81)),
        Vector2(-0.46 * hand, r(-0.86,-0.63)), Vector2(-1.06 * hand, r(-0.14, 0.23)),
        Vector2(hand * (r(-0.91, -0.60) + 0.33*gust), r(0.35, 0.78)))
    sword(first, rng.randi_range(9, 12), r(0.17, 0.24), r(0.34, 0.74), 0.013, 0.047 * hand)
    lower = 0.0011
    sword(second, rng.randi_range(10, 14), r(0.224, 0.313), r(0.29, 0.67), 0.016, -0.054 * hand)
    lower = 0.0034
    sword(crown, rng.randi_range(12, 16), r(0.31, 0.384), r(0.34, 0.72), 0.022, 0.0, true)
    lower = 0.0

## A rolled tip is not a flat disc. Continue the widening stipe around
## an involute, with the tightly packed juvenile pinnae on its outer face.
func _curl_at(center: Vector2, radius: float, hand: float, turn: float, t: float) -> Vector2:
    var angle := turn * t
    var ray := Vector2(hand * (cos(angle) - 0.135 * sin(angle)), 0.93 * sin(angle))
    return center + ray * (radius * (1.0 - 0.896 * t) * (1.0 + 0.047 * sin(3.0 * angle)))

func _curl(line: Axis, center: Vector2, radius: float, hand: float, width: float) -> void:
    stipe(line, width * 1.28, width, 2.0, 0.002)
    var turn := TAU * r(1.33, 1.74)
    var spacing := r(0.157, 0.205)
    var count := roundi(turn / spacing)
    if miniature: count = roundi(turn/0.43)
    # Continue directly from the last row of the arch. Only the cut foot
    # enters the bed. The fibre direction follows the whole curling tip.
    var hue := cast.dye[-1].g
    var steps := ceili(turn * 18.0)
    if miniature: steps = ceili(turn*6.5)
    for i in range(1, steps + 1):
        var t := float(i) / steps
        var p := _curl_at(center, radius, hand, turn, t)
        var before := _curl_at(center, radius, hand, turn, t - 0.0005)
        var after := _curl_at(center, radius, hand, turn, t + 0.0005)
        var scale := (1.0 - 0.42*t) * (1.0 + 0.037*sin(turn*t*6.1))
        scale *= 1.0 - 0.86 * smoothstep(0.973, 1.0, t)
        var color := Color(1.0 - 0.55*t, hue, 0.5, 1.0)
        _stipe_row(i, p, before.direction_to(after), width * scale, 1.0 + t, color, 2.0, 0.002)
    for i in count:
        var t := (i + r(0.21, 0.54)) / count
        var start := _curl_at(center, radius, hand, turn, t)
        var radial := (start - center).normalized()
        var along := radial.rotated(PI * 0.5 * hand)
        var length := radius * r(0.39, 0.62) * (1.0 - 0.77 * t)
        var extended := smoothstep(0.02, 0.51, t)
        var dir := radial.rotated(hand * (lerpf(0.42, 1.10, extended) + r(-0.073, 0.086)))
        var tip := start + dir * length
        var leaf := Axis.new(start, start + radial * (0.32 * length),
            tip - along * (0.16 * length), tip)
        var size := radius * (0.114 - t * 0.078) * r(0.79, 1.19)
        blade(leaf, size, t, 5 if t < 0.46 else 2, 0.18, 0.39 - t * 0.25, hand * 0.16)
    pins["habit"] = bed.at(_curl_at(center, radius, hand, turn, 0.25), 0.026)

func fiddlehead() -> void:
    var hand := -1.0 if rng.randi() & 1 else 1.0
    var radius := r(0.298, 0.437)
    var center := Vector2(hand * r(-0.085, 0.279), r(0.35, 0.632))
    var root := Vector2(hand * r(-0.48, -0.18), -1.02)
    var elbow := center + Vector2(radius * hand, 0.0)
    var line := Axis.new(root, root + Vector2(hand * r(0.38,0.76), r(0.27,0.53)),
        elbow + Vector2(hand * 0.055, -0.5), elbow)
    var fern := Axis.new(Vector2(hand * r(0.30, 0.55), r(-0.96, -0.79)), Vector2(-0.36 * hand, -0.59),
        Vector2(-0.98 * hand, r(-0.54, -0.14)), Vector2(-r(0.72,1.13) * hand, r(0.18, 0.572)))
    sword(fern, rng.randi_range(11,14), r(0.235,0.314), 0.58, 0.017, hand * 0.06)
    var width := radius * r(0.066, 0.084)
    for side in [-1, 1]:
        var sign_f := float(side) * hand
        for i in 12:
            var t := (i + (0.45 if side == 1 else 0.89)) / 12.0
            var start := line.at(0.22 + 0.78 * t)
            var dir := line.direction(0.22 + 0.78 * t)
            var size := (0.12 + 0.20 * sin(t * 2.88)) * r(0.88, 1.14)
            if side == -1:
                size *= (1.0 - 0.83 * smoothstep(0.54, 0.96, t))
            var ray := dir.rotated(-sign_f * r(0.91, 1.32))
            var tip := start + ray.rotated(0.21 * sign_f) * size
            var leaf := Axis.new(start, start + ray * size * 0.48,
                tip - dir * (size * 0.19), tip)
            blade(leaf, minf(size * 0.29, r(0.036, 0.051)), t, 6, 0.34, 0.36, sign_f * 0.16)
    _curl(line, center, radius, hand, width)
    pins["mineral"] = bed.at(line.at(0.53), 0.031)

## Maidenhair. Sweep rays, not straight crossbars: each point on the edge
## has its own radius and the shadow stops at each individual incision.
func _fan(foot: Vector2, axis: Vector2, radius: float, spread: float, node: float) -> void:
    # Shorten a crowded segment or turn it into available light. The
    # attachment to its petiole stays put, even at the tightest fork.
    var best := INF
    var turn := 0.0
    var shrink := 1.0
    var space := Vector3.ZERO
    for angle: float in [0.0, -0.21, 0.21, -0.43, 0.43, -0.64, 0.64]:
        for size: float in [1.0, 0.86, 0.73]:
            var cost := absf(angle) * 0.24 + 0.82 * (1.0 - size)
            if cost >= best:
                continue
            var ctr := foot + axis.rotated(angle) * (radius * size * 0.63)
            var extent := radius * size * (0.28 + 0.265 * spread)
            for other in fans:
                var distance := ctr.distance_to(Vector2(other.x, other.y)) / (extent + other.z)
                cost += maxf(0.0, 1.0 - distance) * 3.64
            if cost < best:
                turn = angle
                shrink = size
                best = cost
                space = Vector3(ctr.x, ctr.y, extent)
    fans.append(space)
    axis = axis.rotated(turn)
    radius *= shrink
    spread *= 0.88 + 0.12 * shrink
    var lobes := rng.randi_range(4, 8)
    var sway := r(-0.24, 0.24)
    var bow := r(-0.12, 0.104)
    var bend := r(-0.22, 0.216)
    var color := Color(node, r(0.06, 0.97), r(0.04, 0.91), 1.0)
    var params := Vector2(2.0, lobes)
    var count := 6 * lobes
    var sink := 0.04
    for i in count + 1:
        var u := 2.0 * i / count - 1.0
        if i % 6 == 0:
            sink = r(0.046, 0.296)
        var notch := pow(1.0 - sin((i % 6)*PI/6.0), 1.23)
        var len := radius * r(0.98, 1.021) * (1.0 - 0.13 * u * u + sway * u - sink * notch)
        var phi := spread * u + 0.023 * sin(u * TAU + bend*8.0)
        var tip := Vector2.ZERO
        var root := Vector2.ZERO
        var ridge := sin(u * PI * lobes + 0.71) * 0.24 + 0.42 * cos(u * PI)
        for j in 9:
            var t := 0.125 * j
            var ray := axis.rotated(phi + bend * (1.0 - t) + bow * u * sin(PI*t))
            var p := foot + ray * maxf(0.0007, (0.012 + t) * len)
            var high := 0.002 + radius * (0.021 + 0.025 * ridge - 0.014 * u * u
                + 0.009 * sin(10.0 * t + u * 3.9 + node)) * (1.0 - 0.81 * pow(t, 6.0))
            if j == 8 or absf(u) > 0.99:
                high = -0.0013
            cast.point(bed.at(p, lower + high), Vector2(u, t), params, color)
            if j == 0:
                root = p
            tip = p
        _link(i, 9, root, tip)

func _spray(line: Axis, count: int, width: float, side: float, node: float, mark: bool) -> void:
    var size := width * r(0.94, 1.12)
    var spread := r(0.76, 1.14)
    _fan(line.d, line.direction(1.0).rotated(side * r(-0.31, 0.07)), size * 1.11,
        spread * r(1.02, 1.26), node)
    for k in count:
        var f := (k + r(0.58, 0.84)) / count
        var t := line.station(f * 0.93)
        var start := line.at(t)
        var tang := line.direction(t)
        var dir := tang.rotated(side * (1.43 - 0.67 * f + r(-0.22, 0.20)))
        var length := size * r(0.09, 0.36)
        var base := start + dir * length
        var link := Axis.new(start, start + tang * length * 0.29, base - dir * length * 0.24, base)
        var radius := size * r(0.84, 1.19) * (1.0 - 0.17 * f)
        stipe(link, 0.0056, 0.0038, 0.8)
        _fan(base, dir, radius, spread * r(0.84, 1.03), node)
        if mark and k == 1:
            pins["mineral"] = bed.at(Vector2(fans[-1].x, fans[-1].y), 0.011)
        if k > 0:
            t = line.station(f * 0.89 - 0.078)
            start = line.at(t)
            tang = line.direction(t)
            dir = tang.rotated(-side * r(0.78, 1.38))
            base = start + dir * length * 0.81
            link = Axis.new(start, start + tang * length * 0.32, base - dir * length * 0.19, base)
            stipe(link, 0.0044, 0.0029, 0.6)
            _fan(base, dir, size * r(0.62, 0.82), spread * 0.91, node)
    stipe(line, 0.0094, 0.0034, 1.0)

func maidenhair() -> void:
    var hand := -1.0 if rng.randi() & 1 else 1.0
    var root := Vector2(hand * r(-0.82, -0.35), -1.06)
    var top := Vector2(hand * r(0.13, 0.47), 0.88)
    var line := Axis.new(root, root + Vector2(hand * r(0.41, 0.96), 0.59),
        top - Vector2(hand * r(0.08, 0.65), 0.42), top)
    var wind := r(-0.16, 0.16)
    for side in [-1, 1]:
        var sign_f := float(side) * hand
        for i in 3:
            var node := 0.176 + (0.087 if side == 1 else 0.0) + 0.238 * i + r(-0.024, 0.029)
            var t := line.station(node)
            var start := line.at(t)
            var direction := line.direction(t).rotated(wind - sign_f * r(1.235 - 0.13*i, 1.54 - 0.16*i))
            var reach := (0.926 - 0.153 * i) * r(0.78, 1.15)
            var tip := start + direction * reach
            var first := direction.rotated(sign_f * r(0.18, 0.55))
            var last := direction.rotated(-sign_f * r(0.15, 0.48))
            var bough := Axis.new(start, start + first * reach * 0.36, tip - last * reach * 0.32, tip)
            _spray(bough, 4 if reach > 0.80 else 3, 0.235 - 0.017 * i, sign_f, node, i == 1 and side > 0)
    for sign_i in [-1, 1]:
        var t := line.station(0.864 + 0.026 * sign_i)
        var dir := line.direction(t).rotated(sign_i * r(0.79, 1.09))
        var contact := line.at(t) + dir * 0.043
        stipe(Axis.new(line.at(t), line.at(t) + dir * 0.016, contact - dir * 0.01, contact), 0.006, 0.0042, 0.8)
        _fan(contact, dir, r(0.17, 0.214), r(0.77, 0.92), 0.92)
    _fan(top, line.direction(1.0), 0.261, 1.06, 1.0)
    stipe(line, 0.018, 0.0042, 1.77)
    pins["habit"] = bed.at(line.at(0.53), 0.016)
