## Astra's fluorite (GPT-6.3 Astra, branch astra: scripts/astra/fluorite.gd), ported as it is (18.12) — her cubes and
## octahedra cut from {100} faces, {111} cleavage and {110} bevels, her twins, diamonds and moon gate, her ray shader
## inside them (growth shells, deposits along buried corners, the healed iris veil, the silver lace) — but on our plate
## (a light, thick, torn stone: fluorite_matrix.bake_ours), with our druse in nests at the leaders' feet instead of her
## carpet of grains, without her companions (barite fan, crocoite, wire gold), our genes choosing what they name
## (twin, atypical, hopper, zoned, phantom, clouds, inkspots, druzy) and our palette its colour (Rainbow in a Cube).
## Changed from hers: the cascade steps sideways down from a leader (hers stacked a tower), the phantom (her afterglow)
## a pale cube fading in the glass, not a flat orange one, and the glass a little denser (a stone, not a bottle).
extends RefCounted

const TITLE := "Fluorite"
const Cell := preload("res://scripts/specimen/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/specimen/astra/fluorite_matrix.gd")
const Batch := preload("res://scripts/specimen/astra/batch.gd")
const LIMIT := 10
enum Habit { POCKET, TWIN, STAIR, DIAMOND, GATE }
enum Zone { CLEAR, TIDAL, HONEY, BLOSSOM, DUSK }

var rng := RandomNumberGenerator.new()
var habit := Habit.POCKET
var zone := Zone.CLEAR
var bed: Matrix
var cells: Array[Cell] = []
var genes := {}
var grown := {}
var hand: float
var water: Vector3
var rim: Vector3
var pearl: Vector3
var glow := Color("236983")
var inclusion := 0
var plane := Vector4.ZERO

var o := {}
var buds: Array[Cell] = []
var glass_mi: MeshInstance3D
var glass_pos := PackedVector3Array()
var nr := RandomNumberGenerator.new()

## our entry: build into root, every mesh placed by xf; opts — habit (-1 hers), pal 0..5, zone, inclusion, hopper,
## druzy, kind (the plate's rock), rust, body
func make(root: Node3D, seed_v: int, xf: Transform3D, opts: Dictionary) -> void:
    o = opts
    var before := root.get_child_count()
    var companion := _arrange(seed_v)
    _finish(root, seed_v, companion)
    for i in range(before, root.get_child_count()):
        (root.get_child(i) as Node3D).transform = xf

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _badge(key: String, title: String, c: Cell, direction: Vector3) -> void:
    genes[key] = title
    grown[key] = [c.surface(direction)]

func _make(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    var companion := _arrange(seed_v)
    _finish(root, seed_v, companion)
    root.set_meta("astra_genes", genes)
    root.set_meta("grown", grown)
    root.set_meta("glow", glow)
    return root

func _arrange(seed_v: int) -> float:
    rng.seed = seed_v ^ 0x5bc47f8e
    var traits := RandomNumberGenerator.new()
    traits.seed = seed_v ^ 0x1cb7ca42
    var roll := traits.randf()
    if roll < 0.18:
        habit = Habit.TWIN
    elif roll < 0.35:
        habit = Habit.STAIR
    elif roll < 0.47:
        habit = Habit.DIAMOND
    elif roll < 0.54:
        habit = Habit.GATE
    var want := int(o.get("habit", -1))
    if want >= 0:
        habit = want as Habit
    elif habit == Habit.TWIN or habit == Habit.DIAMOND or o.get("hopper", false):
        habit = Habit.POCKET
    # (her inclusions live in the lead of a pocket: the stairway's and the arch's small blocks keep their own)
    if int(o.get("inclusion", 0)) > 0 and (habit == Habit.STAIR or habit == Habit.GATE):
        habit = Habit.POCKET
    hand = -1.0 if rng.randf() < 0.5 else 1.0
    var tone := rng.randf()
    var shade := rng.randf()
    var width := _f(1.02, 1.15)
    if habit == Habit.STAIR:
        width *= 0.89
    if habit == Habit.GATE:
        width *= 1.09
    bed = Matrix.new(seed_v, width, _f(0.60, 0.80))
    match habit:
        Habit.TWIN: _twins()
        Habit.STAIR: _stair()
        Habit.DIAMOND: _diamonds()
        Habit.GATE: _gate()
        _: _pocket()
    if habit != Habit.GATE:
        _satellites()
    _palette(traits.randf(), tone, shade)
    _ours(tone, shade)
    for c in cells:
        c.grade = traits.randf()
    var companion := traits.randf()
    _inclusion(traits)
    return companion

func _palette(chance: float, tone: float, shade: float) -> void:
    var head := cells[1] if habit == Habit.STAIR else cells[0]
    var front := Vector3(0, 0.17, 1)
    if chance < 0.18:
        zone = Zone.TIDAL
        water = Vector3(0.009, 0.94, 0.41).lerp(Vector3(0.003, 0.95, 0.91), tone)
        rim = Vector3(0.22, 0.009, 0.88).lerp(Vector3(0.38, 0.013, 0.67), shade)
        pearl = Vector3(0.22, 1.21, 0.79)
        glow = Color("37396c")
        _badge("tidal", "Tidal core", head, front)
    elif chance < 0.32:
        zone = Zone.HONEY
        water = Vector3(1.13, 0.33, 0.019).lerp(Vector3(1.18, 0.69, 0.026), tone)
        rim = Vector3(0.67, 0.061, 0.011).lerp(Vector3(0.96, 0.21, 0.042), shade)
        pearl = Vector3(1.25, 0.94, 0.23)
        glow = Color("8f4931")
        _badge("honey", "Honey", head, front)
    elif chance < 0.44:
        zone = Zone.BLOSSOM
        water = Vector3(1.08, 0.075, 0.25).lerp(Vector3(1.16, 0.21, 0.56), tone)
        rim = Vector3(0.40, 0.015, 0.49).lerp(Vector3(0.86, 0.024, 0.26), shade)
        pearl = Vector3(1.27, 0.57, 0.32)
        glow = Color("803755")
        _badge("blossom", "Wild rose", head, front)
    elif chance < 0.52:
        zone = Zone.DUSK
        water = Vector3(0.24, 0.026, 0.98).lerp(Vector3(0.69, 0.039, 1.03), tone)
        rim = Vector3(0.018, 0.034, 0.35).lerp(Vector3(0.11, 0.015, 0.60), shade)
        pearl = Vector3(1.21, 0.42, 0.046)
        glow = Color("4a3275")
        _badge("dusk", "Afterglow", head, front)
    else:
        water = Vector3(0.009, 0.94, 0.27).lerp(Vector3(0.016, 0.31, 1.14), tone)
        rim = Vector3(0.009, 0.32, 0.38).lerp(Vector3(0.093, 0.018, 0.59), shade)
        pearl = Vector3(0.17, 1.05, 0.64).lerp(Vector3(0.13, 0.84, 1.24), tone)
        glow = Color("22705d").lerp(Color("214884"), tone)

## our genes over her colour roll: the palette's colour (her water inside, rim at the faces, pearl in the heart) and
## the zone our genes name — zoned her tidal bands, phantom her nucleus; nothing else of hers
const PAL := [
    [Vector3(0.05, 0.94, 0.08), Vector3(0.14, 0.90, 0.12), Vector3(0.02, 0.36, 0.10), Vector3(0.45, 1.10, 0.28), Color("22705d")],
    [Vector3(0.52, 0.035, 1.02), Vector3(0.66, 0.06, 0.98), Vector3(0.14, 0.012, 0.56), Vector3(0.66, 0.16, 1.24), Color("4a3275")],
    [Vector3(0.016, 0.31, 1.14), Vector3(0.05, 0.52, 1.12), Vector3(0.093, 0.04, 0.59), Vector3(0.13, 0.84, 1.24), Color("214884")],
    [Vector3(1.16, 0.78, 0.045), Vector3(1.2, 0.92, 0.09), Vector3(1.0, 0.62, 0.02), Vector3(1.25, 1.06, 0.2), Color("8f6a31")],
    [Vector3(0.72, 0.84, 0.92), Vector3(0.82, 0.86, 0.96), Vector3(0.30, 0.38, 0.48), Vector3(0.86, 0.96, 1.14), Color("4a5a6a")],
    [Vector3(1.12, 0.12, 0.42), Vector3(1.16, 0.22, 0.58), Vector3(0.62, 0.02, 0.36), Vector3(1.27, 0.28, 0.62), Color("803755")]]

func _ours(tone: float, shade: float) -> void:
    if not o.has("pal"):
        return
    var e: Array = PAL[clampi(int(o.pal), 0, 5)]
    water = (e[0] as Vector3).lerp(e[1] as Vector3, tone)
    rim = (e[2] as Vector3).lerp((e[2] as Vector3) * 1.25, shade)
    pearl = e[3]
    glow = e[4]
    genes.clear()
    grown.clear()
    zone = int(o.get("zone", 0)) as Zone
    var head := cells[0]
    if zone == Zone.TIDAL or o.get("tidal", false):
        _badge("tidal", "Tidal core", head, Vector3(0, 0.17, 1))
    if zone == Zone.DUSK:
        # (the phantom: a pale ghost of the body's colour, not her flat orange)
        pearl = water.lerp(Vector3(1.2, 1.2, 1.25), 0.55)
        _badge("dusk", "Afterglow", head, Vector3(0, 0.17, 1))
    if habit == Habit.TWIN:
        _badge("twins", "Twins", cells[1], Vector3(hand * 0.34, 0.83, 0.52))
    elif habit == Habit.DIAMOND:
        _badge("octa", "Octahedra", cells[0], Vector3(-0.16 * hand, 1, 0.26))
    if o.get("hopper", false):
        _badge("hopper", "Hopper", head, Vector3(0.1 * hand, 0.9, 0.5))

func _inclusion(traits: RandomNumberGenerator) -> void:
    # Reserve the small blocks of the stairway and arch, and the amber
    # nucleus, for their existing silhouettes and colour zones.
    if habit == Habit.STAIR or habit == Habit.GATE or zone == Zone.DUSK:
        if not o.has("inclusion"):
            return
    var roll := traits.randf()
    # (ours: clouds her iris veil, inkspots her silver lace — and only by our genes)
    if o.has("inclusion"):
        roll = [1.0, 0.1, 0.25][clampi(int(o.inclusion), 0, 2)]
    var angle: float
    if roll < 0.16:
        inclusion = 1
        angle = hand*traits.randf_range(0.39,0.82)
        _badge("iris","Iris veil",cells[0],Vector3(0.21*hand,0.04,1.0))
    elif (habit == Habit.POCKET or o.has("inclusion")) and roll < 0.30:
        inclusion = 2
        angle = hand*traits.randf_range(-0.49,0.49)
        _badge("silver","Silver lace",cells[0],Vector3(0.035,0.16,1.0))
    else:
        return
    var axis := Vector2.from_angle(angle)
    var tilt := traits.randf_range(0.27,0.67)
    plane = Vector4(axis.x,axis.y,tilt,traits.randf_range(0.11,0.33))
    if zone != Zone.CLEAR:
        var key := ["","tidal","honey","blossom","dusk"][zone] as String
        grown[key] = [cells[0].surface(Vector3(-0.42*hand,0.53,1.0))]

func _frame(roll: float, yaw: float, tilt: float) -> Basis:
    return Basis(Vector3.BACK, hand * roll) * Basis(Vector3.UP, hand * yaw) * Basis(Vector3.RIGHT, tilt)

func _plant(x: float, z: float, r: float, frame: Basis, buried: float, cut: float = 0.0) -> Cell:
    var c := _grow(bed.point(x * hand, z), r, frame, cut)
    var normal := Vector3(-bed.slope, 1, bed.pitch)
    c.center.y += c.reach(normal) - r * buried
    return c

func _grow(p: Vector3, r: float, frame: Basis, cut: float = 0.0) -> Cell:
    var c := Cell.new(p, frame, r, cut if cut > 0 else _f(2.61, 2.93), rng.randf(), _f(0.015, 0.033))
    cells.append(c)
    return c

func _pocket() -> void:
    var r := _f(0.48, 0.61)
    var frame := _frame(_f(-0.02, 0.66), _f(0.25, 0.76), _f(0.04, 0.49))
    _plant(_f(-0.25, -0.07), _f(-0.22, 0.01), r, frame, _f(0.49, 0.73))
    var side := _frame(_f(-0.67, 0.14), _f(-0.53, 0.31), _f(-0.06, 0.55))
    _plant(_f(0.44, 0.67), _f(-0.16, 0.13), _f(0.28, 0.42), side, _f(0.41, 0.72))
    _plant(_f(-0.83, -0.65), _f(-0.12, 0.19), _f(0.16, 0.28), frame, 0.52)
    if rng.randf() < 0.49:
        _plant(_f(0.14, 0.56), -0.35, _f(0.27,0.41), frame, 0.47)

func _twins() -> void:
    # A penetration twin rotated a sixth turn about a shared body diagonal.
    var r := _f(0.46, 0.55)
    var axis := Vector3(hand, _f(-0.56, -0.12), _f(-0.21, 0.21)).normalized()
    var line := Vector3(hand, 1, 1).normalized()
    var frame := Basis(Quaternion(line,axis)) * Basis(line,_f(-0.65,0.31))
    var a := _plant(-0.35, _f(-0.18, 0.0), r, frame, 0.47)
    var b := _grow(a.center + axis * _f(0.63, 0.81), r*_f(0.86, 1.04), frame * Basis(line, PI / 3.0))
    _badge("twins", "Twins", b, Vector3(hand * 0.34, 0.83, 0.52))
    _plant(-0.71, 0.05, _f(0.14,0.23), frame, 0.63)
    _plant(0.69, -0.13, _f(0.17,0.27), b.basis, 0.62)

func _stair() -> void:
    # (ours: a ridge of intergrown cubes stepping down to either side of the leader — hers stacked them in a tower)
    var frame := _frame(_f(-0.24, 0.21), _f(0.22,0.65), _f(0.03,0.22))
    var r := _f(0.40, 0.47)
    var top := _plant(_f(-0.12, 0.05), -0.05, r, frame, 0.50)
    _badge("cascade", "Cascade", top, Vector3(0, 0.96, 0.53))
    for side: float in [-1.0, 1.0]:
        var p := top.center
        var s := r
        for i in (2 if side > 0 else rng.randi_range(1, 2)):
            var k := _f(0.66, 0.80)
            p += frame * Vector3(side*hand*(s + s*k)*_f(0.70, 0.82), -_f(0.30, 0.48)*s, _f(-0.06, 0.14))
            s *= k
            p.y = maxf(p.y, bed.point(p.x,p.z).y + 0.55*s)
            _grow(p, s, frame)

func _diamonds() -> void:
    var frame := _frame(_f(-0.36, 0.29), _f(-0.58, 0.49), _f(-0.23,0.28))
    var main := _plant(-0.18, -0.10, _f(0.72,0.85), frame, 0.34, _f(1.025,1.21))
    _badge("octa", "Octahedra", main, Vector3(-0.16 * hand, 1, 0.26))
    _plant(0.54, -0.04, _f(0.25,0.38), _frame(-0.44, 0.49, 0.12), 0.53)
    _plant(-0.68, 0.035, _f(0.17,0.24), _frame(0.37, 0.2, 0.13), 0.46)
    _plant(_f(0.21,0.44), 0.26, _f(0.28,0.41), _frame(0.59, 0.15, 0.03), 0.35, 1.10)

func _gate() -> void:
    # Two curving strings of intergrowths meet in a larger keystone.
    var shift := _f(-0.15, 0.15)
    var h := _f(1.40, 1.55)
    var head := _grow(Vector3(shift, h, -0.19), _f(0.33,0.41), _frame(_f(0.43,0.96),0.38,0.19))
    for side: float in [-1.0,1.0]:
        var tilt := _f(-0.10, 0.10)
        var x := side * _f(0.70,0.79)
        var base := _plant(x, -0.08, _f(0.30,0.34), _frame(side*0.25,0.24,0.21),0.63)
        var f := _frame(side*0.53+tilt,_f(0.07,0.65),_f(-0.19,0.46))
        var shoulder := Vector3(0.55*side*hand+shift*0.7,h-0.21+tilt,-0.14)
        var pier := _grow(base.center.lerp(shoulder,0.49) + Vector3(side*hand*0.116,0,0), _f(0.25,0.32), f)
        var lintel := _grow(shoulder, _f(0.27,0.34), f)
        base.join(pier)
        pier.join(lintel)
        lintel.join(head)
        _plant(side*0.60, 0.28, _f(0.109,0.18), f, 0.53)
    _badge("gate", "Moon gate", head, Vector3(0, 0.98, 0.14))

func _satellites() -> void:
    var frame := cells[0].basis
    var n := mini(LIMIT - cells.size(),rng.randi_range(2, 4))
    for i in n:
        var x := lerpf(-0.60, 0.61, (i + _f(0.03, 0.96)) / n)
        var z := _f(0.34, 0.50) - absf(x) * 0.12
        var f := frame if rng.randf() < 0.6 else _frame(_f(-0.6, 0.6), _f(-0.79, 0.79), _f(0, 0.59))
        _plant(x, z, _f(0.093, 0.206), f, 0.69)

func _finish(parent: Node3D, seed_v: int, companion: float) -> void:
    var centers := PackedVector4Array()
    var spins := PackedVector4Array()
    var optics := PackedVector4Array()
    var batch := Batch.new()
    for i in cells.size():
        var c := cells[i]
        var p := c.center
        var q := c.basis.get_rotation_quaternion()
        centers.append(Vector4(p.x, p.y, p.z, c.size))
        spins.append(Vector4(-q.x, -q.y, -q.z, q.w))
        optics.append(Vector4(c.cut, c.tone, c.grade, c.edge))
    centers.resize(LIMIT)
    spins.resize(LIMIT)
    optics.resize(LIMIT)
    bed.bake_ours(parent, cells, int(o.get("kind", 0)), float(o.get("rust", 0.0)), o.get("body", Color(0.3, 0.1, 0.5)))
    _nests(seed_v)
    var template := Batch.new()
    if not buds.is_empty():
        var first := buds[0]
        Cell.new(Vector3.ZERO,Basis.IDENTITY,1.0,first.cut,0.5,first.edge).draw(template,LIMIT)
    # Front to back at the reward's initial angle. The nearest glass writes
    # depth. Refracted neighbours are evaluated in the same coordinate system.
    var growth := cells + buds
    var indices := range(growth.size())
    indices.sort_custom(func(i: int, j: int) -> bool:
        return growth[i].center.z + 0.22 * growth[i].center.y > growth[j].center.z + 0.22 * growth[j].center.y)
    for i: int in indices:
        if i < cells.size():
            cells[i].draw(batch, i)
        else:
            growth[i].stamp(batch,template,LIMIT)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra_fluorite.gdshader")
    bed.bind(mat)
    mat.set_shader_parameter("bed_profile",bed.profile())
    mat.set_shader_parameter("terraces", load("res://assets/specimen/fluorite_astra/fluorite_steps.png"))
    mat.set_shader_parameter("cores", centers)
    mat.set_shader_parameter("spins", spins)
    mat.set_shader_parameter("habit", optics)
    mat.set_shader_parameter("count", cells.size())
    mat.set_shader_parameter("water", water)
    mat.set_shader_parameter("rim", rim)
    mat.set_shader_parameter("pearl", pearl)
    mat.set_shader_parameter("zone", zone)
    mat.set_shader_parameter("lead", 0)
    mat.set_shader_parameter("tidal", 1.0 if o.get("tidal", false) else 0.0)
    mat.set_shader_parameter("hopper", 1.0 if o.get("hopper", false) else 0.0)
    mat.set_shader_parameter("hue_shift", float(o.get("hue", 0.0)))
    mat.set_shader_parameter("chlorite_k", float(o.get("chlorite", 0.0)))
    mat.set_shader_parameter("plate", o.get("plate", Color(0.5, 0.46, 0.38)))
    mat.set_shader_parameter("inclusion",inclusion)
    mat.set_shader_parameter("sheet",plane)
    if inclusion == 2:
        mat.set_shader_parameter("dendrites",load("res://assets/specimen/fluorite_astra/fluorite_lace.png"))
    batch.finish(parent, "Cleavage", mat)
    glass_mi = parent.get_child(-1) as MeshInstance3D
    glass_pos = batch.positions

## (ours) the druse in nests: at the feet of every larger cube 3-5 nests of buds grown into one another, sizes falling
## away from the first, most turned alike; a few small nests out on the open plate; the druzy gene a sugar of tiny buds
## over the plate and the cubes' upper faces. Buds are her cells, stamped with her template and drawn by her glass.
func _nests(seed_v: int) -> void:
    nr.seed = seed_v ^ 0x2b19a3
    for c: Cell in cells.duplicate():
        if c.size < 0.17:
            continue
        for k in nr.randi_range(3, 5):
            var a := nr.randf() * TAU
            var dir := Vector3(cos(a), 0, sin(a))
            var base := c.center + dir * c.reach(dir) * nr.randf_range(0.92, 1.2)
            _nest(base, nr.randi_range(6, 12), nr.randf_range(0.042, 0.072) * clampf(c.size / 0.45, 0.7, 1.2), c.basis)
    for k in nr.randi_range(2, 4):
        _nest(bed.radial(nr.randf(), nr.randf_range(0.35, 0.85)), nr.randi_range(4, 8), nr.randf_range(0.028, 0.045), Basis())
    if o.get("druzy", false):
        for i in 70:
            _bud(bed.radial(nr.randf(), sqrt(nr.randf()) * 0.92), nr.randf_range(0.011, 0.02), Basis(), 0.6)
        var top: Array = []
        for c: Cell in cells:
            if c.size < 0.17:
                continue
            for i in 22:
                var hit: Array = c.surface(Vector3(nr.randf_range(-0.8, 0.8), nr.randf_range(0.4, 1.0), nr.randf_range(-0.6, 0.9)))
                var b := _bud_at((hit[0] as Vector3) + (hit[1] as Vector3) * 0.004, nr.randf_range(0.009, 0.016), c.basis, 0.9)
                if b and top.is_empty():
                    top = hit
        if not top.is_empty():
            grown["druzy"] = [top]

func _nest(base: Vector3, count: int, big: float, axes: Basis) -> void:
    var turn := Basis(Vector3.UP, nr.randf() * TAU) * Basis(Vector3.RIGHT, nr.randf_range(0.1, 0.6))
    if axes != Basis() and nr.randf() < 0.5:
        turn = axes
    var last: Cell = null
    for i in count:
        var r := big * lerpf(1.0, 0.3, float(i) / maxf(1.0, count - 1)) * nr.randf_range(0.85, 1.1)
        var f := turn if nr.randf() < 0.7 else turn * Basis(Vector3.BACK, nr.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, nr.randf_range(-0.5, 0.5))
        if last and nr.randf() < 0.35:
            # perched on its neighbour, grown into it
            var b := _bud_at(last.center + Vector3(nr.randf_range(-0.5, 0.5), 0.85, nr.randf_range(-0.5, 0.5)) * last.size, r, f, 1.0)
            if b:
                last = b
            continue
        var off := Vector2.from_angle(nr.randf() * TAU) * big * nr.randf_range(0.4, 1.9)
        var b2 := _bud(base + Vector3(off.x, 0, off.y), r, f, 1.0)
        if b2:
            last = b2

## a bud on the plate (pinned to its triangles), or null where a large cube or a bud already sits
func _bud(p: Vector3, r: float, axes: Basis, contact: float) -> Cell:
    var q := bed.pin(p)
    if not q.is_finite():
        return null
    return _bud_at(q + Vector3.UP * (r * 0.44), r, axes, contact)

func _bud_at(at: Vector3, r: float, axes: Basis, contact: float) -> Cell:
    for c in cells:
        if c.margin(at) < 0.25 * r:
            return null
    for other in buds:
        var gap := 0.42 * (other.size + r)
        if other.center.distance_squared_to(at) < gap * gap:
            return null
    var bud := Cell.new(at, axes, r, 2.73, nr.randf(), 0.054)
    bud.grade = nr.randf() * contact
    buds.append(bud)
    return bud
