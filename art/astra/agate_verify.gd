## Headless integration check. Run from the worktree with
## --headless --path godot -s <absolute path to this file> -- [seed count]
## Each build runs off the main thread. Inspect the returned meshes only
## on the caller, outside the build and outside its timing measurement.
extends SceneTree

const CASES := [17, 37, 106, 16, 15, 178, 33, 13, 69, 3, 10, 87, 21, 34, 74, 182, 43, 325]
var failures := 0
var checks := 0
var threads := 0
var labels := 0
var landings := 0
var kinds := {}
var forms := {}
var copies := {}
var generator: GDScript

func _init() -> void:
    run.call_deferred()

func check(ok: bool, sd: int, what: String) -> void:
    if not ok:
        failures += 1
        print("FAIL ", sd, " ", what)

# Front and back normals split at the silhouette. Weld coincident points
# before counting incident faces. Each edge must be used once in each direction.
func closed(v: PackedVector3Array, ix: PackedInt32Array) -> bool:
    var weld := {}
    var ids := PackedInt32Array()
    for p in v:
        ids.append(weld.get_or_add(p, weld.size()))
    var sides := {}
    for j in range(0, ix.size(), 3):
        var a := ids[ix[j+2]]
        for k in range(j, j+3):
            var b := ids[ix[k]]
            if a == b:
                return false
            var id := mini(a, b) * v.size() + maxi(a, b)
            var direction := 1 if a < b else 2
            var before: int = sides.get(id, 0)
            if before & direction:
                return false
            sides[id] = before | direction
            a = b
    return sides.size() * 2 == ix.size()

# An independent volume integral over the final triangles. Both surfaces
# of the vesicle have to close together, not along each patch of lava.
func volume(v: PackedVector3Array, ix: PackedInt32Array) -> float:
    var sum := 0.0
    for i in range(0, ix.size(), 3):
        sum += v[ix[i]].dot(v[ix[i+1]].cross(v[ix[i+2]]))
    return absf(sum) / 6.0

func seats(piece: Node3D, sd: int) -> void:
    var area: Array = piece.get_meta("life_area")
    var sparse: Array = piece.get_meta("life_spots")
    if piece.get_meta("rock_share").kind == "none":
        check(area.is_empty() and sparse.is_empty() and not piece.has_meta("life_top"), sd, "free nodule")
        return
    var top: Array = piece.get_meta("life_top")
    var field: Dictionary = piece.get_meta("life_field")
    check(not sparse.is_empty() and not area.is_empty(), sd, "no landings")
    for row: Array in area+sparse:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var hit: Dictionary = top[0].intersect_segment((p+Vector3.UP*3.0)*top[1],(p-Vector3.UP)*top[1])
        check(not hit.is_empty() and p.distance_to(hit.position/top[1])<0.0002, sd, "rock landing")
        check(n.is_normalized() and n.y>0.42 and row[2]>0, sd, "landing normal")
        for poly: PackedVector2Array in field.outlines:
            check(not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),poly), sd, "occupied shaft")
        landings += 1

func inspect(piece: Node3D, sd: int, detailed: bool) -> void:
    checks += 1
    var names: Dictionary = piece.get_meta("astra_genes")
    var points: Dictionary = piece.get_meta("grown")
    var shape: String = piece.get_meta("composition")
    var mass: Dictionary = piece.get_meta("mass")
    var loose := names.has("floater")
    check(names == generator.genes(sd), sd, "gene draw")
    check(points.size() == names.size(), sd, "gene count")
    check(piece.name == generator.TITLE, sd, "title")
    check(piece.has_node("Quartz") == names.has("agate_cave"), sd, "companion")
    check(piece.has_node("Matrix") != loose, sd, "host")
    check(piece.get_meta("rock_share") == generator.rock_share(sd), sd, "rock draw")
    check(mass.min > 0 and (mass.rock == 0) == loose, sd, "mass")
    var signature := [shape, names, points, piece.get_meta("rock_mineral"),
            piece.get_meta("astra_palette"), piece.get_meta("palette"), mass]
    var faces := 0
    var all_vertices := PackedVector3Array()
    var shell := PackedVector3Array()
    var order := PackedInt32Array()
    var quartz := 0.0
    var bounds := AABB()
    for stone in piece.get_children():
        if not stone is MeshInstance3D:
            continue
        var mesh: ArrayMesh = stone.mesh
        var arr := mesh.surface_get_arrays(0)
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
        all_vertices.append_array(stone.transform * v)
        signature.append(hash(arr))
        check(v.size() > 0 and ix.size() % 3 == 0, sd, "arrays")
        var valid := true
        for p in v:
            if not p.is_finite():
                valid = false
                break
        for i in ix:
            if i < 0 or i >= v.size():
                valid = false
                break
        check(valid, sd, "vertices and indices")
        @warning_ignore("integer_division")
        faces += ix.size() / 3
        if stone.has_meta("sprout"):
            continue
        check(stone.has_meta("base") == (stone.name == "Matrix"), sd, "rock marker")
        bounds = bounds.merge(mesh.get_aabb()) if bounds.has_volume() else mesh.get_aabb()
        if not valid or not detailed:
            continue
        if stone.name == "Quartz":
            check(closed(v, ix), sd, "quartz closure")
            quartz = volume(v, ix)
        else:
            for index in ix:
                order.append(index + shell.size())
            shell.append_array(v)
    check(faces > 0 and faces < 200000, sd, "triangle limit")
    check(is_equal_approx(mass.span, bounds.get_longest_axis_size()), sd, "span")
    if names.has("irid"):
        var area: float = piece.get_meta("irid_area")
        check(area > 0.0 and area <= 1.0, sd, "iridescence area")
    if detailed:
        seats(piece, sd)
        if names.has("enhydro"):
            var water = piece.get_node("Water")
            var extremes := PackedVector3Array()
            for sign_v in [-1, 1]:
                var up: Vector3 = water.pocket.transposed() * Vector3(sign_v*0.88, 0.23, -0.37)
                var end: Vector3 = water._ceiling(up)
                extremes.append(end)
                for side: Plane in water.channel:
                    check(side.distance_to(end) < 0.00005, sd, "gas position")
            check(extremes[0].distance_to(extremes[1]) > water.radius, sd, "gas travel")
        if names.has("sprout"):
            var tip: Array = points.sprout[0]
            var bed: Array = piece.get_meta("life_top")
            var origin: Vector3 = tip[0]
            var hit: Dictionary = bed[0].intersect_segment((origin+Vector3.UP*3.0)*bed[1],(origin-Vector3.UP)*bed[1])
            check(not hit.is_empty() and origin.distance_to(hit.position/bed[1])<0.0002, sd, "sprout anchor")
        var body := volume(shell, order)
        check(closed(shell, order), sd, "body closure")
        check(absf(body + quartz - mass.rock/1.47 - mass.units) < 0.00002, sd, "volume")
        check(absf((mass.units-quartz)*2.60 + quartz*2.65 - mass.min) < 0.00002, sd, "density")
    for key in names:
        labels += 1
        check(points.has(key) and points[key].size() == 1, sd, "anchor " + key)
        var anchor: Array = points[key][0]
        var n: Vector3 = anchor[1]
        check(n.is_finite() and n.is_normalized(), sd, "normal " + key)
        if key == "sprout":
            continue  # rock intersection, usually inside the triangle
        var found := false
        for p in all_vertices:
            if p.distance_squared_to(anchor[0]) < 0.00000001:
                found = true
                break
        check(found, sd, "placement " + key)
    forms[shape] = true
    kinds.merge(names)
    if detailed:
        copies[sd] = signature
        print("MESH ", sd, " ", shape, " ", faces, " ", names)
    elif copies.has(sd):
        check(signature == copies[sd], sd, "repeated build")

func run() -> void:
    generator = load("res://scripts/astra/agate.gd")
    var args := OS.get_cmdline_user_args()
    var count := int(args[0]) if args.size() else 64
    var seeds := CASES.duplicate()
    for i in range(1, count+1):
        if not i in CASES:
            seeds.append(i)
    seeds.append_array([0, -17, 65535, 20261227, 4294967295])
    var reverse_order := CASES.duplicate()
    reverse_order.reverse()
    seeds.append_array(reverse_order)
    for i in seeds.size():
        var sd: int = seeds[i]
        var worker := Thread.new()
        var err := worker.start(Callable(generator, "build").bind(sd))
        if err != OK:
            quit(2)
            return
        threads += 1
        while worker.is_alive():
            OS.delay_msec(3)
            await process_frame
        var piece := worker.wait_to_finish() as Node3D
        check(piece != null, sd, "worker result")
        if piece:
            inspect(piece, sd, i < CASES.size())
            piece.free()
    check(forms.size() == 7 and kinds.size() == 13, 0, "form and gene coverage")
    print("CHECKS ", checks, " builds on ", threads, " workers, ", labels,
            " anchors, ", landings, " landings, ", forms.size(), " forms, ", kinds.size(), " genes, failures ", failures)
    quit(int(failures != 0 or checks != seeds.size()))
