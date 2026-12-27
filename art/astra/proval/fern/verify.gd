## --headless --path godot -s <absolute path> -- 1,2,3 [more sequential builds]
## The worker only builds. Inspection, including retrieval of mesh arrays,
## runs after it has finished and stays entirely outside the generator.
extends SceneTree

var generator: GDScript
var errors := 0
var max_faces := 0
var slowest := 0
var badges := {}
var trials := 0

func check(ok: bool, message: String) -> void:
    if ok: return
    print("FAILED ", message)
    errors += 1

func fingerprint(obj: Node3D, sd: int, detailed: bool) -> Array:
    var pins: Dictionary = obj.get_meta("grown")
    var genes: Dictionary = obj.get_meta("astra_genes")
    var key := [genes, pins, obj.get_meta("glow")]
    var faces := 0
    var bounds := AABB()
    for part in obj.get_children():
        var mesh: ArrayMesh = part.mesh
        var box := mesh.get_aabb()
        check(box.is_finite() and box.has_volume(), "%d bad mesh bounds" % sd)
        bounds = bounds.merge(box) if bounds.has_volume() else box
        for i in mesh.get_surface_count():
            var count := mesh.surface_get_array_index_len(i)
            faces += floori(count / 3.0)
            if not detailed:
                continue
            var data := mesh.surface_get_arrays(i)
            var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
            for p in points:
                if not p.is_finite():
                    check(false, "%d non-finite vertex" % sd)
                    break
            for index in data[Mesh.ARRAY_INDEX]:
                if index < 0 or index >= points.size():
                    check(false, "%d mesh index" % sd)
                    break
            key.append([part.name, points.size(), count, hash(data)])
    for name in genes:
        badges[name] = true
        check(pins.has(name) and pins[name].size() > 0, "%d missing badge %s" % [sd, name])
        if not pins.has(name): continue
        for entry in pins[name]:
            var n: Vector3 = entry[1]
            check(bounds.grow(0.03).has_point(entry[0]) and n.is_normalized(), "%d bad anchor %s" % [sd, name])
    check(genes.size() == pins.size() and genes.size() in [2,3], "%d labels" % sd)
    check(faces > 0 and faces < 200000, "%d cost %d" % [sd,faces])
    max_faces = maxi(max_faces, faces)
    key.append(faces)
    obj.free()
    return key

func construct(sd: int) -> Node3D:
    return generator.build(sd)

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    generator = load("res://scripts/astra/fern.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var seeds := args[0].split(",", false)
    for code in seeds:
        var sd := int(code)
        var worker := Thread.new()
        check(worker.start(construct.bind(sd)) == OK, "Could not start worker")
        # Pump the main loop while a worker is importing cold resources.
        while worker.is_alive():
            await process_frame
        var stone: Node3D = worker.wait_to_finish()
        var a := fingerprint(stone, sd, true)
        var b := fingerprint(construct(sd), sd, true)
        check(a == b, "%d worker and main thread differ" % sd)
        print("COMPARE ", sd, " ", "match" if a == b else "mismatch", " ", a[-1], " ", a[0])
        trials += 2
    var more := int(args[1]) if args.size() > 1 else 0
    for sd in range(1, more + 1):
        if sd % 5 == 0:
            await process_frame
        var start := Time.get_ticks_usec()
        var stone := construct(sd)
        slowest = maxi(slowest, int((Time.get_ticks_usec()-start)*0.001))
        fingerprint(stone, sd, false)
        trials += 1
    print("CHECK ", trials, " builds, ", errors, " failures, ", max_faces, " max faces, ",
        slowest, " ms max sequential, ", badges.size(), " badges ", badges.keys())
    quit(1 if errors else 0)
