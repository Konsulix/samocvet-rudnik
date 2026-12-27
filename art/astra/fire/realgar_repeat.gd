## Same seed on a fresh worker and on the main thread. Inspect arrays only
## here on the main thread, after the worker has returned its detached node.
extends SceneTree

const Stone := preload("res://scripts/astra/realgar.gd")

func _init() -> void:
    _check.call_deferred()

func _build(sd: int) -> Node3D:
    return Stone.build(sd)

func _check() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds := args[0].split(",") if args.size() else "85,19,25,12,89,33".split(",")
    var failures := 0
    var badges := {}
    for key in seeds:
        var sd := int(key)
        var worker := Thread.new()
        if worker.start(_build.bind(sd)) != OK:
            quit(2)
            return
        var first := Stone.build(sd)
        while worker.is_alive():
            await process_frame
        var second := worker.wait_to_finish() as Node3D
        var good := is_instance_valid(first) and is_instance_valid(second)
        var verts := 0
        var refs := 0
        if good:
            for tag in ["astra_genes","grown","glow","mass"]:
                good = good and first.has_meta(tag) and second.has_meta(tag)
                good = good and first.get_meta(tag)==second.get_meta(tag)
            var genes: Dictionary = first.get_meta("astra_genes")
            var pins: Dictionary = first.get_meta("grown")
            badges.merge(genes)
            good = good and genes.size()>=2 and genes.size()<=4 and genes.keys()==pins.keys()
            for id in pins:
                var pin: Array = pins[id][0]
                good = good and pin[0].is_finite() and pin[1].is_normalized()
            var n_meshes := 2+int(genes.has("realgar_molt"))
            n_meshes += int(genes.has("realgar_calcite") or genes.has("realgar_orpiment"))
            good = good and first.get_child_count()==n_meshes
            good = good and first.get_child_count()==second.get_child_count()
        if good:
            for i in first.get_child_count():
                var a := first.get_child(i) as MeshInstance3D
                var b := second.get_child(i) as MeshInstance3D
                good = good and a.name==b.name and a.mesh.get_surface_count()==1 and b.mesh.get_surface_count()==1
                if not good:
                    break
                good = good and a.mesh!=b.mesh and a.get_active_material(0)!=b.get_active_material(0)
                var arrays := a.mesh.surface_get_arrays(0)
                good = good and arrays==b.mesh.surface_get_arrays(0)
                if not good or arrays.size()!=Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX]==null or arrays[Mesh.ARRAY_NORMAL]==null:
                    good = false
                    break
                var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
                var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
                good = good and pos.size()>0 and normals.size()==pos.size()
                for p in pos:
                    if not p.is_finite():
                        good = false
                        break
                for n in normals:
                    if not n.is_normalized():
                        good = false
                        break
                verts += pos.size()
                refs += pos.size() if arrays[Mesh.ARRAY_INDEX]==null else arrays[Mesh.ARRAY_INDEX].size()
        good = good and refs%3==0 and refs<=600000
        print("REPEAT ",sd," equal_and_valid=",good," vertices=",verts," refs=",refs," triangles=",int(refs/3.0))
        if not good:
            failures += 1
        if is_instance_valid(first): first.free()
        if is_instance_valid(second): second.free()
    print("RESULT ",seeds.size()," different_threads failures=",failures," distinct_badges=",badges.size())
    quit(1 if failures else 0)
