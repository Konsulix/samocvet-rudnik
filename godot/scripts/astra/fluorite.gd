extends RefCounted

const TITLE := "Fluorite"
const Cell := preload("res://scripts/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const LIMIT := 10

var rng := RandomNumberGenerator.new()
var bed: Matrix
var cells: Array[Cell] = []
var genes := {}
var grown := {}
var hand: float
var water: Vector3
var rim: Vector3

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _badge(key: String, title: String, c: Cell, direction: Vector3) -> void:
    genes[key] = title
    grown[key] = [c.surface(direction)]

func _make(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    rng.seed = seed_v ^ 0x5bc47f8e
    hand = -1.0 if rng.randf() < 0.5 else 1.0
    var tone := rng.randf()
    water = Vector3(0.012, 0.78, 0.42).lerp(Vector3(0.021, 0.39, 1.0), tone)
    rim = Vector3(0.025, 0.22, 0.55).lerp(Vector3(0.19, 0.015, 0.61), rng.randf())
    bed = Matrix.new(seed_v, _f(1.02, 1.15), _f(0.60, 0.80))
    _pocket()
    _finish(root)
    root.set_meta("astra_genes", genes)
    root.set_meta("grown", grown)
    root.set_meta("glow", Color(0.14, 0.5, 0.60))
    return root

func _frame(roll: float, yaw: float, tilt: float) -> Basis:
    return Basis(Vector3.BACK, hand * roll) * Basis(Vector3.UP, hand * yaw) * Basis(Vector3.RIGHT, tilt)

func _plant(x: float, z: float, r: float, frame: Basis, buried: float, cut: float = 0.0) -> Cell:
    var p := bed.point(x * hand, z)
    var c := Cell.new(p, frame, r, cut if cut > 0 else _f(2.67, 2.92), rng.randf(), _f(0.015, 0.033))
    var normal := Vector3(-bed.slope, 1, bed.pitch)
    c.center.y += c.reach(normal) - r * buried
    cells.append(c)
    return c

func _pocket() -> void:
    var r := _f(0.48, 0.61)
    var frame := _frame(_f(-0.02, 0.66), _f(0.25, 0.76), _f(0.04, 0.49))
    var head := _plant(_f(-0.25, -0.07), _f(-0.22, 0.01), r, frame, _f(0.49, 0.73))
    var side := _frame(_f(-0.67, 0.14), _f(-0.53, 0.31), _f(-0.06, 0.55))
    _plant(_f(0.44, 0.67), _f(-0.16, 0.13), _f(0.28, 0.42), side, _f(0.41, 0.72))
    _plant(_f(-0.83, -0.65), _f(-0.12, 0.19), _f(0.16, 0.28), frame, 0.52)
    var n := rng.randi_range(2, 4)
    for i in n:
        var x := lerpf(-0.60, 0.61, (i + _f(0.03, 0.96)) / n)
        var z := _f(0.34, 0.50) - absf(x) * 0.12
        var f := frame if rng.randf() < 0.6 else _frame(_f(-0.6, 0.6), _f(-0.79, 0.79), _f(0, 0.59))
        _plant(x, z, _f(0.093, 0.206), f, 0.69)
    if rng.randf() < 0.37:
        _badge("tidal", "Tidal core", head, Vector3(0, 0.23, 1))

func _finish(parent: Node3D) -> void:
    var centers := PackedVector4Array()
    var spins := PackedVector4Array()
    var batch := Batch.new()
    for i in cells.size():
        var c := cells[i]
        var p := c.center
        var q := c.basis.get_rotation_quaternion()
        centers.append(Vector4(p.x, p.y, p.z, c.size))
        spins.append(Vector4(-q.x, -q.y, -q.z, q.w))
    centers.resize(LIMIT)
    spins.resize(LIMIT)
    bed.bake(parent, centers, water)
    # Front to back at the reward's initial angle. The nearest glass writes
    # depth. Refracted neighbours are evaluated in the same coordinate system.
    var indices := range(cells.size())
    indices.sort_custom(func(i: int, j: int) -> bool:
        return cells[i].center.z + 0.22 * cells[i].center.y > cells[j].center.z + 0.22 * cells[j].center.y)
    for i: int in indices:
        cells[i].draw(batch, i)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite.gdshader")
    bed.bind(mat)
    mat.set_shader_parameter("cores", centers)
    mat.set_shader_parameter("spins", spins)
    mat.set_shader_parameter("count", cells.size())
    mat.set_shader_parameter("water", water)
    mat.set_shader_parameter("rim", rim)
    mat.set_shader_parameter("tidal", genes.has("tidal"))
    batch.finish(parent, "Cleavage", mat)
