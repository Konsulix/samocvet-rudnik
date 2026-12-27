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
var host: int
var skin := PackedFloat32Array()
var spall := PackedFloat32Array()
var high_point := Vector2.ZERO
var under := false

func _init(strata: Bedding, random: RandomNumberGenerator, stone: int) -> void:
    bed = strata
    rng = random
    host = stone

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
    var cuts := rng.randi_range(7, 10)
    if host == 1: cuts += 5
    if host == 2: cuts += 2
    var turn := rng.randf_range(0, TAU)
    for i in cuts:
        var angle := turn + TAU * (i + rng.randf_range(-0.25, 0.25)) / cuts
        if host == 0:
            # The long opposed planes tend to part in the same family.
            angle = lerpf(angle, turn + PI*0.25*roundf((angle-turn)*4.0/PI), 0.44)
        var n := Vector2.from_angle(angle)
        var support := -INF
        for p in hull:
            support = maxf(support, p.dot(n))
        var margin := rng.randf_range(0.016, 0.112) + 0.22*bed.opening
        if rng.randf() < 0.18 and host != 1:
            margin += rng.randf_range(0.0, 0.102)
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
    var ledges := _profile(16, 0.048, 0.0)
    var crush := _profile(47, 0.021, 0.0)
    var heel := _profile(7, 0.15, rng.randf_range(0.31, 0.45))
    var bottom := _profile(24, 0.061, 0.0)
    var seam := _profile(6, 0.56, 0.49)
    var grit := _profile(22, 0.32, 0.0)
    var step_a := _profile(8, 0.175, 0.048)
    var step_b := _profile(37, 0.046, 0.0)
    var cleavage := _profile(5, 0.2, 0.44)
    var lip := _profile(8, 0.86, 0.21 if host == 1 else 0.105)
    var chip := _profile(33, 0.22, 0.0)
    # Keep the same random draws in all four conditions. Remove more of
    # the same joint at each grade, protecting the foot of every guest.
    var strike := bed.scar
    if not bed.pockets.is_empty() and not bed.reprise:
        var centroid := Vector2.ZERO
        for pk in bed.pockets: centroid += Vector2(pk.x,pk.y)
        if strike.dot(centroid)>0: strike = -strike
    if bed.reprise: strike = bed.shore
    bed.scar = strike
    var reach := -INF
    for p in rim: reach = maxf(reach,(p-center).dot(strike))
    var depth_cut: float = [0.0,0.12,0.33,0.66][bed.damage]
    var plane := reach*(1.0-depth_cut)
    for pk in bed.pockets:
        plane = maxf(plane,(Vector2(pk.x,pk.y)-center).dot(strike)+pk.z+0.03)
    var high := -INF
    for i in rim.size():
        var offset := maxf(-0.058, ledges[i] + crush[i] + rng.randf_range(-0.009, 0.009))
        var rough := 0.61 if host == 1 else 1.0
        rim[i] += (rim[i] - center).normalized() * offset * breadth * rough
        var d := rim[i]-center
        var strength := maxf(0.0,d.dot(strike)-plane+crush[i]*breadth)
        var exposed := 0.0
        if bed.damage>0 and strength>0 and d.dot(strike)>0.01:
            exposed = smoothstep(0.0,0.11,strength/breadth)
            rim[i] -= d*(strength/d.dot(strike))
        if bed.damage>0:
            # Small bruises on a second edge, followed by a broken corner.
            var bite := smoothstep(0.51,0.89,-d.normalized().dot(strike.orthogonal()))
            bite *= depth_cut*(0.092+0.36*maxf(0.0,lip[i]+chip[i]))
            if not bed.pockets.is_empty() or bed.reprise: bite *= 0.16
            rim[i] -= bite*d
            exposed = maxf(exposed,clampf(bite*7.0,0.0,1.0))
        spall.append(exposed)
        if rim[i].y>high:
            high_point = rim[i]
            high = rim[i].y
        depth.append(breadth * maxf(0.15, heel[i] + bottom[i] + rng.randf_range(-0.02, 0.02))
            * (0.73 if bed.twin else 1.0))
        rust.append(clampf(seam[i] + grit[i], 0.0, 1.0))
        var lip_height := smoothstep(0.055, 0.971, lip[i] + chip[i])
        skin.append(lip_height*(1.0-exposed))
        var terrace := step_a[i] + step_b[i]
        if host == 1:
            terrace = 0.065 + terrace * 0.41
        shelf.append((terrace + 0.054*lip_height) * breadth*(1.0-exposed))
        step_size.append(cleavage[i] + rng.randf_range(-0.036, 0.036))

func _point(p: Vector2, sink: float, rind: float, occlusion: float, face: float,
        oxidation: float, value: float) -> void:
    var fresh := 0.0
    var drop := 0.0
    if not under and rock.points.size()>0:
        var i := (rock.points.size()-1)%rim.size()
        fresh = spall[i]*smoothstep(0.60,0.96,(p-center).length()/maxf(0.01,(rim[i]-center).length()))
        if face>0.5: drop = 0.035*fresh
    if face>0.5:
        drop += bed.face_sign*0.012*bed.density(p)
    rock.point(bed.at(p, -sink-drop), Vector2(rind, occlusion), Vector2(sink, value),
        Color(oxidation, face, fresh, 1.0))

func _split() -> void:
    var n := rim.size()
    var rings := 31 if bed.odd else 23
    _point(center, 0.0, 0.0, 1.0, 1.0, 0.0, 1.0)
    for j in range(1, rings + 1):
        for i in n:
            var t := (j + (rng.randf_range(-0.32, 0.32) if j != rings else 0.0)) / rings
            var p := center.lerp(rim[i], t)
            var weather := smoothstep(0.80, 1.08, t) * (0.26 + 0.62 * rust[i] + 0.24 * skin[i])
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
    var hinge := _profile(13, 0.146, 0.078)
    var shear := _profile(10, 0.12, -0.035)
    var scuff := _profile(23, 0.47, 0.40)
    var extra := _profile(14, 0.075, 0.0)
    # A thin remaining step on the split side. Islands of rind turn up
    # to meet the light, then break into a wider exposed shelf beneath.
    for band in 2:
        for i in n:
            var dir := (rim[i] - center).normalized()
            var k := skin[i]
            var width := 0.002 + 0.017*k if band == 0 else 0.007 + 0.071*k
            var drop := 0.002 - 0.027*k if band == 0 else 0.009 - 0.034*k
            var p := rim[i] + dir * (width + rng.randf_range(-0.002,0.002)) * breadth
            var value := 0.89 - 0.22*k if band == 0 else 0.98
            _point(p, breadth*drop, 0.45+0.44*k, 0.95-0.18*k, 0.0, rust[i], value)
        rock.join(n, true)
    var num := rng.randi_range(2, 3) if host == 0 else rng.randi_range(1, 2)
    var bands := [0.0]
    for j in num:
        var t := float(j + 1 + rng.randf_range(-0.141,0.141)) / (num + 1)
        bands.append(t - 0.073)
        bands.append(t)
        bands.append(t + 0.064)
    bands.append(1.0)
    for j in range(bands.size()):
        var t: float = bands[j]
        var broken := _profile(rng.randi_range(12, 28), 0.034, 0.0)
        var break_tone := rng.randf_range(0.82, 1.11)
        var crevice := j % 3 == 2
        for i in n:
            var dir := (rim[i] - center).normalized()
            var level := t + (step_size[i] - 0.44) * sin(t * PI) * 0.72
            var active := clampf(scuff[i] + 0.28 + 7.0*broken[i], 0.0, 1.0)
            var inset := 0.0
            var shade := 1.0
            if crevice:
                inset -= 0.049 * active
                shade -= 0.66 * active
            if j == 0:
                level = clampf(hinge[i] * 0.58 + 0.082, 0.072, 0.17)
                inset += maxf(0, hinge[i]) * 0.54 + 0.060*skin[i]
            else:
                level = 0.16 + level * 0.84
                inset += shear[i] * level + extra[i] * (1.0 - level)
            inset += broken[i] * (0.52 if j == 0 else 1.0) + rng.randf_range(-0.012, 0.012)
            if host == 1:
                inset = inset * 0.58 + 0.051 * sin(PI * level)
            var step_out := shelf[i] * sin(level * PI * 0.76)
            var p := rim[i] + dir * (inset * breadth + step_out)
            var h := depth[i] * level
            var old := clampf(0.57 * rust[i] + 0.5 * scuff[i] + 0.24 * level, 0.0, 1.0)
            _point(p, h, old, shade, 0.0, rust[i], break_tone)
            if j == bands.size() - 1:
                base.append(p)
        rock.join(n, true)
    return base

## Join unequal courses on the reverse. Long strips all the way to a
## common summit would turn every chip into a radial pleat.
func _course(a: int, n: int, b: int, m: int) -> void:
    var i := 0
    var j := 0
    while i < n or j < m:
        rock.triangles.append(a + i % n)
        rock.triangles.append(b + j % m)
        if i < n and (i + 1) * m <= (j + 1) * n:
            i += 1
            rock.triangles.append(a + i % n)
        else:
            j += 1
            rock.triangles.append(b + j % m)

func _under(base: PackedVector2Array) -> void:
    var n := base.size()
    var grain := FastNoiseLite.new()
    grain.seed = rng.randi() & 0x7fffffff
    grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    grain.frequency = 2.45
    grain.fractal_octaves = 4
    var deep := rng.randf_range(0.39, 0.55)*(0.73 if bed.twin else 1.0)
    var axis := Vector2.from_angle(rng.randf() * TAU)
    var keel := center + axis * (0.13 * breadth)
    var strike := axis.rotated(rng.randf_range(0.81, 1.87))
    var old := rock.points.size() - n
    var count := n
    for ring in range(1, 10):
        var start := rock.points.size()
        var size := maxi(7, roundi(n * (1.0 - ring * 0.10) / (1.0 + ring * 0.39)))
        for j in size:
            var f := (j + rng.randf_range(-0.20, 0.20)) * float(n) / size
            var k := posmod(floori(f), n)
            var k2 := (k + 1) % n
            var t := 0.1 * (ring + rng.randf_range(-0.35, 0.35))
            var boundary := base[k].lerp(base[k2], f - floorf(f))
            var near := lerpf(depth[k], depth[k2], f - floorf(f))
            var p := boundary.lerp(keel, t)
            var v := (p - keel) / breadth
            var noise := grain.get_noise_2dv(v)
            var a := v.dot(axis)
            var b := v.dot(strike)
            var fault := smoothstep(-0.12, -0.052, a + noise * 0.12)
            var flake := smoothstep(0.18, 0.26, b + noise * 0.22)
            var split := (deep - maxf(0.0, absf(a - 0.13) - 0.29) * 0.18
                - 0.13 * absf(b + 0.14) + 0.058 * fault + 0.066 * flake + 0.083 * noise)
            var sink := lerpf(near, maxf(0.20, split) * breadth, smoothstep(0.0, 0.26, t))
            var stain := clampf(0.34 + 0.46 * noise + 0.18 * a, 0.0, 1.0)
            var shade := 0.89 + 0.10 * fault - 0.09 * flake + 0.09 * noise
            _point(p, sink, stain + 0.10, 0.96, 0.0, stain, shade)
        _course(old, count, start, size)
        old = start
        count = size
    var index := rock.points.size()
    _point(keel, breadth * (deep + 0.04), 0.44, 1.0, 0.0, 0.37, 0.97)
    for i in count:
        rock.triangles.append(old + i)
        rock.triangles.append(index)
        rock.triangles.append(old + (i + 1) % count)

func build() -> void:
    _outline()
    _split()
    var base := _edge()
    if bed.face_sign<0.0: rng.seed = rng.randi() ^ 0x346BE9
    under = true
    _under(base)
