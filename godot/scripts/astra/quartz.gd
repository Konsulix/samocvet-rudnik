## Rock crystal. The older shared geometry functions below are still used by
## amethyst. This species has its own solids, clusters and optical material.
extends RefCounted

const TITLE := "Rock Crystal"
const Batch := preload("res://scripts/astra/batch.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")

const Planet := preload("res://scripts/astra/common/planet.gd")

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"quartz")

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.077): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x6ab318d1,Vector3(0.22,0.51,0.70),Vector2(0.20,0.55))

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var cluster := load("res://scripts/astra/quartz_cluster.gd") as GDScript
    return cluster.new().make(seed_v,rock_share(seed_v),clampi(int(opts.get("integ",100)),0,100))

# A cluster of the same closed points as the full find. Skip the gold
# host's optional zoning roll and keep the roots inside the main prism.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    var cluster := load("res://scripts/astra/quartz_cluster.gd") as GDScript
    var group = cluster.new()
    var batch := Batch.new()
    var rng := RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x660d38ec
    group.facets.seed=seed_v ^ 0x1acd510
    group.cast=0.19
    var angle := rng.randf_range(-PI,PI)
    var lean := Vector3(rng.randf_range(-0.19,0.19),1,-0.09).normalized()
    group.companion_piece(batch,Vector3.ZERO,lean,1.58,0.37)
    for i in rng.randi_range(4,6):
        var side := Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.39996)
        var axis := (lean+side*rng.randf_range(0.39,0.98)).normalized()
        var h := rng.randf_range(0.53,1.23)
        group.companion_piece(batch,side*0.26,axis,h,h*rng.randf_range(0.19,0.29))
    group._glass(root,batch,seed_v)
    preload("res://scripts/astra/copper_piece.gd").fit(root,batch.positions,size)
    return root

# Shared legacy prism helper. Positions are measured in prism radii.

const Facets := preload("res://scripts/astra/common/facets.gd")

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

# Clip whole growth polygons before beveling. The crossing edges form
# a new, closed fracture face, also used by the next strike.
static func _strike(polys: Array[PackedVector3Array], normals: PackedVector3Array, cut: Plane) -> void:
    var rim := PackedVector3Array()
    for i in polys.size():
        var poly := polys[i]
        if poly.is_empty(): continue
        var prev := poly[-1]
        var a := cut.distance_to(prev)
        for p in poly:
            var b := cut.distance_to(p)
            if (a<0.0)!=(b<0.0):
                var point := prev.lerp(p,a/(a-b))
                var duplicate := false
                for q in rim:
                    if q.distance_squared_to(point)<1e-9:
                        duplicate = true
                        break
                if not duplicate: rim.append(point)
            prev = p
            a = b
        polys[i] = clip(poly,cut.normal,cut.d)
    if rim.size()<3: return
    var center := Vector3.ZERO
    for p in rim: center += p
    center /= rim.size()
    var u := (rim[0]-center).normalized()
    var v := cut.normal.cross(u)
    var order: Array[Vector2] = []
    for i in rim.size():
        var d := rim[i]-center
        order.append(Vector2(atan2(d.dot(v),d.dot(u)),i))
    order.sort()
    var cap := PackedVector3Array()
    for pair in order: cap.append(rim[int(pair.y)])
    polys.append(cap)
    normals.append(cut.normal)

static func _finish(batch: Batch, gem: Facets, tint: Color, bevel: float, cuts: Array[Plane],
        tip: Vector3) -> Vector3:
    var polys := gem.growth_faces.duplicate()
    var normals := PackedVector3Array()
    for plane in gem.planes: normals.append(plane.normal)
    for cut in cuts:
        _strike(polys,normals,cut)
        gem.planes.append(cut)
    if not cuts.is_empty(): tip.y = -INF
    for i in polys.size():
        var fresh := i>=gem.aged
        var shade := tint
        if fresh: shade.b = 0.15
        face(batch,polys[i],normals[i],shade,bevel)
        for p in polys[i]:
            if p.y>tip.y: tip = p
    return tip

static func grow(batch: Batch, rng: RandomNumberGenerator, foot: Vector3, axis: Vector3,
        length: float, radius: float, roll: float, tint: Color, detail: bool = true, mantle: bool = false,
        facet: Facets = null, cuts: Array[Plane] = []) -> Vector3:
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
        if facet == null: facet = Facets.new(foot,frame,radius)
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
            facet.add(skirt, (b-a).cross(u-a).normalized() * signf((b-a).cross(u-a).dot(a+b+Vector3.DOWN*1.6)))
            var top := PackedVector3Array()
            var plane := planes[i]
            for p in ring:
                top.push_back(p + Vector3.UP * plane.dot(tip - p))
            for j in 6:
                var other := planes[j]
                sheet = clip(sheet, other, other.dot(tip))
                if j != i:
                    top = clip(top, other, other.dot(tip))
            facet.add(sheet, (b-a).cross(Vector3.UP)*-1.0)
            facet.add(top,plane)
        facet.add(collar,Vector3.DOWN)
        tip = _finish(batch,facet,tint,bevel,cuts,tip)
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
