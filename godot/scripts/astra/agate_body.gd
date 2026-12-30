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
var facets := PackedVector4Array()
var steps := PackedFloat32Array()
var slope_axis: Vector2
var strike: float
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var data := PackedVector2Array()
var surface := PackedVector2Array()
var indices := PackedInt32Array()
var ids := PackedInt32Array()
var border := {}
var integrity: int
var matrix: String
var contact := PackedFloat32Array()
var thickness := PackedVector2Array()
var rock_volume := 0.0
var silica_volume := 0.0
var silica_faces := PackedVector3Array()
var rock_faces := PackedVector3Array()
var bounds: AABB

func _init(seed_v: int, shape: Section, hollow: float, integ := 100, kind := "medium", small := false) -> void:
    s = shape
    integrity = integ
    matrix = kind
    cavity = hollow * s.depth
    rng.seed = seed_v ^ 0x3a1c8b7
    polish = 0.1 + pow(rng.randf(), 0.65) * 0.90
    var stride := 4 if small else 1
    _relief(stride)
    _mesh(stride)

func _breaks(heel: Vector2) -> void:
    var span := Vector2(0.89, 0.83)
    match s.form:
        "rift": span = Vector2(1.02, s.aspect.y + 0.21)
        "twins": span = Vector2(1.00, 0.62)
        "shelf": span = Vector2(1.01, 0.61)
        "spire": span = s.aspect * Vector2(1.04, 0.87)
        "crown": span = Vector2(0.94, 0.90)
    var centre := heel * rng.randf_range(0.16, 0.35) + s.offset * 0.59
    var turns := rng.randi_range(6, 9)
    for i in turns:
        var a := TAU * (i + rng.randf_range(-0.31, 0.31)) / turns
        var n := Vector2.from_angle(a)
        var r := (n * span).length() * rng.randf_range(0.81, 1.12) + centre.dot(n)
        lava.append(Vector3(n.x, n.y, r))
        var slope := n * rng.randf_range(0.53, 1.30)
        back_planes.append(Vector3(slope.x, slope.y, 0.30 + r * slope.length()))
    var under := Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.11, 0.43)
    back_planes.append(Vector3(under.x, under.y, rng.randf_range(0.66, 0.89)))
    if s.form == "rift":
        var extra := 0.14 if not s.braid.is_empty() else 0.0
        faults.append(Vector3(1.0, rng.randf_range(-0.40, 0.40), rng.randf_range(0.67, 0.92) + extra))
        faults.append(Vector3(-1.0, rng.randf_range(-0.55, 0.41), rng.randf_range(0.74, 0.94) + extra))
    else:
        var n := heel.rotated(rng.randf_range(-0.95, 0.95))
        faults.append(Vector3(n.x, n.y, (n * span).length() * rng.randf_range(0.88, 1.31)))
    var count := rng.randi_range(1, 3)
    for i in count:
        var n := Vector2.from_angle(rng.randf_range(0.0, TAU))
        faults.append(Vector3(n.x, n.y, (n * span).length() * rng.randf_range(0.94, 1.36)))
    slope_axis = Vector2.from_angle(rng.randf_range(0.0, TAU))
    strike = rng.randf_range(-0.36, 0.36)

# Dissolution rounds the interface, even where individual silica laminae
# are extremely jagged. Two separable box passes keep the lobes distinct.
static func _smooth(values: PackedFloat32Array, radius: int) -> PackedFloat32Array:
    var a := values.duplicate()
    var b := values.duplicate()
    var mul := 1.0 / (2 * radius + 1)
    for row in N:
        var total := 0.0
        var k := row * N
        for j in 2 * radius:
            total += values[k + j]
        for j in range(radius, N - radius):
            total += values[k + j + radius]
            a[k + j] = total * mul
            total -= values[k + j - radius]
    for col in N:
        var total := 0.0
        for j in 2 * radius:
            total += a[col + j * N]
        for j in range(radius, N - radius):
            total += a[col + (j + radius) * N]
            b[col + j * N] = total * mul
            total -= a[col + (j - radius) * N]
    return b

func _connected(stride: int) -> void:
    var main := s.peak
    if stride>1:
        # A small section retains its full band field. Only the mesh is
        # coarser. Keep the connected component in that same sampling grid.
        var peak := Vector2i(main % N, main / N).snapped(Vector2i.ONE * stride)
        main = peak.y * N + peak.x
    if edge[main] <= 0.0:
        for y in range(0, N, stride):
            for x in range(0, N, stride):
                var k := y * N + x
                if edge[k] > edge[main]:
                    main = k
    var reached := PackedByteArray()
    reached.resize(COUNT)
    var pending := PackedInt32Array([main])
    reached[main] = 1
    var offsets := [-stride, stride, N*stride, -N*stride]
    var at := 0
    while at < pending.size():
        var i := pending[at]
        at += 1
        for offset in offsets:
            var j := i + int(offset)
            if not reached[j] and edge[j] > 0.0:
                pending.append(j)
                reached[j] = 1
    for i in COUNT:
        if not reached[i] and edge[i] > 0.0:
            edge[i] = -DX

func _cleavage(p: Vector2) -> Vector2:
    # Two nearest centres determine the pair of fracture planes visible
    # across a joint. The weathering follows the newly exposed ledges.
    var close := INF
    var second := INF
    var a := 0
    var b := 0
    for j in facets.size():
        var plane := facets[j]
        var x := plane.x - p.x
        var y := plane.y - p.y
        var distance := x * x + y * y
        if distance < close:
            b = a
            second = close
            a = j
            close = distance
        elif distance < second:
            b = j
            second = distance
    var u := facets[a]
    var v := facets[b]
    var a_z := steps[a] + (p.x - u.x) * u.z + (p.y - u.y) * u.w
    var b_z := steps[b] + (p.x - v.x) * v.z + (p.y - v.y) * v.w
    var chip := smoothstep(0.0, 0.039, second - close)
    var ledge := lerpf(0.5 * (a_z + b_z), a_z, chip)
    var cut := maxf(-0.15, minf(0.15, ledge)) - 0.028 * (1.0 - chip)
    return Vector2(cut, (0.41 + 0.76 * u.z + 0.63 * u.w + 1.53 * steps[a]) * chip)

func _relief(stride: int) -> void:
    var heel := Vector2.DOWN.rotated(-s.turn + rng.randf_range(-0.61, 0.61))
    _breaks(heel)
    edge.resize(COUNT)
    top.resize(COUNT)
    base.resize(COUNT)
    join_z.resize(COUNT)
    condition.resize(COUNT)
    contact.resize(COUNT)
    var slab := PackedFloat32Array()
    slab.resize(4 * COUNT)
    var noise := s.noise
    var sweep := Vector2.from_angle(rng.randf_range(0.0, TAU))
    var width := rng.randf_range(0.095, 0.28)
    var bow := rng.randf_range(0.052, 0.14)
    var rise := rng.randf_range(0.19, 0.32)
    var hollow_depth := rng.randf_range(0.34, 0.53)
    var loose := matrix == "none"
    var broad := matrix == "wide"
    var compact := matrix == "compact"
    var low := _smooth(_smooth(s.wall, 3), 3)
    var weather_axis := Vector2.from_angle(rng.randf_range(0.0, TAU))
    var fracture := FastNoiseLite.new()
    fracture.seed = rng.randi() & 0x7fffffff
    fracture.frequency = rng.randf_range(0.95, 1.65)
    fracture.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    fracture.fractal_type = FastNoiseLite.FRACTAL_NONE
    var count := rng.randi_range(13, 22)
    for i in count:
        var centre := Vector2.from_angle(2.40 * i + strike) * (1.26 * sqrt(float(i) / count))
        centre += Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
        facets.append(Vector4(centre.x, centre.y, rng.randf_range(-0.32, 0.26), rng.randf_range(-0.32, 0.31)))
        steps.append(rng.randf_range(-0.066, 0.059))
    for ix in COUNT:
        var p := Section.point(ix)
        var x := p.x
        var y := p.y
        var w := lerpf(low[ix], s.wall[ix], 0.088)
        var d := 2.0
        for plane in lava:
            d = minf(d, plane.z - plane.x * x - plane.y * y)
        var shore := smoothstep(-0.54, 0.91, p.dot(heel))
        var envelope := maxf(d, w + 0.086 + shore * width)
        if compact:
            envelope = minf(envelope, w + 0.095 + 0.093 * shore)
        elif broad:
            envelope += 0.029 + 0.046 * shore
        elif loose:
            envelope = w + 0.008
        if envelope < -0.15:
            edge[ix] = envelope
            continue
        var macro := noise.get_noise_2d(58.1 + x * 3.2, y * 3.2)
        var joint := noise.get_noise_2d(18.9 + x * 7.3, y * 7.3)
        var grit := noise.get_noise_2d(x * 29.0, y * 29.0)
        var table := _cleavage(p + Vector2(macro, joint) * 0.047)
        var block := 0.045 * macro + 0.023 * joint + 0.014 * grit
        var split := 2.0
        for plane in faults:
            split = minf(split, plane.z - plane.x * x - plane.y * y)
        var rim := minf(envelope + block, split + 0.012 * joint + 0.009 * grit)
        if loose:
            rim = envelope + 0.39 * block
        if s.form == "vent":
            # A natural fault may graze the lip but must not cut
            # through the last thin arch of a pristine tube.
            rim = maxf(rim, 0.205 - s.throat[ix])
            rim = minf(rim, s.throat[ix] - 0.029 + 0.009 * grit)
        rim = minf(rim, 1.43 - maxf(absf(x), absf(y)) + 0.022 * joint)
        edge[ix] = rim
        var seam := -0.21 + 0.108 * p.dot(sweep) + 0.48 * block + 0.39 * table.x
        join_z[ix] = seam
        var underside := -2.0
        for plane in back_planes:
            underside = maxf(underside, plane.x * x + plane.y * y - plane.z)
        var saw := noise.get_noise_2d(74.5 + x * 1.81, y * 1.81)
        var old := smoothstep(-0.46, 0.52, p.dot(weather_axis) + 0.29 * saw)
        var rough := (0.038 * macro + 0.023 * joint + 0.015 * grit + 0.022 * absf(saw)) * (0.27 + old)
        var fault := p.dot(slope_axis) - strike + 0.13 * macro + 0.046 * joint
        underside += 0.115 * smoothstep(-0.04, 0.024, fault) - 0.079 * smoothstep(0.15, 0.18, fault)
        underside -= 0.84 * table.x
        var shoulder := rise - bow * p.length_squared() + 0.067 * p.dot(sweep)
        var front := shoulder + (0.006 + 0.021 * polish) * fracture.get_noise_2d(x,y) + 0.00065 * joint
        var basalt := -0.018 + 0.045 * saw + 0.082 * p.dot(heel) + rough + 0.91 * table.x
        basalt += 0.062 * smoothstep(-0.014, 0.035, fault)
        var bevel := w + 0.24 * block
        var chipped := 1.0 - smoothstep(-0.018, 0.13, bevel)
        var cut := minf(front, 0.127 + 0.94 * bevel + 0.39 * rough)
        var weather := 1.0 - smoothstep(-0.095, 0.028, w)
        var window := lerpf(cut, basalt, weather)
        var age := s.age[ix]
        if s.crown and w > -0.12:
            var buds := s.crown.cut(p)
            var contact := smoothstep(-0.113, 0.167, w)
            var skin := buds + 0.018 * saw + 0.0011 * joint
            window = lerpf(window, skin, contact)
        if not s.braid.is_empty():
            var lane := s.braid[ix]
            var cut_a := 0.159 + lane.z - 0.094 * lane.x * lane.x
            var cut_b := 0.159 + lane.w - 0.094 * lane.y * lane.y
            var crest := maxf(maxf(cut_a, cut_b), 0.072 + 0.36 * rough)
            window = lerpf(window, crest + 0.009 * saw, smoothstep(0.01, 0.102, w))
        # An open, steep lip into the last space left by the deposits.
        var basin := smoothstep(cavity - 0.027, cavity + 0.17 * s.depth + 0.015, age)
        if basin > 0.0:
            window = lerpf(window, front - hollow_depth + rough, basin)
        var level := minf(window, seam + (3.4 if s.crown else 1.82) * rim)
        level = maxf(level, seam + 0.041 * rim - 0.33 * basin)
        var rear := maxf(underside + rough, seam - 1.52 * rim)
        if broad:
            rear = maxf(underside - 0.094 + rough, seam - 1.94 * rim)
        elif compact:
            rear = lerpf(seam, rear, 0.64)
        elif loose:
            # The free nodule has a convex, unworn heel, continuous
            # with the polished face. There is no remnant of lava.
            var shell := sqrt(maxf(0.0, w)) * 0.62
            rear = maxf(seam - shell - 0.036 * macro, seam - 2.8 * rim)
            level = minf(seam + 2.64 * rim, maxf(cut, seam + 0.2 * rim))
        rear = minf(rear, seam - 0.19 * rim)
        rear = minf(rear, level - minf(0.13, rim))
        top[ix] = level
        base[ix] = rear
        var fresh := 0.44 * (1.0 - old) + 0.86 * table.y + 0.12 * joint
        condition[ix] = Vector2(chipped, clampf(fresh, 0.0, 1.0))
        var off := ix * 4
        slab[off] = age
        slab[off + 1] = level
        slab[off + 2] = rear
        contact[ix] = lerpf(w, s.wall[ix], 0.41)
        slab[off + 3] = contact[ix]
    if integrity < 88:
        _damage(slab)
    _connected(stride)
    var atlas := Image.create_from_data(N, N, false, Image.FORMAT_RGBAF, slab.to_byte_array())
    atlas.convert(Image.FORMAT_RGBAH)
    field = ImageTexture.create_from_image(atlas)

func _damage(slab: PackedFloat32Array) -> void:
    # Keep both blows and the growth clock fixed as condition changes.
    # Measure each blow from the exposed silica, not from the far corner
    # of the surrounding lava. A flake widens into a through fracture.
    var angle := rng.randf_range(-0.88, 0.88)
    var side := -1.0 if rng.randf() < 0.5 else 1.0
    if s.crown:
        side = -s.crown.side
    var centre := Section.point(s.peak)
    for j in 2:
        var face := Vector2(side, 0.0).rotated(angle)
        var tangent := face.orthogonal()
        var furthest := -INF
        var impact := Vector2.ZERO
        for i in COUNT:
            if edge[i] < 0.029 or s.wall[i] < 0.044:
                continue
            var p := Section.point(i)
            var reach := (p - centre).dot(face)
            if reach > furthest:
                furthest = reach
                impact = p
        if furthest <= 0.05:
            continue
        var size := 1.0 if j == 0 else 0.67
        var bite := 0.031 * size
        var spread := 0.094 * size
        var flank := 1.23
        if integrity < 70:
            bite = (0.092 + 0.12 * furthest) * size
            spread = 0.15 * size
            flank = 0.57
        if integrity < 50:
            bite = (0.16 + 0.47 * furthest) * size
            spread = 0.23 * size
            flank = 0.043 if j == 0 else 0.35
        bite = minf(bite, 0.82 * furthest)
        for k in COUNT:
            if edge[k] < -0.07:
                continue
            var p := Section.point(k)
            var v := p - impact
            var along := v.dot(tangent)
            var h := flank * absf(along) - v.dot(face) - bite
            if h > spread + 0.12:
                continue
            var scar := s.noise.get_noise_2d(4.2 * p.x, 4.2 * p.y)
            var grit := s.noise.get_noise_2d(31.0 * p.x, 31.0 * p.y)
            h += 0.061 * scar + 0.019 * grit + 0.047 * absf(sin(along * 17.0))
            if h >= spread:
                continue
            var t := clampf(h / spread, 0.0, 1.0)
            var thickness := top[k] - base[k]
            var cut := top[k] - thickness * (0.38 + 0.27 * scar + 0.11 * sin(13.0 * along))
            var z := lerpf(join_z[k], cut, smoothstep(0.0, spread, edge[k]))
            if edge[k] > 0.0:
                z = clampf(z, base[k], top[k])
            var flake := lerpf(z, top[k], minf(1.0, 1.44 * t))
            flake -= t * (1.0 - t) * (0.14 + 0.16 * grit)
            join_z[k] = z
            edge[k] = minf(edge[k], h)
            top[k] = maxf(z, flake)
            base[k] = lerpf(z, base[k], minf(1.0, t * 1.73))
            var fresh := 1.0 - smoothstep(0.46, 1.0, t)
            condition[k] = condition[k].lerp(Vector2(2.0, 0.97), fresh)
            slab[4 * k + 1] = top[k]
            slab[4 * k + 2] = base[k]
        side = -side
        angle += 1.27

func _mesh(stride: int) -> void:
    ids.resize(COUNT)
    ids.fill(-1)
    var frame := s.basis
    var hz := 2.0 * DX
    var mean_front := _smooth(top, 4)
    var mean_back := _smooth(base, 4)
    for i in range(N + 1, COUNT - N - 1):
        if edge[i] <= 0.0 or (stride > 1 and ((i % N) % stride or (i / N) % stride)):
            continue
        ids[i] = verts.size()
        var p := Section.point(i)
        # Solve the curved lava contact used by inset() in the shader.
        # The two pieces share the same triangulation at that interface.
        var height := top[i] - base[i]
        var crystal := 0.0
        if matrix == "none":
            crystal = height
        elif contact[i] > 0.0:
            var wall_z := 0.154 - (sqrt(0.068*0.068 + 3.72*contact[i]) - 0.068) / 1.86
            crystal = clampf(top[i] - wall_z, 0.0, height)
        thickness.append(Vector2(height - crystal, crystal))
        var fn := Vector3(top[i - 1] - top[i + 1], top[i - N] - top[i + N], hz)
        var bn := Vector3(base[i + 1] - base[i - 1], base[i + N] - base[i - N], -hz)
        verts.append(frame * Vector3(p.x, p.y, top[i]))
        verts.append(frame * Vector3(p.x, p.y, base[i]))
        normals.append(frame * fn.normalized())
        normals.append(frame * bn.normalized())
        data.append(Vector2(1.0, condition[i].x))
        data.append(Vector2(-1.0, condition[i].y))
        var rim := smoothstep(0.0, 0.092, edge[i])
        var occlusion := 1.0 - 0.49 * smoothstep(0.002, 0.049, mean_front[i] - top[i]) * rim
        var below := 1.0 - 0.49 * smoothstep(0.002, 0.049, base[i] - mean_back[i]) * rim
        surface.append(Vector2(condition[i].y, occlusion))
        surface.append(Vector2(condition[i].y, below))
    var row := N*stride
    for y in range(0, N - 1, stride):
        for x in range(0, N - 1, stride):
            var k := y * N + x
            var a := ids[k]
            var b := ids[k + row]
            var c := ids[k + row + stride]
            var d := ids[k + stride]
            if (a | b | c | d) >= 0:
                _pair(a, b, d)
                _pair(d, b, c)
            elif a + b + c + d > -4:
                _rim_triangle(k, k + row, k + stride)
                _rim_triangle(k + stride, k + row, k + row + stride)

func _pair(a: int, b: int, c: int) -> void:
    # Area of the footprint times mean thickness is exact for each
    # triangular column, including the clipped pairs along the rim.
    var u := verts[b] - verts[a]
    var v := verts[c] - verts[a]
    var area_third := absf(u.cross(v).dot(s.basis.z)) / 6.0
    var sum := thickness[a >> 1] + thickness[b >> 1] + thickness[c >> 1]
    rock_volume += area_third * sum.x
    silica_volume += area_third * sum.y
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
    thickness.append(Vector2.ZERO)
    for side in 2:
        verts.append(p)
        normals.append(normals[a + side])
        data.append(Vector2(1 - 2 * side, 1.0))
        surface.append(Vector2(surface[a + side].x, 1.0))
    border[key] = k
    return k

func add(root: Node3D, material: ShaderMaterial) -> void:
    # One closed shell, partitioned without duplicating triangles. Keep
    # mixed triangles with the mineral so a plant cannot root on a seam.
    var rock := PackedInt32Array()
    var mineral := PackedInt32Array()
    for k in range(0, indices.size(), 6):
        var a := indices[k]
        var b := indices[k+1]
        var c := indices[k+2]
        var front := (thickness[a >> 1].y > 0.0 or thickness[b >> 1].y > 0.0
                or thickness[c >> 1].y > 0.0 or matrix == "none")
        var side := mineral if front else rock
        side.append(a)
        side.append(b)
        side.append(c)
        var reverse := mineral if matrix == "none" else rock
        reverse.append(c+1)
        reverse.append(b+1)
        reverse.append(a+1)
    silica_faces = _surface(root, material, mineral, false)
    if not rock.is_empty():
        rock_faces = _surface(root, material, rock, true)

func _surface(root: Node3D, material: ShaderMaterial, tris: PackedInt32Array, host: bool) -> PackedVector3Array:
    var positions := PackedVector3Array()
    var directions := PackedVector3Array()
    var uv := PackedVector2Array()
    var uv2 := PackedVector2Array()
    var faces := PackedVector3Array()
    faces.resize(tris.size())
    var remap := PackedInt32Array()
    remap.resize(verts.size())
    remap.fill(-1)
    for j in tris.size():
        var i := tris[j]
        if remap[i] < 0:
            remap[i] = positions.size()
            positions.append(verts[i])
            directions.append(normals[i])
            uv.append(data[i])
            uv2.append(surface[i])
        faces[j] = verts[i]
        tris[j] = remap[i]
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = positions
    arrays[Mesh.ARRAY_NORMAL] = directions
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_TEX_UV2] = uv2
    arrays[Mesh.ARRAY_INDEX] = tris
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    mesh.surface_set_material(0, material)
    var stone := MeshInstance3D.new()
    stone.name = "Matrix" if host else "Vesicle"
    stone.set_meta("base" if host else "crystal", true)
    stone.mesh = mesh
    bounds = bounds.merge(mesh.get_aabb()) if host else mesh.get_aabb()
    root.add_child(stone)
    return faces

func target(ix: int) -> Array:
    var id := ids[ix]
    if id < 0:
        # A broken specimen can have lost the original point. Follow
        # the same feature to the nearest surviving part of the window.
        var p := Section.point(ix)
        var best := INF
        for k in COUNT:
            if ids[k] < 0 or s.wall[k] < 0.035:
                continue
            var cost := p.distance_squared_to(Section.point(k))
            if cost < best:
                best = cost
                id = ids[k]
    return [verts[id], normals[id]]
