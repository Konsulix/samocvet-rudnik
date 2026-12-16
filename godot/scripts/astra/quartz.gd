## A hexagonal prism terminated by two interleaved sets of rhombohedral planes.
## All positions in the batch's optical frame are measured in prism radii.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")

static func basis(direction: Vector3, roll: float) -> Basis:
    return Basis(Quaternion(Vector3.UP, direction.normalized())) * Basis(Vector3.UP, roll)

static func clip(points: PackedVector3Array, plane: Vector3, d: float) -> PackedVector3Array:
    var result := PackedVector3Array()
    if points.is_empty():
        return result
    var prev := points[-1]
    var da := prev.dot(plane) - d
    for p in points:
        var db := p.dot(plane) - d
        if (da < 0.0) != (db < 0.0):
            result.push_back(prev.lerp(p, da / (da - db)))
        if db < 0.0:
            result.push_back(p)
        da = db
        prev = p
    return result

static func face(batch: Batch, poly: PackedVector3Array, normal: Vector3, tint: Color, bevel: float) -> void:
    if poly.size() < 3:
        return
    var center := Vector3.ZERO
    for p in poly:
        center += p
    center /= poly.size()
    var core := Vector3.UP * (batch.height * 0.52)
    var uv := Vector2(0, batch.scale)
    var edge_uv := Vector2(1, batch.scale)
    # Meet on a common, slightly recessed edge. Both sides of the bevel catch light.
    var last := poly[-1]
    var a := last.lerp(center, bevel * 2.6)
    for p in poly:
        var b := p.lerp(center, bevel * 2.6)
        batch.local_tri(center, a, b, normal, tint, uv)
        if bevel > 0.0:
            var u := last.lerp(core, bevel)
            var v := p.lerp(core, bevel)
            batch.local_tri(a, u, b, normal, tint, edge_uv)
            batch.local_tri(b, u, v, normal, tint, edge_uv)
        a = b
        last = p

static func grow(batch: Batch, rng: RandomNumberGenerator, foot: Vector3, axis: Vector3,
        length: float, radius: float, roll: float, tint: Color, detail: bool = true) -> Vector3:
    var frame := basis(axis, roll)
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.origin = foot
    batch.scale = radius
    var h := length / radius
    batch.height = h
    var tip := Vector3(rng.randf_range(-0.15, 0.15), h, rng.randf_range(-0.1, 0.1))
    var ring := PackedVector3Array()
    var steep := minf(h * 0.46, rng.randf_range(1.02, 1.53))
    var contrast := rng.randf_range(0.65, 1.04)
    for i in 6:
        var a := i * TAU / 6.0 + rng.randf_range(-0.045, 0.045)
        ring.push_back(Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.91, 1.09))
    if detail:
        var planes := PackedVector3Array()
        for i in 6:
            var n := (ring[(i + 1) % 6] - ring[i]).cross(Vector3.UP).normalized()
            var slope := steep * (contrast if i % 2 else 1.0) * rng.randf_range(0.94, 1.06)
            planes.push_back(Vector3.UP - n * slope)
        var bevel := rng.randf_range(0.006, 0.014)
        for i in 6:
            var a := ring[i]
            var b := ring[(i + 1) % 6]
            var sheet := PackedVector3Array([a, b, b + Vector3.UP * h, a + Vector3.UP * h])
            var top := PackedVector3Array()
            var plane := planes[i]
            for p in ring:
                top.push_back(p + Vector3.UP * plane.dot(tip - p))
            for j in 6:
                var other := planes[j]
                sheet = clip(sheet, other, other.dot(tip))
                if j != i:
                    top = clip(top, other, other.dot(tip))
            face(batch, sheet, a + b, tint, bevel)
            face(batch, top, plane, tint, bevel)
        face(batch, ring, Vector3.DOWN, tint, bevel)
    else:
        var dy := Vector3.UP * (h - steep * 0.83)
        var uv := Vector2(0, radius)
        for i in 6:
            var a := ring[i]
            var b := ring[(i + 1) % 6]
            batch.local_tri(a, b, a + dy, a + b, tint, uv)
            batch.local_tri(b, b + dy, a + dy, a + b, tint, uv)
            batch.local_tri(a + dy, b + dy, tip, a + b + Vector3.UP, tint, uv)
            batch.local_tri(a, b, Vector3.ZERO, Vector3.DOWN, tint, uv)
    return foot + frame * tip * radius
