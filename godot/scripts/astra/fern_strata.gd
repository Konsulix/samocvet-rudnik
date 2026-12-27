## Broken split shale. The plant determines the supports of the main shear
## planes. The individual laminae can then step out, shear off or retreat.
extends RefCounted

const Surface = preload("res://scripts/astra/fern_surface.gd")
const Bedding = preload("res://scripts/astra/fern_bedding.gd")

var rock := Surface.new()
var bed: Bedding
var rng: RandomNumberGenerator
var rim := PackedVector2Array()
var center := Vector2.ZERO
var depth := PackedFloat32Array()
var rust := PackedFloat32Array()
var shelf := PackedFloat32Array()
var step_size := PackedFloat32Array()
var breadth := 1.0

func _init(strata: Bedding, random: RandomNumberGenerator) -> void:
    bed = strata
    rng = random

func _cut(poly: PackedVector2Array, n: Vector2, d: float) -> PackedVector2Array:
    var result := PackedVector2Array()
    var a := poly[-1]
    var da := a.dot(n) - d
    for b in poly:
        var db := b.dot(n) - d
        if (da > 0) != (db > 0):
            result.append(a.lerp(b, da / (da - db)))
        if db <= 0.0:
            result.append(b)
        a = b
        da = db
    return result

## Piecewise planar breaks, continuous over the join.
func _profile(lobes: int, gain: float, base: float) -> PackedFloat32Array:
    var knots := PackedFloat32Array()
    var values := PackedFloat32Array()
    for i in lobes:
        knots.append(rng.randf_range(-gain, gain) + base)
    knots.append(knots[0])
    for i in rim.size():
        var f := float(i * lobes) / rim.size()
        values.append(lerpf(knots[int(f)], knots[int(f) + 1], f - floorf(f)))
    return values

func _outline() -> void:
    var hull := Geometry2D.convex_hull(bed.widths)
    var bounds := Rect2(hull[0], Vector2.ZERO)
    for p in hull:
        bounds = bounds.expand(p)
    breadth = 0.5 * maxf(bounds.size.x, bounds.size.y)
    var poly := PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)])
    var cuts := rng.randi_range(7, 12)
    var turn := rng.randf_range(0, TAU)
    for i in cuts:
        var angle := turn + TAU * (i + rng.randf_range(-0.25, 0.25)) / cuts
        var n := Vector2.from_angle(angle)
        var support := -INF
        for p in hull:
            support = maxf(support, p.dot(n))
        var margin := rng.randf_range(0.074, 0.18)
        if rng.randf() < 0.18:
            margin += rng.randf_range(0.0, 0.125)
        poly = _cut(poly, n, support + margin * breadth)
    for i in poly.size():
        var a := poly[i - 1]
        var b := poly[i]
        var count := maxi(1, roundi(a.distance_to(b) / (0.034 * breadth)))
        for j in count:
            var f := (j + (rng.randf_range(-0.28, 0.28) if j > 0 else 0.0)) / count
            var point := a.lerp(b, f)
            rim.append(point)
            center += point
    center /= rim.size()
    var ledges := _profile(16, 0.071, 0.0)
    var crush := _profile(47, 0.029, 0.0)
    var heel := _profile(7, 0.15, rng.randf_range(0.29, 0.41))
    var bottom := _profile(24, 0.061, 0.0)
    var seam := _profile(6, 0.56, 0.49)
    var grit := _profile(22, 0.32, 0.0)
    var step_a := _profile(8, 0.175, 0.048)
    var step_b := _profile(37, 0.046, 0.0)
    var cleavage := _profile(5, 0.2, 0.44)
    for i in rim.size():
        var offset := maxf(-0.058, ledges[i] + crush[i] + rng.randf_range(-0.014, 0.014))
        rim[i] += (rim[i] - center).normalized() * offset * breadth
        depth.append(breadth * maxf(0.15, heel[i] + bottom[i] + rng.randf_range(-0.02, 0.02)))
        rust.append(clampf(seam[i] + grit[i], 0.0, 1.0))
        shelf.append((step_a[i] + step_b[i]) * breadth)
        step_size.append(cleavage[i] + rng.randf_range(-0.036, 0.036))

func _point(p: Vector2, sink: float, rind: float, occlusion: float, face: float,
        oxidation: float, value: float) -> void:
    rock.point(bed.at(p, -sink), Vector2(rind, occlusion), Vector2(sink, value),
        Color(oxidation, face, 0.0, 1.0))

func _split() -> void:
    var n := rim.size()
    var rings := 15
    _point(center, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0)
    for j in range(1, rings + 1):
        for i in n:
            var t := (j + (rng.randf_range(-0.32, 0.32) if j != rings else 0.0)) / rings
            var p := center.lerp(rim[i], t)
            var weather := smoothstep(0.74, 1.08, t) * (0.27 + 0.67 * rust[i])
            _point(p, 0.0, weather, 1.0, 1.0, rust[i] * t, 1.0)
        if j > 1:
            rock.join(n, true)
    for i in n:
        rock.triangles.append(0)
        rock.triangles.append(i + 1)
        rock.triangles.append(1 + (i + 1) % n)

func _edge() -> PackedVector2Array:
    var n := rim.size()
    var base := PackedVector2Array()
    var hinge := _profile(13, 0.095, 0.058)
    var shear := _profile(10, 0.12, -0.035)
    var scuff := _profile(23, 0.47, 0.40)
    var extra := _profile(14, 0.075, 0.0)
    var num := rng.randi_range(1, 3)
    var bands := [0.0]
    for j in num:
        var t := float(j + 1) / (num + 1)
        bands.append(t - 0.073)
        bands.append(t)
        bands.append(t + 0.064)
    bands.append(1.0)
    for j in range(bands.size()):
        var t: float = bands[j]
        var broken := _profile(rng.randi_range(12, 35), 0.046, 0.0)
        var break_tone := rng.randf_range(0.82, 1.11)
        var crevice := j % 3 == 2
        for i in n:
            var dir := (rim[i] - center).normalized()
            var level := t + (step_size[i] - 0.44) * sin(t * PI) * 0.72
            var active := clampf(scuff[i] + 0.46, 0.0, 1.0)
            var inset := 0.0
            var shade := 1.0
            if crevice:
                inset -= 0.049 * active
                shade -= 0.66 * active
            if j == 0:
                level = clampf(hinge[i] * 0.6 + 0.072, 0.028, 0.16)
                inset += maxf(0, hinge[i]) * 0.6
            else:
                level = 0.16 + level * 0.84
                inset += shear[i] * level + extra[i] * (1.0 - level)
            inset += broken[i] * (0.49 if j == 0 else 1.0) + rng.randf_range(-0.012, 0.012)
            var step_out := shelf[i] * sin(level * PI * 0.76)
            var p := rim[i] + dir * (inset * breadth + step_out)
            var h := depth[i] * level
            var old := clampf(0.57 * rust[i] + 0.5 * scuff[i] + 0.24 * level, 0.0, 1.0)
            _point(p, h, old, shade, 0.0, rust[i], break_tone)
            if j == bands.size() - 1:
                base.append(p)
        rock.join(n, true)
    return base

func _under(base: PackedVector2Array) -> void:
    var n := base.size()
    var cut := _profile(9, 0.085, 0.0)
    var deep := breadth * rng.randf_range(0.47, 0.67)
    var offset := Vector2.from_angle(rng.randf() * TAU) * (0.26 * breadth)
    var keel := center + offset
    for j in range(1, 7):
        var fracture := _profile(12 + j, 0.045, 0.0)
        for i in n:
            var t := (j + rng.randf_range(-0.37, 0.37)) / 7.0
            var p := base[i].lerp(keel, t)
            var h := lerpf(depth[i], deep, t) + breadth * (cut[i] + fracture[i]) * sin(t * PI)
            _point(p, h, 0.31 + 0.44 * rust[i], 1.0, 0.0, rust[i], 0.93)
        rock.join(n, true)
    var index := rock.points.size()
    _point(keel, deep, 0.47, 1.0, 0.0, 0.3, 0.96)
    for i in n:
        rock.triangles.append(index - n + i)
        rock.triangles.append(index)
        rock.triangles.append(index - n + (i + 1) % n)

func build() -> void:
    _outline()
    _split()
    _under(_edge())
