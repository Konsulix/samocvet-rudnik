## Headless integration check. Run from the worktree with
## --headless --path godot -s <absolute path to this file> -- [seed count]
## Each build runs off the main thread. Inspect the returned meshes only
## on the caller, outside the build and outside its timing measurement.
extends SceneTree

const CASES := [17, 37, 106, 16, 15, 178]
var failures := 0
var checks := 0
var threads := 0
var labels := 0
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

func inspect(piece: Node3D, sd: int, detailed: bool) -> void:
    checks += 1
    var names: Dictionary = piece.get_meta("astra_genes")
    var points: Dictionary = piece.get_meta("grown")
    var shape: String = piece.get_meta("composition")
    check(names == generator.genes(sd), sd, "gene draw")
    check(points.size() == names.size(), sd, "gene count")
    check(piece.name == generator.TITLE, sd, "title")
    check(piece.get_child_count() == (2 if "agate_cave" in names else 1), sd, "companion")
    var signature := [shape, names, points, piece.get_meta("rock_mineral"), piece.get_meta("astra_palette")]
    var faces := 0
    var all_vertices := PackedVector3Array()
    for stone in piece.get_children():
        var mesh: ArrayMesh = stone.mesh
        var arr := mesh.surface_get_arrays(0)
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
        all_vertices.append_array(v)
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
        if valid and detailed:
            check(closed(v, ix), sd, "closed mesh " + str(stone.name))
        @warning_ignore("integer_division")
        faces += ix.size() / 3
    check(faces > 0 and faces < 200000, sd, "triangle limit")
    for key in names:
        labels += 1
        check(points.has(key) and points[key].size() == 1, sd, "anchor " + key)
        var anchor: Array = points[key][0]
        var n: Vector3 = anchor[1]
        check(n.is_finite() and n.is_normalized(), sd, "normal " + key)
        var found := false
        for p in all_vertices:
            if p.distance_squared_to(anchor[0]) < 0.00000001:
                found = true
                break
        check(found, sd, "placement " + key)
    if detailed:
        kinds.merge(names)
        forms[shape] = true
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
            await process_frame
        var piece := worker.wait_to_finish() as Node3D
        check(piece != null, sd, "worker result")
        if piece:
            inspect(piece, sd, i < CASES.size())
            piece.free()
    check(forms.size() == 6 and kinds.size() == 7, 0, "sheet coverage")
    print("CHECKS ", checks, " builds on ", threads, " workers, ", labels,
            " anchors, ", forms.size(), " forms, ", kinds.size(), " genes, failures ", failures)
    quit(int(failures != 0 or checks != seeds.size()))
