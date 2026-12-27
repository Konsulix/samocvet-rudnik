## Secondary fossils and small pyrite inclusions share the plane of the
## main frond. Pick a gap in its actual silhouette before cutting the host.
extends RefCounted

const Surface = preload("res://scripts/astra/fern_surface.gd")
const Bedding = preload("res://scripts/astra/fern_bedding.gd")

var relief := Surface.new()
var bed: Bedding
var rng: RandomNumberGenerator
var site: Vector2
var size: float
var towards: Vector2
var pin: Vector3

func _init(strata: Bedding, random: RandomNumberGenerator) -> void:
    bed = strata
    rng = random

func r(a: float, b: float) -> float:
    return rng.randf_range(a, b)

func _place(fraction: float) -> void:
    var hull := Geometry2D.convex_hull(bed.widths)
    var bounds := Rect2(hull[0], Vector2.ZERO)
    for p in hull:
        bounds = bounds.expand(p)
    var center := bounds.get_center()
    var extent := maxf(bounds.size.x, bounds.size.y)
    size = extent * 0.5 * fraction
    var sample := PackedVector2Array()
    for i in range(0, bed.widths.size(), 12):
        sample.append(bed.widths[i])
        sample.append(bed.widths[i + 1])
        if bed.widths[i].distance_squared_to(bed.widths[i+1]) > 0.0064:
            sample.append(bed.widths[i].lerp(bed.widths[i+1], 0.5))
    var best := INF
    var required := size * 1.12 + 0.023
    var forbidden := required * required
    var phase := r(0.0, TAU)
    for i in 23:
        var ray := Vector2.from_angle(phase + TAU * i / 23.0)
        var support := 0.0
        for p in hull:
            support = maxf(support, (p - center).dot(ray))
        for j in 8:
            # The last site is guaranteed clear by the support plane.
            var dist := support * (0.22 + j * 0.147) + size * 0.50
            if j == 7:
                dist = support + required + 0.01
            var pos := center + ray * dist
            var nearest := INF
            for point in sample:
                nearest = minf(nearest, point.distance_squared_to(pos))
                if nearest < forbidden:
                    break
            if nearest < forbidden:
                continue
            var space := sqrt(nearest) - size
            var margin := INF
            for k in range(1, hull.size()):
                var foot := Geometry2D.get_closest_point_to_segment(pos, hull[k-1], hull[k])
                margin = minf(margin, pos.distance_to(foot))
            if not Geometry2D.is_point_in_polygon(pos, hull):
                margin = -margin
            var score := absf(space - 0.066)
            score += maxf(size - margin, 0.0) * 0.85 + r(0.0, 0.068)
            if score < best:
                best = score
                site = pos
    towards = site.direction_to(center).rotated(r(-0.74, 0.74))

func _xy(x: float, y: float) -> Vector2:
    return site + (towards * y + towards.orthogonal() * x) * size

func _next(i: int, columns: int) -> void:
    if i == 0:
        return
    relief.join(columns)
    var n := relief.points.size()
    for pos in [n - 2*columns, n - columns - 1, n - columns, n - 1]:
        var v := relief.points[pos]
        bed.widths.append(Vector2(v.x, v.y))

func _wing(hand: float, front: bool) -> void:
    var height := r(0.212, 0.44) if front else r(-0.38, -0.164)
    var offset := 0.076 if front else -0.057
    var length := r(0.918, 1.019) if front else r(0.803, 0.925)
    var width := r(0.097, 0.115) if front else r(0.102, 0.136)
    var color := Color(0.64 if front else 0.44, r(0.22, 0.76), 0.5, 1.0)
    for i in 25:
        var t := i / 24.0
        var mid := lerpf(offset, height, t) + 0.043 * sin(t*PI)
        var breadth := width * (0.26 + 0.76 * smoothstep(0.0, 0.32, t))
        breadth *= pow(maxf(0.0001, 1.0 - pow(t, 3.2)), 0.51)
        for u: float in [-1.0, -0.82, -0.36, 0.14, 0.61, 0.88, 1.0]:
            var p := _xy(hand * (0.022 + length*t - 0.032*u), mid + u*breadth)
            var h := size * (0.009 + 0.011 * (1.0-u*u) + 0.003*cos(33.0*t))
            relief.point(bed.at(p, h), Vector2(u,t), Vector2(1.0,hand), color)
        _next(i, 7)

func _body(x: float, a: float, b: float, width: float, height: float, kind: int) -> void:
    var stain := Color(r(0.21, 0.79), 0.54, 0.63)
    var count := 36 if kind == 2 else 11
    for i in count + 1:
        var t := float(i) / count
        var y := lerpf(a, b, t)
        var radius := width * pow(maxf(0.01, sin(PI*t)), 0.43)
        var mid := x
        if kind == 2:
            mid += 0.097 * (1.0-t)*(1.0-t)
            radius = width * (0.73 + 0.23 * t + 0.12 * cos(18.0*PI*t))
        for u: float in [-1.0, -0.68, -0.23, 0.12, 0.60, 1.0]:
            var p := _xy(mid + radius * u, y)
            var z := size * (0.008 + height * (0.24 + 0.76 * sqrt(1.0-u*u)) * radius / width)
            relief.point(bed.at(p, z), Vector2(u, t), Vector2(kind, 0.0), stain)
        _next(i, 6)

func damselfly() -> void:
    _place(r(0.212, 0.264))
    for sign_i in [-1, 1]:
        _wing(float(sign_i), false)
        _wing(float(sign_i), true)
        for k in 3:
            var leg := Vector2(sign_i, k - 1.0)
            var bend := Vector2(sign_i * r(0.113, 0.188), leg.y * r(0.043, 0.102))
            var end := bend + Vector2(sign_i * r(0.038, 0.086), leg.y * r(0.12, 0.19) - 0.06)
            for i in 3:
                var mid := bend
                if i == 0: mid = Vector2(0,leg.y * 0.05)
                if i == 2: mid = end
                for u in [-1.0, 1.0]:
                    var p := _xy(mid.x + float(u)*0.007, mid.y + float(u)*0.010)
                    relief.point(bed.at(p, 0.007), Vector2(0.6, 0.21), Vector2(2, 0), Color.WHITE)
                _next(i, 2)
    _body(0.0, -0.98, 0.01, 0.038, 0.048, 2)
    _body(0.0, -0.126, 0.144, 0.083, 0.089, 3)
    _body(0.0, 0.106, 0.241, 0.078, 0.077, 3)
    _body(-0.061, 0.128, 0.227, 0.054, 0.081, 4)
    _body(0.061, 0.128, 0.227, 0.054, 0.081, 4)
    pin = bed.at(site, 0.095*size)

## A granular pocket of cubes with independently missing corners. Each
## narrow bevel is a real reflecting face, even when seen from the edge.
func _cube(p: Vector2, radius: float, spin: Basis) -> void:
    var center := bed.at(p, r(-0.45, 0.075) * radius)
    var cut := r(0.135, 0.39)
    var tone := r(0.21, 0.92)
    var extent := Vector3(radius, radius*r(0.80, 1.10), radius*r(0.89, 1.12))
    var facet := [Vector2(1.0,1.0-cut), Vector2(1.0-cut,1.0), Vector2(cut-1.0,1.0),
        Vector2(-1,1.0-cut), Vector2(-1,cut-1.0), Vector2(cut-1.0,-1),
        Vector2(1.0-cut,-1), Vector2(1,cut-1.0)]
    for i in 3:
        for sign_f: float in [-1.0, 1.0]:
            var begin := relief.points.size()
            var face := Color(tone, r(0.05, 0.95), r(0.55, 1.0))
            for uv: Vector2 in facet:
                var v := Vector3.ZERO
                v[i] = sign_f
                v[(i+1) % 3] = uv.x
                v[(i+2) % 3] = uv.y
                var q := center + spin * (v * extent)
                relief.point(q, uv, Vector2(5.0, sign_f), face)
            for k in range(1, 7):
                relief.triangles.append(begin)
                relief.triangles.append(begin+k)
                relief.triangles.append(begin+k+1)
    for i in 8:
        var corner := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
        for k in 3:
            var v := corner
            v[k] *= 1.0 - cut
            relief.triangles.append(relief.points.size())
            relief.point(center + spin * (v*extent), Vector2.ZERO, Vector2(6.0, 0.0), Color(tone, 0.51, 0.88))
    var arm := Vector2(radius, 0.0)
    var cross_arm := Vector2(0.0, radius)
    bed.impression(p - arm - cross_arm, p + arm - cross_arm, p-arm+cross_arm, p+arm+cross_arm)

func pocket() -> void:
    _place(r(0.165, 0.223))
    var orientation := Basis.from_euler(Vector3(r(-0.88, 0.82), r(-0.63, 0.83), r(-PI, PI)))
    var radius := 0.256 * size
    _cube(site, radius, orientation)
    for i in rng.randi_range(12, 21):
        var t := r(-0.93, 0.91)
        var p := _xy(t, r(-0.31, 0.35) + 0.34*t*t)
        var small := radius * r(0.32, 0.86) * (1.03 - 0.48 * absf(t))
        var relative := Basis.from_euler(Vector3(r(-0.78, 0.70), r(-0.68, 0.67), r(-1.16, 1.21)))
        _cube(p, small, relative * orientation)
    for i in rng.randi_range(35, 56):
        var t := r(-1.038, 1.038)
        var p := _xy(t, r(-0.43, 0.39) + 0.31*t*t)
        _cube(p, r(0.10, 0.29) * radius, orientation)
    pin = bed.at(site, radius)
