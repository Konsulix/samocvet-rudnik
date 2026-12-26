## Two reliefs share a fractured silhouette. A cut through the chalcedony
## can be steeper than the polished window, or end in a pocket of quartz.
extends RefCounted

const Section := preload("res://scripts/astra/agate_section.gd")
const N := Section.N
const COUNT := Section.COUNT
const DX := Section.DX

var s: Section
var rng := RandomNumberGenerator.new()
var cavity: float
var polish: float
var lava := PackedVector3Array()
var faults := PackedVector3Array()
var back_planes := PackedVector3Array()
var edge := PackedFloat32Array()
var top := PackedFloat32Array()
var base := PackedFloat32Array()
var join_z := PackedFloat32Array()
var condition := PackedVector2Array()
var field: ImageTexture
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var data := PackedVector2Array()
var indices := PackedInt32Array()
var ids := PackedInt32Array()
var border := {}

func _init(seed_v: int, shape: Section, hollow: float) -> void:
    s = shape
    cavity = hollow * s.depth
    rng.seed = seed_v ^ 0x3a1c8b7
    polish = 0.1 + pow(rng.randf(), 0.65) * 0.90
    _relief()
    _mesh()

func _breaks(heel: Vector2) -> void:
    var span := Vector2(0.89, 0.83)
    match s.form:
        "rift": span = Vector2(1.02, s.aspect.y + 0.21)
        "twins": span = Vector2(1.00, 0.62)
        "shelf": span = Vector2(1.01, 0.61)
        "spire": span = s.aspect * Vector2(1.04, 0.87)
    var centre := heel * rng.randf_range(0.16, 0.35) + s.offset * 0.59
    var turns := rng.randi_range(7, 11)
    for i in turns:
        var a := TAU * (i + rng.randf_range(-0.31, 0.31)) / turns
        var n := Vector2.from_angle(a)
        var r := (n * span).length() * rng.randf_range(0.72, 1.07) + centre.dot(n)
        lava.append(Vector3(n.x, n.y, r))
        var slope := n * rng.randf_range(0.49, 1.44)
        back_planes.append(Vector3(slope.x, slope.y, 0.45 + r * slope.length()))
    var under := Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.11, 0.43)
    back_planes.append(Vector3(under.x, under.y, rng.randf_range(0.66, 0.89)))
    if s.form == "rift":
        faults.append(Vector3(1.0, rng.randf_range(-0.40, 0.40), rng.randf_range(0.67, 0.92)))
        faults.append(Vector3(-1.0, rng.randf_range(-0.55, 0.41), rng.randf_range(0.74, 0.94)))
    else:
        var strike := atan2(heel.y, heel.x) + rng.randf_range(-0.95, 0.95)
        var n := Vector2.from_angle(strike)
        faults.append(Vector3(n.x, n.y, (n * span).length() * rng.randf_range(0.88, 1.31)))
    var count := rng.randi_range(1, 3)
    for i in count:
        var n := Vector2.from_angle(rng.randf_range(0.0, TAU))
        faults.append(Vector3(n.x, n.y, (n * span).length() * rng.randf_range(0.94, 1.36)))

func _relief() -> void:
    var heel := Vector2.DOWN.rotated(-s.turn + rng.randf_range(-0.61, 0.61))
    _breaks(heel)
    edge.resize(COUNT)
    top.resize(COUNT)
    base.resize(COUNT)
    join_z.resize(COUNT)
    condition.resize(COUNT)
    var slab := PackedFloat32Array()
    slab.resize(4 * COUNT)
    var noise := s.noise
    var sweep := Vector2.from_angle(rng.randf_range(0.0, TAU))
    var width := rng.randf_range(0.085, 0.28)
    var bow := rng.randf_range(0.052, 0.14)
    var rise := rng.randf_range(0.19, 0.32)
    var hollow_depth := rng.randf_range(0.34, 0.53)
    for ix in COUNT:
        var p := Section.point(ix)
        var x := p.x
        var y := p.y
        var w := s.wall[ix]
        var d := 2.0
        for plane in lava:
            d = minf(d, plane.z - plane.x * x - plane.y * y)
        var shore := smoothstep(-0.54, 0.91, p.dot(heel))
        var envelope := maxf(d, w + 0.047 + shore * width)
        if envelope < -0.15:
            edge[ix] = envelope
            continue
        var macro := noise.get_noise_2d(58.1 + x * 3.2, y * 3.2)
        var joint := noise.get_noise_2d(18.9 + x * 7.3, y * 7.3)
        var grit := noise.get_noise_2d(x * 29.0, y * 29.0)
        var block := 0.17 * macro + 0.096 * joint + 0.047 * grit
        var split := 2.0
        for plane in faults:
            split = minf(split, plane.z - plane.x * x - plane.y * y)
        var rim := minf(envelope + block * 0.79, split + 0.032 * joint + 0.023 * grit)
        rim = minf(rim, 1.43 - maxf(absf(x), absf(y)) + 0.084 * joint)
        edge[ix] = rim
        var seam := -0.225 + 0.16 * p.dot(sweep) + 0.85 * block
        join_z[ix] = seam
        var underside := -2.0
        for plane in back_planes:
            underside = maxf(underside, plane.x * x + plane.y * y - plane.z)
        var saw := noise.get_noise_2d(74.5 + x * 1.81, y * 1.81)
        var rough := 0.105 * macro + 0.092 * joint + 0.054 * grit + 0.085 * absf(saw)
        var shoulder := rise - bow * p.length_squared() + 0.067 * p.dot(sweep)
        var front := shoulder + (0.008 + 0.034 * polish) * saw + 0.0025 * joint
        var basalt := -0.035 + 0.17 * saw + 0.082 * p.dot(heel) + 0.94 * rough
        var bevel := w + 0.57 * block
        var chipped := 1.0 - smoothstep(-0.018, 0.13, bevel)
        var cut := minf(front, 0.096 + 0.95 * bevel + 0.46 * rough)
        var weather := 1.0 - smoothstep(-0.052, 0.02, w)
        var window := lerpf(cut, basalt, weather)
        var age := s.age[ix]
        # An open, steep lip into the last space left by the deposits.
        var basin := smoothstep(cavity - 0.027, cavity + 0.17 * s.depth + 0.015, age)
        if basin > 0.0:
            window = lerpf(window, front - hollow_depth + rough, basin)
        var level := minf(window, seam + 2.32 * rim)
        level = maxf(level, seam + 0.07 * rim)
        var rear := maxf(underside + rough, seam - 1.75 * rim)
        rear = minf(rear, seam - 0.19 * rim)
        top[ix] = level
        base[ix] = rear
        condition[ix] = Vector2(chipped, clampf(0.68 + 0.35 * joint - 0.52 * split, 0.0, 1.0))
        var off := ix * 4
        slab[off] = age
        slab[off + 1] = level
        slab[off + 2] = rear
        slab[off + 3] = w
    var atlas := Image.create_from_data(N, N, false, Image.FORMAT_RGBAF, slab.to_byte_array())
    atlas.convert(Image.FORMAT_RGBAH)
    field = ImageTexture.create_from_image(atlas)

func _mesh() -> void:
    ids.resize(COUNT)
    ids.fill(-1)
    var frame := s.basis
    var hz := 2.0 * DX
    for i in range(N + 1, COUNT - N - 1):
        if edge[i] <= 0.0:
            continue
        ids[i] = verts.size()
        var p := Section.point(i)
        var fn := Vector3(top[i - 1] - top[i + 1], top[i - N] - top[i + N], hz)
        var bn := Vector3(base[i + 1] - base[i - 1], base[i + N] - base[i - N], -hz)
        verts.append(frame * Vector3(p.x, p.y, top[i]))
        verts.append(frame * Vector3(p.x, p.y, base[i]))
        normals.append(frame * fn.normalized())
        normals.append(frame * bn.normalized())
        data.append(Vector2(1.0, condition[i].x))
        data.append(Vector2(-1.0, condition[i].y))
    for k in COUNT - N - 1:
        var a := ids[k]
        var b := ids[k + N]
        var c := ids[k + N + 1]
        var d := ids[k + 1]
        if (a | b | c | d) >= 0:
            _pair(a, b, d)
            _pair(d, b, c)
        elif a + b + c + d > -4:
            _rim_triangle(k, k + N, k + 1)
            _rim_triangle(k + 1, k + N, k + N + 1)

func _pair(a: int, b: int, c: int) -> void:
    indices.append(a)
    indices.append(b)
    indices.append(c)
    indices.append(c + 1)
    indices.append(b + 1)
    indices.append(a + 1)

func _rim_triangle(a: int, b: int, c: int) -> void:
    var count := int(ids[a] >= 0) + int(ids[b] >= 0) + int(ids[c] >= 0)
    if count == 0:
        return
    if count == 3:
        _pair(ids[a], ids[b], ids[c])
        return
    # Rotate the exceptional corner to a. Split vertices at the crease
    # share their exact position, but each side gets its own normal.
    var single := count == 1
    if (ids[a] >= 0) != single:
        if (ids[b] >= 0) == single:
            var prev := a
            a = b
            b = c
            c = prev
        else:
            var prev := a
            a = c
            c = b
            b = prev
    var ab := _hit(a, b)
    var ac := _hit(a, c)
    if single:
        _pair(ids[a], ab, ac)
    else:
        _pair(ab, ids[b], ids[c])
        _pair(ab, ids[c], ac)

func _hit(i: int, j: int) -> int:
    var key := mini(i, j) * COUNT + maxi(i, j)
    if border.has(key):
        return border[key]
    var t := edge[i] / (edge[i] - edge[j])
    var xy := Section.point(i).lerp(Section.point(j), t)
    var p := s.basis * Vector3(xy.x, xy.y, lerpf(join_z[i], join_z[j], t))
    var a := ids[i] if ids[i] >= 0 else ids[j]
    var k := verts.size()
    for side in 2:
        verts.append(p)
        normals.append(normals[a + side])
        data.append(Vector2(1 - 2 * side, 1.0))
    border[key] = k
    return k

func add(root: Node3D, material: ShaderMaterial) -> void:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = data
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    mesh.surface_set_material(0, material)
    var stone := MeshInstance3D.new()
    stone.name = "Vesicle"
    stone.mesh = mesh
    root.add_child(stone)

func target(ix: int) -> Array:
    var id := ids[ix]
    if id < 0:
        id = ids[s.peak]
    return [verts[id], normals[id]]
