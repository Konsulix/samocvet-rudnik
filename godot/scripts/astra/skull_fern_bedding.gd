## Shared by the rock and all the casts on it. Units are in the split plane.
extends RefCounted

const SIZE := 768
var tilt: Vector2
var fault: Vector2
var phase: Vector2
var widths := PackedVector2Array()
var lifted := PackedVector2Array()
var frame := Vector4()
var contact: ImageTexture

func _init(rng: RandomNumberGenerator) -> void:
    tilt = Vector2(rng.randf_range(0.14, 0.345) * (-1 if rng.randi() & 1 else 1),
        rng.randf_range(-0.095, 0.10))
    fault = Vector2.from_angle(rng.randf_range(0.0, TAU))
    phase = Vector2(rng.randf() * TAU, rng.randf() * TAU)

func height(p: Vector2) -> float:
    return (p.dot(tilt) + 0.036 * absf(p.dot(fault) - 0.17)
        + 0.012 * sin(p.x * 4.6 + p.y * 1.7 + phase.x) * sin(p.y * 5.2 + phase.y)
        + 0.004 * sin(p.x * 7.5 - p.y * 8.3 + phase.x))

func at(p: Vector2, z := 0.0) -> Vector3:
    return Vector3(p.x, p.y, height(p) + z)

## Negative of the actual casting. Never read a texture back from the GPU.
## Four points per transverse strip, in pairs, shared with the slab fitter.
func impression(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
    widths.append(a)
    widths.append(b)
    widths.append(c)
    widths.append(d)

func bake() -> void:
    var rect := Rect2(widths[0], Vector2.ZERO)
    for p in widths:
        rect = rect.expand(p)
    for p in lifted:
        rect = rect.expand(p)
    rect = rect.grow(0.13)
    var scale := float(SIZE) / maxf(rect.size.x, rect.size.y)
    frame = Vector4(rect.position.x, rect.position.y, scale / SIZE, scale / SIZE)
    var data := PackedByteArray()
    var channels := 1 if lifted.is_empty() else 2
    data.resize(SIZE * SIZE * channels)
    _trace(data, widths, rect.position, scale, channels, 0)
    if not lifted.is_empty():
        _trace(data, lifted, rect.position, scale, channels, 1)
    var format := Image.FORMAT_R8 if channels == 1 else Image.FORMAT_RG8
    var mask := Image.create_from_data(SIZE, SIZE, false, format, data)
    mask.generate_mipmaps()
    contact = ImageTexture.create_from_image(mask)

func _trace(data: PackedByteArray, points: PackedVector2Array, origin: Vector2,
        scale: float, stride: int, channel: int) -> void:
    for i in range(0, points.size(), 4):
        var a := (points[i] - origin) * scale
        var b := (points[i + 1] - origin) * scale
        var c := (points[i + 2] - origin) * scale
        var d := (points[i + 3] - origin) * scale
        var steps := maxi(1, ceili(maxf(a.distance_to(c), b.distance_to(d)) * 1.25))
        for j in steps:
            var f := float(j) / steps
            var start := a.lerp(c, f)
            var across := b.lerp(d, f) - start
            var count := maxi(1, ceili(across.length() * 1.2))
            var delta := across / count
            for k in count + 1:
                data[(int(start.y) * SIZE + int(start.x)) * stride + channel] = 255
                start += delta
