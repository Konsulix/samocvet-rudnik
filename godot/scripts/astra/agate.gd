## Broken lip of the cavity. A tilted growth surface above a fractured agate seam.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SLICES := 96
const CROWN := 14
const WALL := 19
const SOLE := 9

var width: float
var depth: float
var drop: float
var tilt: float
var phase: float
var lean: float
var bed := FastNoiseLite.new()
var chisel := FastNoiseLite.new()
var crown_faces := PackedVector3Array()
var batch := Batch.new()
var lip := PackedVector3Array()
var material := ShaderMaterial.new()

func _init(rng: RandomNumberGenerator, span: float) -> void:
    width = span
    depth = rng.randf_range(0.65, 0.83) * span
    drop = rng.randf_range(0.49, 0.71) * span
    tilt = rng.randf_range(-0.15, 0.15)
    phase = rng.randf_range(-PI, PI)
    lean = rng.randf_range(-0.17, 0.17)
    bed.seed = rng.randi()
    bed.frequency = 1.63
    bed.fractal_octaves = 4
    chisel.seed = rng.randi()
    chisel.frequency = 5.2
    chisel.fractal_octaves = 4

func point(x: float, z: float) -> Vector3:
    var height := -0.22 * z + tilt * x + 0.19 * bed.get_noise_2d(x, z)
    return Vector3(x, height, z)

func rim(a: float, radius: float = 1.0) -> Vector3:
    var r := radius * (1.0 + 0.094 * sin(3 * a + phase) + 0.06 * sin(5 * a - phase)
            + 0.044 * sin(8 * a + 2.6 * phase) + 0.024 * cos(13 * a))
    return point(width * cos(a) * r, depth * sin(a) * r)

func surface(a: float, radius: float) -> Vector3:
    return _slice(a, CROWN * radius, 0.0)

func _slice(a: float, level: float, rough: float) -> Vector3:
    var t := clampf((level - CROWN) / WALL, 0.0, 1.0)
    var s := clampf(1.0 - (level - CROWN - WALL) / SOLE, 0.0, 1.0)
    var radius := minf(1, level / CROWN) * s
    var lip := rim(a, radius * (1.0 - 0.31 * t * t + 0.065 * sin(PI * (t + 0.14))))
    var fault := bed.get_noise_3d(lip.x, t * 0.64, lip.z)
    var facet := chisel.get_noise_3d(lip.x, t * 0.57, lip.z)
    var face := smoothstep(0.6, 1, radius)
    var inner := Vector3.DOWN * (drop - 0.13 * sin(phase + 2.0 * lip.x))
    var p := lip + inner * t
    p += Vector3(cos(a), 0, sin(a)) * face * (0.17 * fault + 0.073 * facet + rough)
    p.x += lean * t
    p.z += 0.09 * t
    p.y += 0.032 * facet + rough * 0.85 - 0.12 * (1.0 - s)
    return p

func make(parent: Node3D, rng: RandomNumberGenerator, quartzite := false) -> void:
    var last := PackedVector3Array()
    for j in CROWN + WALL + SOLE + 1:
        var ring := PackedVector3Array()
        var cap := j == 0 or j == CROWN + WALL + SOLE
        for i in SLICES:
            var jitter := rng.randf_range(-0.25, 0.25)
            var bearing := TAU * (i + jitter + 0.42 * (j % 2)) / SLICES
            var y := j + (0.0 if cap else rng.randf_range(-0.27, 0.27))
            ring.push_back(_slice(bearing, y, 0.0 if cap else rng.randf_range(-0.019, 0.019)))
        if j > 0:
            for i in SLICES:
                var a := last[i - 1]
                var b := last[i]
                var c := ring[i - 1]
                var d := ring[i]
                var shade := Color(0.5 + rng.randf_range(-0.15, 0.15), float(j) / (CROWN + WALL + SOLE), 1.0)
                # The winding follows the layers around their overhangs.
                var n1 := (b - a).cross(c - a)
                var n2 := (b - c).cross(d - c)
                batch.triangle(a, b, c, n1, shade)
                batch.triangle(c, b, d, n2, shade)
        if j == CROWN: lip = ring
        last = ring
    crown_faces = batch.positions.slice(0,6*SLICES*(CROWN+1))
    material.shader = load("res://shaders/astra/agate.gdshader")
    material.set_shader_parameter("quartzite",quartzite)
    material.set_shader_parameter("stone", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    material.set_shader_parameter("veils", load("res://assets/astra/inclusions.png"))
    material.set_shader_parameter("bed", Vector3(tilt, drop, phase))
    batch.finish(parent, "Quartzite" if quartzite else "Agate", material,"base")

# Vertical ray against the triangles actually used by the chipped surface.
# Sample only the few selected roots, not every candidate or blade.
func pin(p: Vector3) -> Vector3:
    var height := -INF
    for i in range(0,crown_faces.size(),3):
        var a := crown_faces[i]
        var b := crown_faces[i+1]
        var c := crown_faces[i+2]
        if (p.x < minf(a.x,minf(b.x,c.x)) or p.x > maxf(a.x,maxf(b.x,c.x))
                or p.z < minf(a.z,minf(b.z,c.z)) or p.z > maxf(a.z,maxf(b.z,c.z))):
            continue
        var u := b-a
        var v := c-a
        var w := p-a
        var area := u.x*v.z-u.z*v.x
        if absf(area) < 0.0000001:
            continue
        var s := (w.x*v.z-w.z*v.x)/area
        var t := (u.x*w.z-u.z*w.x)/area
        if s >= -0.0001 and t >= -0.0001 and s+t <= 1.0001:
            height = maxf(height,a.y+s*u.y+t*v.y)
    return Vector3(p.x,height,p.z)
