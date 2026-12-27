## A sealed winter. Three families of fern ice advance and retreat in
## different planes inside the same clear pocket. Coordinates are measured
## in the section, before the studio transformation.
extends RefCounted

const Section := preload("res://scripts/astra/agate_section.gd")
const S := 512
var rng := RandomNumberGenerator.new()
var atlas := Image.create_empty(S * 2, S * 2, false, Image.FORMAT_RGBA8)
var centre: Vector2
var right: Vector2
var span: float
var layer: int
var lean: float
var target: int

func _init(seed_v: int, shape: Section) -> void:
    rng.seed = seed_v ^ 0x4ea2be38
    var src := Section.point(shape.peak)
    right = Vector2.from_angle(-shape.turn + rng.randf_range(-0.19, 0.19))
    var up := Vector2(-right.y, right.x)
    var hi := 0.0
    var lo := 0.0
    for i in Section.COUNT:
        if shape.age[i] < shape.depth * 0.42:
            continue
        var p := Section.point(i) - src
        if absf(p.dot(right)) < shape.depth * 0.28:
            hi = maxf(hi, p.dot(up))
            lo = minf(lo, p.dot(up))
    centre = src + up * (hi + lo) * 0.5
    span = maxf(1.33 * shape.depth, (hi - lo) * 1.18)
    var direction := 1.0 if rng.randf() > 0.5 else -1.0
    lean = rng.randf_range(0.31, 0.73) * direction
    # A dominant feather in front with finer crossed branches farther
    # back. The two shorter shoots start at the edge of the old wall.
    layer = 0
    _fern(Vector2(0.5 - lean * 0.56, 0.043) * S, Vector2.DOWN.rotated(-lean),
            S * rng.randf_range(0.99, 1.095), 10.1, 0.0, 0.91, 3)
    layer = 1
    var a := rng.randf_range(0.33, 0.79) * direction
    _fern(Vector2(0.5 + 0.41 * direction, 0.067) * S, Vector2.DOWN.rotated(a),
            S * 0.59, 5.18, 0.04, 0.94, 2)
    layer = 2
    _fern(Vector2(0.5 - direction * 0.47, 0.29) * S, Vector2.DOWN.rotated(-direction * 0.68),
            S * 0.56, 5.2, 0.06, 0.90, 2)
    _fern(Vector2(0.5 + direction * 0.45, 0.38) * S, Vector2.DOWN.rotated(direction * 0.39),
            S * 0.52, 4.3, 0.13, 0.99, 2)
    atlas.generate_mipmaps()

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("winter", true)
    mat.set_shader_parameter("internal", ImageTexture.create_from_image(atlas))
    mat.set_shader_parameter("frond", Vector4(centre.x, centre.y, right.x, right.y))
    mat.set_shader_parameter("snow_span", span)

func _fern(start: Vector2, axis: Vector2, length: float, width: float, birth: float, end: float, rank: int) -> void:
    if length < 2.1 or start.x < -5.0 or start.y < -5.0 or start.x > S + 5 or start.y > S + 5:
        return
    var count := clampi(roundi(length / (width * 3.9)), 3, 13)
    var p := start
    var heading := axis
    var angle := rng.randf_range(0.59, 0.98)
    var drift := rng.randf_range(-0.42, 0.42) / count
    var favoured := -1 if rng.randf() < 0.5 else 1
    for j in count:
        var u := float(j) / count
        var v := float(j + 1) / count
        heading = heading.rotated(drift + rng.randf_range(-0.055, 0.055))
        var tip := p + heading * length / count
        var t := lerpf(birth, end, u)
        var thick := width * (1.0 - 0.69 * u) * rng.randf_range(0.84, 1.19)
        var terminal := j == count - 1
        _needle(p, tip, thick, t, lerpf(birth, end, v), terminal)
        if rank == 3 and u < 0.435 and v >= 0.435:
            # The ice recedes from the tip. Leave the badge on a junction
            # of the central shaft which survives the entire cycle.
            var shaft := p / S - Vector2(0.5, 0.5)
            target = Section.index(centre + span * (right * shaft.x + Vector2(-right.y, right.x) * shaft.y))
        if rank > 0 and j < count - 1 and j > 0:
            var tooth := length * minf(0.46, (1.0 - u) * 0.87) * (0.62 + 0.33 * sin(PI * u))
            for sign_i in [-1, 1]:
                if rng.randf() < (0.18 if sign_i == favoured else 0.33):
                    continue
                var branch := heading.rotated(float(sign_i) * (angle + rng.randf_range(-0.067, 0.067)))
                var arm := tooth * rng.randf_range(0.64, 1.17) * (1.0 if sign_i == favoured else 0.7)
                var finish := minf(1.0, t + (0.86 - 0.33 * u) * arm / length)
                if rank == 1:
                    _needle(p, p + branch * arm, maxf(0.71, thick * 0.59), t, finish, true)
                else:
                    _fern(p, branch, arm, maxf(thick * 0.68, 1.03), t, finish, rank - 1)
        p = tip

func _needle(p: Vector2, q: Vector2, width: float, t0: float, t1: float, terminal: bool) -> void:
    var dir := (q - p).normalized()
    var perp := Vector2(-dir.y, dir.x)
    var extent := p.distance_to(q)
    if extent < 0.01:
        return
    var off := Vector2i((layer & 1) * S, (layer >> 1) * S)
    var left := maxi(2, floori(minf(p.x, q.x) - width))
    var end_x := mini(S - 2, ceili(maxf(p.x, q.x) + width + 1.0))
    var low := maxi(2, floori(minf(p.y, q.y) - width))
    var end_y := mini(S - 2, ceili(maxf(p.y, q.y) + width + 1.0))
    for y in range(low, end_y):
        for x in range(left, end_x):
            var delta := Vector2(x, y) - p
            var h := delta.dot(dir)
            var across := delta.dot(perp)
            var u := clampf(h / extent, 0.0, 1.0)
            var distance := maxf(absf(across), maxf(-h, h - extent))
            var radius := width * (1.0 - u * 0.19)
            if terminal:
                radius *= clampf(1.71 * (1.0 - u), 0.0, 1.0)
            var coverage := clampf(radius + 0.48 - distance, 0.0, 1.0)
            if coverage < 0.01:
                continue
            var id := Vector2i(x, y) + off
            if atlas.get_pixelv(id).r > coverage:
                continue
            # Premultiply growth time and the transverse facet direction so
            # that even a subpixel crystal keeps both after mip filtering.
            var ridge := absf(across) / maxf(radius, 0.1)
            var bevel := 0.45 + 0.39 * smoothstep(0.26, 0.82, ridge)
            var slope := perp * signf(across) * bevel + dir * 0.14 * (1.0 - u)
            atlas.set_pixelv(id, Color(coverage, coverage * lerpf(t0, t1, u),
                    coverage * (0.5 + 0.5 * slope.x), coverage * (0.5 + 0.5 * slope.y)))
