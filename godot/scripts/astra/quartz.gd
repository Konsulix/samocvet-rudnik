## Rock crystal. The older shared geometry functions below are still used by
## amethyst. This species has its own solids, clusters and optical material.
extends RefCounted

const TITLE := "Rock Crystal"
const Batch := preload("res://scripts/astra/batch.gd")

static func rock_share(seed_v: int) -> Dictionary:
    # Match astra's 20/35/45 split without changing other species in this branch.
    # "open" remains the estimated exposed area for each bed size.
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x6ab318d1
    var chance := rng.randf()
    if chance < 0.20: return {"kind":"compact", "open":0.22}
    if chance < 0.55: return {"kind":"medium", "open":0.51}
    return {"kind":"wide", "open":0.70}

static func build(seed_v: int) -> Node3D:
    var cluster := load("res://scripts/astra/quartz_cluster.gd") as GDScript
    return cluster.new().make(seed_v,rock_share(seed_v))

# Shared legacy prism helper. Positions are measured in prism radii.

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
    var corners := PackedVector3Array()
    for i in poly.size():
        if poly[i].distance_squared_to(poly[i - 1]) > 1e-10:
            corners.append(poly[i])
    if corners.size() < 3:
        return
    var center := Vector3.ZERO
    for p in corners:
        center += p
    center /= corners.size()
    var uv := Vector2(0, batch.scale)
    var edge_uv := Vector2(1, batch.scale)
    # Keep shared edges fixed, including where all six terminal planes meet.
    # Lift the interior of the face normally and inset along each corner bisector.
    var rise := normal.normalized() * (bevel * 0.48)
    var inset := PackedVector3Array()
    for i in corners.size():
        var p := corners[i]
        var u := corners[i - 1] - p
        var v := corners[(i + 1) % corners.size()] - p
        var bisector := u.normalized() + v.normalized()
        var sine := maxf(0.25, bisector.normalized().cross(v.normalized()).length())
        var width := minf(bevel / sine, 0.34 * minf(u.length(), v.length()))
        inset.push_back(p + bisector.normalized() * width + rise)
    for i in corners.size():
        var a := inset[i - 1]
        var b := inset[i]
        batch.local_tri(center + rise, a, b, normal, tint, uv)
        batch.local_tri(a, corners[i - 1], b, normal, tint, edge_uv)
        batch.local_tri(b, corners[i - 1], corners[i], normal, tint, edge_uv)

static func grow(batch: Batch, rng: RandomNumberGenerator, foot: Vector3, axis: Vector3,
        length: float, radius: float, roll: float, tint: Color, detail: bool = true, mantle: bool = false) -> Vector3:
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
        var bevel := rng.randf_range(0.014, 0.024)
        var collar := PackedVector3Array()
        for i in 6:
            collar.append(ring[i] * (0.48 if mantle else 0.21))
            var rise := 0.58 + 0.2 * sin(2.0 * i + roll) if mantle else 0.68
            ring[i] += Vector3.UP * minf(h * 0.24, rise)
        for i in 6:
            var a := ring[i]
            var b := ring[(i + 1) % 6]
            var sheet := PackedVector3Array([a, b, b + Vector3.UP * h, a + Vector3.UP * h])
            var u := collar[i]
            var v := collar[(i + 1) % 6]
            var skirt := PackedVector3Array([a,b,v,u])
            face(batch, skirt, a + b + Vector3.DOWN * 1.6, tint, bevel)
            var top := PackedVector3Array()
            var plane := planes[i]
            for p in ring:
                top.push_back(p + Vector3.UP * plane.dot(tip - p))
            for j in 6:
                var other := planes[j]
                sheet = clip(sheet, other, other.dot(tip))
                if j != i:
                    top = clip(top, other, other.dot(tip))
            face(batch, sheet, (a + b).slide(Vector3.UP), tint, bevel)
            face(batch, top, plane, tint, bevel)
        face(batch, collar, Vector3.DOWN, tint, bevel)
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
