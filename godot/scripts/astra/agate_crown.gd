## Botryoidal chalcedony. A tilted break intersects the three older
## lobes. On the high side, patches of younger growth still have their skin.
extends RefCounted

var lobes := PackedVector4Array()
var coat := PackedVector4Array()
var outlines := PackedVector3Array()
var side: float
var high: float
var slope: Vector2
var focus: Vector2

func _init(seed_v: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x7d960381
    side = -1.0 if rng.randf() < 0.5 else 1.0
    var wing := rng.randf_range(-0.18, 0.14)
    lobes.append(Vector4(-0.166 * side, -0.19, -0.165, rng.randf_range(0.762, 0.874)))
    lobes.append(Vector4(0.449 * side, wing, -0.055, rng.randf_range(0.42, 0.56)))
    lobes.append(Vector4(-0.259 * side, 0.385, -0.045, rng.randf_range(0.387, 0.536)))
    high = rng.randf_range(0.232, 0.279)
    slope = Vector2(side * rng.randf_range(-0.15, 0.08), rng.randf_range(0.15, 0.23))
    for lobe in lobes:
        outlines.append(Vector3(lobe.x, lobe.y, lobe.w))
    var largest := 0.0
    var n := rng.randi_range(6, 9)
    var veil := rng.randf_range(-0.36, 0.27)
    var main := rng.randf_range(0.16, 0.73)
    for i in n:
        var u := float(i) / (n - 1)
        var a := 0.33 + 1.86 * u + veil
        var dir := Vector2(side * cos(a), sin(a))
        var r := rng.randf_range(0.069, 0.124) + 0.137 * exp(-28.0 * (u-main) * (u-main))
        var root := dir * rng.randf_range(0.47, 0.73)
        var top := high + slope.dot(root)
        if r > largest:
            largest = r
            focus = root
        outlines.append(Vector3(root.x, root.y, r * 1.27))
        coat.append(Vector4(root.x, root.y, top - r * 0.12, r))
        for k in rng.randi_range(3, 6):
            var p := root + Vector2.from_angle(rng.randf_range(0.0, TAU)) * r * rng.randf_range(0.83, 1.34)
            var size := r * rng.randf_range(0.27, 0.68)
            coat.append(Vector4(p.x, p.y, high + slope.dot(p) - size * 0.23, size))

func cut(p: Vector2) -> float:
    var head := high + slope.dot(p)
    var front := -1.0
    for dome in lobes:
        var d := p - Vector2(dome.x, dome.y)
        var h := dome.w * dome.w - d.length_squared()
        if h > 0.0:
            front = maxf(front, dome.z + sqrt(h))
    var polished := minf(head, maxf(0.042, front))
    var exterior := polished
    for dome in coat:
        var d := p - Vector2(dome.x, dome.y)
        var x := d.length_squared()
        var r2 := dome.w * dome.w
        # The flank continues into a skirt tangent to the cap at 60°.
        # Even tiny buds outside the polished bench need a continuous
        # base. Cutting off each skirt at a fixed radius made tall steps.
        var bound := maxf(dome.w, (dome.z + 2.0 * dome.w - exterior + 0.025) * 0.57735027)
        if x < bound * bound:
            var lift := sqrt(r2 - x) if x < 0.75 * r2 else 2.0 * dome.w - 1.732051 * sqrt(x)
            var head_z := dome.z + lift
            var fillet := maxf(0.0, 0.025 - absf(exterior - head_z))
            exterior = maxf(exterior, head_z) + fillet * fillet * 10.0
    return exterior

func bind(mat: ShaderMaterial, palette: int) -> void:
    const TONES := ["88bdd9", "83c9c4", "aaa1d3", "b3c2c8"]
    for i in 3:
        mat.set_shader_parameter("nodule_" + str(i), lobes[i])
    mat.set_shader_parameter("botryoid", Color(TONES[palette]))
    mat.set_shader_parameter("bench", Vector3(slope.x, slope.y, high))
