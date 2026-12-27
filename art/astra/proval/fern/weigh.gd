extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var g := load("res://scripts/astra/fern.gd") as GDScript
    var checks := 0
    var max_ms := 0.0
    var max_tri := 0
    var bad := 0
    for sd in range(1,49):
        var span := 0.0
        var units := INF
        for cond in [100,80,60,35]:
            var begin := Time.get_ticks_usec()
            var obj: Node3D = g.build(sd,{integ=cond})
            var ms := (Time.get_ticks_usec()-begin)*0.001
            var mass: Dictionary = obj.get_meta("mass")
            if cond==100: span = obj.get_meta("fragment_span")
            if not is_equal_approx(span,mass.span) or mass.units>=units or obj.get_meta("astra_genes")!=g.genes(sd):
                print("DRIFT ",sd," ",cond," ",span," ",mass.span," ",units," ",mass.units)
                bad += 1
            units = mass.units
            var tri := 0
            for part in obj.get_children():
                var mesh: ArrayMesh = part.mesh
                for i in mesh.get_surface_count():
                    var n := mesh.surface_get_array_index_len(i)
                    tri += (n if n else mesh.surface_get_array_len(i))/3
            if cond<100:
                checks += 1
                max_ms = maxf(max_ms,ms)
                max_tri = maxi(max_tri,tri)
            obj.free()
        await process_frame
    print("SCALE damaged ",checks," builds, ",bad," failures, ",max_ms," ms, ",max_tri," triangles")
    quit(1 if bad else 0)
