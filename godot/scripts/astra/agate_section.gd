## A section through a vesicle. Negative values are lava. The clock starts
## at the wall and runs inward, including around re-entrant parts of the wall.
extends RefCounted

const N := 177
const COUNT := N * N
const SPAN := 3.04
const DX := SPAN / (N - 1)
const HALF := SPAN * 0.5
const CENTRE := (N - 1) >> 1
const FORMS := ["bastion", "rift", "twins", "shelf", "spire", "crown", "vent"]
const Crown := preload("res://scripts/astra/agate_crown.gd")

var form: String
var wall := PackedFloat32Array()
var age := PackedFloat32Array()
var texture_scale := 1.0 / (N * DX)
var depth := 0.0
var peak := 0
var turn: float
var basis: Basis
var lean: float
var direction: float
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var cuts := PackedVector3Array()
var bulbs := PackedVector3Array()
var aspect := Vector2.ONE
var offset := Vector2.ZERO
var braid := PackedVector4Array()
var crossing := 0
var crown: Crown
var throat := PackedFloat32Array()
var mouth: Vector2
var throat_size: Vector2

func _init(seed_v: int, shape: String, woven: bool = false) -> void:
    rng.seed = seed_v ^ 0x7d91eba
    noise.seed = rng.randi() & 0x7fffffff
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 1.0
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.49
    form = shape
    _layout()
    if form == "crown":
        crown = Crown.new(seed_v)
        offset = Vector2.ZERO
        bulbs = crown.outlines
        turn *= 0.79
        basis = Basis(Vector3.UP, 0.28 * direction) * Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.BACK, turn)
    if woven:
        aspect.y = 0.408 + 0.39 * (aspect.y - 0.29)
    _section()
    _advance()
    if woven:
        _weave()

func _weave() -> void:
    # Cross sections of two deposits. Their centre lines exchange depth
    # over and over. The same curves drive the cut and the optical volume.
    var rate := rng.randf_range(5.71, 7.11)
    var phase := rng.randf_range(-1.4, 1.4)
    var phase_drift := rng.randf_range(0.06, 0.25)
    var faces := PackedVector2Array()
    for i in N:
        var low := 2.0
        var high := -2.0
        for j in N:
            var k := i + j * N
            if wall[k] > 0.0:
                low = minf(low, point(k).y)
                high = maxf(high, point(k).y)
        if high <= low:
            high = offset.y + 0.19
            low = offset.y - 0.19
        faces.append(Vector2(low, high))
    var best := INF
    var tracks := PackedVector4Array()
    for i in N:
        var average := Vector2.ZERO
        for j in range(-5, 6):
            average += faces[clampi(i + j, 0, N - 1)] * (6 - absi(j))
        average /= 36.0
        var x := (i - CENTRE) * DX - offset.x
        var centre := 0.5 * (average.x + average.y)
        var width := maxf(0.20, (average.y - average.x) * 0.5)
        var a := rate * x + phase + phase_drift * sin(5.3 * x + phase)
        var track := Vector4(centre, width, 0.497 * width * sin(a), 0.077 * cos(a))
        tracks.append(track)
        var score := absf(track.z) + 0.19 * absf(x)
        if score < best:
            crossing = index(Vector2(x + offset.x, centre))
            best = score
    # Measure distances normal to each curve. Simply subtracting their
    # heights shrinks the layers at each crossing and makes square bends.
    braid.resize(COUNT)
    for k in COUNT:
        if wall[k] < -0.084:
            braid[k] = Vector4(2.0, 2.0, 0.0, 0.0)
            continue
        var c := k % N
        var p := point(k)
        var axis := tracks[c]
        var upper := 2.0
        var lower := 2.0
        var head := 0.0
        var tail := 0.0
        for j in range(maxi(c - 11, 0), mini(c + 12, N)):
            var sample := tracks[j]
            var dx := (j - c) * DX
            var y := p.y - sample.x
            var da := dx * dx + (y - sample.z) * (y - sample.z)
            var db := dx * dx + (y + sample.z) * (y + sample.z)
            if da < upper:
                upper = da
                head = sample.w
            if db < lower:
                lower = db
                tail = -sample.w
        var wave := noise.get_noise_2d(0.89 + p.x * 4.7, p.y * 4.7)
        var r := 0.069 + 0.134 * axis.y + 0.028 * wave
        braid[k] = Vector4(sqrt(upper) / r, sqrt(lower) / r,
                lerpf(head, axis.w, 0.66), lerpf(tail, -axis.w, 0.66))

func _layout() -> void:
    direction = 1.0 if rng.randf() < 0.5 else -1.0
    lean = rng.randf_range(-0.19, 0.19)
    turn = direction * rng.randf_range(0.13, 0.77)
    match form:
        "bastion":
            # Broad vesicle interrupted by several roughly planar walls.
            aspect = Vector2(rng.randf_range(0.92, 1.09), rng.randf_range(0.73, 0.96))
            var count := rng.randi_range(5, 9)
            for i in count:
                var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / count
                cuts.append(Vector3(cos(a), sin(a), rng.randf_range(0.65, 1.04)))
            for i in rng.randi_range(1, 4):
                var a := rng.randf_range(0.0, TAU)
                bulbs.append(Vector3(cos(a), sin(a), rng.randf_range(0.16, 0.39)))
        "rift":
            aspect = Vector2(rng.randf_range(0.97, 1.13), rng.randf_range(0.29, 0.50))
            turn = direction * rng.randf_range(0.46, 1.12)
        "twins":
            var width := rng.randf_range(0.57, 0.68)
            bulbs.append(Vector3(-0.44, -0.05, width))
            bulbs.append(Vector3(0.55, rng.randf_range(-0.20, 0.25), 1.035 - width))
            aspect.y = rng.randf_range(1.0, 1.26)
            turn = direction * rng.randf_range(0.31, 1.16)
        "shelf":
            # Small gas pockets meet a single, scalloped roof.
            var count := rng.randi_range(4, 5)
            for i in count:
                var t := float(i) / (count - 1)
                var middle := sin(t * PI)
                var h := rng.randf_range(0.03, 0.28) + 0.16 * middle
                var rad := rng.randf_range(0.21, 0.32) + 0.055 * middle
                bulbs.append(Vector3(1.60 * t - 0.80, h, rad))
            turn = direction * rng.randf_range(0.0, 0.33)
        "spire":
            aspect = Vector2(rng.randf_range(0.62, 0.78), rng.randf_range(0.9, 1.11))
            turn = direction * rng.randf_range(0.07, 0.51)
        "vent":
            # Chalcedony lining a volcanic pipe. A smaller side chamber
            # filled right up, but the main conduit remained open.
            throat.resize(COUNT)
            mouth = Vector2(direction * rng.randf_range(0.065, 0.22), rng.randf_range(0.04, 0.21))
            throat_size = Vector2(rng.randf_range(0.24, 0.37), rng.randf_range(0.37, 0.51))
            bulbs.append(Vector3(-0.49 * direction, -0.48, rng.randf_range(0.44, 0.57)))
            bulbs.append(Vector3(0.37 * direction, -0.32, rng.randf_range(0.39, 0.53)))
            turn = direction * rng.randf_range(-0.12, 0.68)
    offset = Vector2(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.03, 0.11))
    basis = Basis(Vector3.UP, rng.randf_range(-0.20, 0.20)) * Basis(Vector3.RIGHT,
            rng.randf_range(-0.34, -0.15)) * Basis(Vector3.BACK, turn)

func _distance(q: Vector2) -> float:
    if form == "crown":
        var envelope := -2.0
        for lobe in bulbs:
            var x := q.x - lobe.x
            var y := q.y - lobe.y
            envelope = maxf(envelope, lobe.z - sqrt(x*x + y*y))
        return envelope
    var p := q / aspect
    p.x += lean * p.y
    match form:
        "vent":
            var d := (1.0 - Vector2(p.x / 0.83, p.y / 1.02).length()) * 0.86
            for lobe in bulbs:
                d = maxf(d, lobe.z - (p - Vector2(lobe.x, lobe.y)).length())
            return d
        "bastion":
            var d := 1.0 - p.length()
            for plane in cuts:
                d = minf(d, plane.z - plane.x * p.x - plane.y * p.y)
            for cut in bulbs:
                d = minf(d, (p - Vector2(cut.x, cut.y)).length() - cut.z)
            return d * aspect.y
        "rift":
            var bend := p.y + 0.30 * absf(p.x + lean) - 0.14 - 0.28 * p.x
            var tall := 1.0 - 0.16 * p.x - 0.27 * absf(p.x + 0.14)
            return minf((tall - absf(bend)) * aspect.y, (1.0 - absf(p.x + 0.14 * bend)) * aspect.x)
        "twins":
            var d := -10.0
            for bulb in bulbs:
                var v := p - Vector2(bulb.x, bulb.y)
                d = maxf(d, bulb.z - v.length())
            return d
        "shelf":
            p.y -= 0.04 * p.x
            var d := minf(0.075 - p.y, minf(0.52 + p.y - 0.08 * absf(p.x), 0.95 - absf(p.x)))
            for bulb in bulbs:
                var v := p - Vector2(bulb.x, bulb.y)
                v.y = maxf(0.68 * v.y, v.y)
                d = maxf(d, bulb.z - v.length())
            return d
        "spire":
            p.y += 0.16
            p.x += 0.09 * direction * (1.0 - p.y * p.y)
            var d := minf(1.0 - absf(p.x) - 0.75 * p.y, 1.20 - p.y)
            d = minf(d, 1.0 + 1.28 * p.y - 0.38 * absf(p.x))
            return minf(d, 1.0 - Vector2(p.x, (p.y + 0.20) * 0.53).length()) * aspect.x
    return -1.0

func _section() -> void:
    wall.resize(COUNT)
    age.resize(COUNT)
    var rough := rng.randf_range(0.072, 0.19)
    var warp := rng.randf_range(0.055, 0.17)
    if form == "rift" or form == "shelf":
        rough *= 0.62
        warp *= 0.78
    elif form == "crown":
        rough *= 0.46
        warp *= 0.42
    elif form == "vent":
        rough *= 0.65
        warp *= 0.64
    var taper := rng.randf_range(-0.19, 0.19)
    for j in N:
        var y := (j - CENTRE) * DX - offset.y
        for i in N:
            var x := (i - CENTRE) * DX - offset.x
            var ix := j * N + i
            var p := Vector2(x, y)
            var d := _distance(p)
            if d > -0.34:
                var shift := Vector2(noise.get_noise_2d(x * 1.64, y * 1.64),
                        noise.get_noise_2d(39.1 + x * 1.64, y * 1.64))
                d = _distance(p + warp * shift)
                if form == "vent":
                    var q := p + warp * shift - mouth
                    q.x += direction * (0.32 * q.y + 0.114 * sin(7.7 * q.y))
                    var inner := (1.0 - (q / throat_size).length()) * throat_size.x
                    throat[ix] = -inner + 0.045 * noise.get_noise_2d(9.1*x, 9.1*y)
                    d = minf(d, -inner)
                d += rough * noise.get_noise_2d(x * 3.4, y * 3.4)
                d += 0.027 * noise.get_noise_2d(x * 18.0, y * 18.0)
            elif form == "vent":
                throat[ix] = 1.0
            d = minf(d, 1.36 - maxf(absf(x + offset.x), absf(y + offset.y)))
            wall[ix] = d
            age[ix] = d * (1.0 + y * taper + x * lean)

func _advance() -> void:
    # Two chamfer sweeps. Small promontories leave scallops much further
    # inside the stone. The long axes of neighbouring cells meet at cusps.
    for sign_i in [1, -1]:
        var step_x := int(sign_i)
        var step_y := step_x * N
        var ix := N + 1 if step_x == 1 else COUNT - N - 2
        for row in N - 2:
            for column in N - 2:
                if wall[ix] > 0.0:
                    var ortho := minf(age[ix - step_x], age[ix - step_y])
                    var diag := minf(age[ix - step_y - step_x], age[ix - step_y + step_x])
                    var d := minf(maxf(ortho, -0.5 * DX) + DX, maxf(diag, -0.7 * DX) + DX * 1.41421)
                    age[ix] = d if step_x == 1 else minf(age[ix], d)
                ix += step_x
            ix += step_x * 2
    var unusual := rng.randf_range(0.17, 0.42)
    var bias := Vector2(rng.randf_range(-0.17, 0.17), rng.randf_range(-0.17, 0.17))
    for ix in COUNT:
        var d := wall[ix]
        if d <= 0.0:
            age[ix] = d
            continue
        var p := point(ix)
        var speed := 1.0 + p.dot(bias) + 0.11 * noise.get_noise_2d(p.x * 2.25, 16.9 + p.y * 2.25)
        var t := lerpf(age[ix], d, unusual) * speed
        if form == "twins":
            var second := smoothstep(0.02, 0.40, p.x - offset.x)
            t *= lerpf(1.0, 0.93 * bulbs[0].z / bulbs[1].z, second)
        age[ix] = t
        if t > depth:
            peak = ix
            depth = t

static func point(ix: int) -> Vector2:
    @warning_ignore("integer_division")
    return Vector2(ix % N - CENTRE, ix / N - CENTRE) * DX

static func index(p: Vector2) -> int:
    return clampi(roundi(p.x / DX) + CENTRE, 0, N - 1) + N * clampi(roundi(p.y / DX) + CENTRE, 0, N - 1)
