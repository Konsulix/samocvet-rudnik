## Top-down survey of the lava, in the same frame as the card's growers.
## The body is a standing slice, so neither the apparent edge in the
## polished face nor its bounding box tells us where a root can stand.
extends RefCounted

const Body := preload("res://scripts/astra/agate_body.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SCALE := 64.0
const STRIPS := 12
const SIDE := 88

# Assign whole triangles to strips. Each hull covers every point of the
# projected triangles, even across a strip boundary. The gaps between
# the two lobes and the shoulders of a spire remain useful to the grower.
static func _guard(faces: PackedVector3Array, box: AABB, bins: Array) -> void:
    var rate := STRIPS / box.size.x
    for i in range(0, faces.size(), 3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        var bin := clampi(int((a.x - box.position.x) * rate), 0, STRIPS-1)
        var points: PackedVector2Array = bins[bin]
        points.append(Vector2(a.x, a.z))
        points.append(Vector2(b.x, b.z))
        points.append(Vector2(c.x, c.z))

static func _shadow(body: Body, crystals: PackedVector3Array) -> Array:
    var bins := []
    for j in STRIPS:
        bins.append(PackedVector2Array())
    _guard(body.silica_faces, body.bounds, bins)
    _guard(crystals, body.bounds, bins)
    var result := []
    for cloud: PackedVector2Array in bins:
        if cloud.size() >= 3:
            var hull := Geometry2D.convex_hull(cloud)
            if hull.size() >= 4:
                result.append(hull)
    return result

static func guard_buds(root: Node3D) -> void:
    # Sprout reserves each foot in the two landing maps and appends the
    # full triangle soup for flight. Also protect the tallest tips from
    # overhanging fronds while the group is still hidden in the matrix.
    var parts: Array = root.get_meta("life_geometry", [])
    var shadows: Array = root.get_meta("life_field").outlines
    for i in range(3, parts.size()):
        var points := PackedVector2Array()
        for p: Vector3 in parts[i]:
            points.append(Vector2(p.x, p.z))
        var outline := Geometry2D.convex_hull(points)
        shadows.append(outline)
        var box := Rect2(outline[0], Vector2.ZERO)
        for p in outline:
            box = box.expand(p)
        var reach := box.size.length()*0.51
        var mid := box.get_center()
        Ground.reserve(root, Vector3(mid.x, 0.0, mid.y), reach)

# A lower bound on distance to the nearest blocked cell. The half-cell
# inset accounts for roots anywhere within the boundary sample.
static func _distance(grid: PackedInt32Array, nx: int, nz: int) -> void:
    for direction: int in [1, -1]:
        var step := direction * nx
        var i := nx+1 if direction > 0 else nx*nz-nx-2
        for row in nz-2:
            for col in nx-2:
                if grid[i]:
                    var a := mini(grid[i-direction], grid[i-step])
                    var b := mini(grid[i-step-direction], grid[i-step+direction])
                    grid[i] = mini(grid[i], 1+mini(a, b))
                i += direction
            i += 2*direction

static func publish(root: Node3D, body: Body, crystals: PackedVector3Array) -> void:
    var bed := TriangleMesh.new()
    bed.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE) * body.rock_faces)
    if Survey.ground:
        root.set_meta("life_top", [bed, SCALE])
    var shadows := _shadow(body, crystals)
    var lo := body.bounds.position
    var sz := body.bounds.size
    var cell := maxf(sz.x, sz.z) / SIDE
    var nx := ceili(sz.x/cell)+2
    var nz := ceili(sz.z/cell)+2
    var grid := PackedInt32Array()
    grid.resize(nx*nz)
    var sites := []
    var samples := PackedInt32Array()
    var free := 0
    var total := 0
    for j in range(1, nz-1):
        var z := lo.z + cell * (j-0.5)
        for i in range(1, nx-1):
            var x := lo.x + cell * (i-0.5)
            var from := Vector3(x, lo.y+sz.y+0.1, z)
            var hit := bed.intersect_segment(from*SCALE, (from-Vector3.UP*(sz.y+0.2))*SCALE)
            if hit.is_empty():
                continue
            total += 1
            var q := Vector2(x, z)
            var blocked := false
            for hull: PackedVector2Array in shadows:
                if Geometry2D.is_point_in_polygon(q, hull):
                    blocked = true
                    break
            if blocked:
                continue
            free += 1
            var k := i+j*nx
            grid[k] = SIDE
            if hit.normal.y > 0.43:
                sites.append([hit.position/SCALE, hit.normal])
                samples.append(k)
    _distance(grid, nx, nz)
    var area := []
    var spots := []
    var stride := maxf(1.0, sites.size()/540.0)
    for j in ceili(sites.size()/stride):
        var i := mini(sites.size()-1, floori((j+0.5)*stride))
        var room := cell * (grid[samples[i]] - 0.8)
        if room < cell*0.26:
            continue
        var row: Array = sites[i]
        row.append(room)
        area.append(row)
    area.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
    for site: Array in area:
        var apart := true
        for near: Array in spots:
            if near[0].distance_squared_to(site[0]) < 22.0*cell*cell:
                apart = false
                break
        if apart:
            spots.append(site)
            if spots.size() == 48:
                break
    root.set_meta("life_field", {outlines=shadows})
    root.set_meta("life_area", area)
    root.set_meta("life_spots", spots)
    root.set_meta("companion_slot", {})
    root.set_meta("open_rock", float(free)/maxi(1,total))
