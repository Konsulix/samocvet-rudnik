## Build ordered and shuffled catalogues on independent worker threads.
## Read the CPU-side mesh arrays only after joining both workers.
extends SceneTree

const Barite := preload("res://scripts/astra/barite.gd")


static func construct(batch: Array) -> Dictionary:
    var models := {}
    for sd in batch:
        models[sd] = Barite.build(sd)
    return models


static func signature(model: Node3D) -> Array:
    var state := [model.name,model.get_meta("mass"),model.get_meta("glow"),
        model.get_meta("astra_genes"),model.get_meta("grown"),model.get_meta("composition"),
        model.get_meta("palette"),model.get_meta("rock_share"),model.get_meta("irid_area",0.0),
        hash(model.get_meta("life_spots")),hash(model.get_meta("life_area"))]
    for part in model.get_children():
        if not part is MeshInstance3D: continue
        var mesh: ArrayMesh = part.mesh
        var mat: ShaderMaterial = mesh.surface_get_material(0)
        state.append([part.name,part.transform,mesh.get_aabb(),hash(mesh.surface_get_arrays(0))])
        for key in ["pivots","spins","bounds","profiles","nearby","absorbance",
                "other_dye","phase","living","damaged","buried","irid_area","layer_kind","band","fresh","crust","host_shift",
                "strata","rock_span","contact_points"]:
            var data: Variant = mat.get_shader_parameter(key)
            if data!=null: state.append([key,data])
    return state


func _init() -> void:
    var seeds := [0,1,2,7,8,14,17,21,50,53,58,98,313,319,1059,1587,1902,
        -326,2147483647,4294967297,9223372036854775807]
    var args := OS.get_cmdline_user_args()
    if not args.is_empty():
        for key in args[0].split(",",false):
            if not seeds.has(int(key)): seeds.append(int(key))
    var failed := 0
    var names := {}
    var count := 0
    for start in range(0,seeds.size(),4):
        var group := seeds.slice(start,start+4)
        var backwards := group.duplicate()
        backwards.reverse()
        var a := Thread.new()
        var b := Thread.new()
        a.start(construct.bind(group))
        b.start(construct.bind(backwards))
        var first: Dictionary = a.wait_to_finish()
        var second: Dictionary = b.wait_to_finish()
        for sd in group:
            var x: Node3D = first[sd]
            var y: Node3D = second[sd]
            var s1 := signature(x)
            var s2 := signature(y)
            if s1!=s2:
                failed += 1
                print("BAR difference ",sd)
                for j in mini(s1.size(),s2.size()):
                    if s1[j]!=s2[j]:
                        print("BAR field ",j," ",str(s1[j]).left(160)," vs ",str(s2[j]).left(160))
                        break
            names.merge(x.get_meta("astra_genes"))
            x.free()
            y.free()
            count += 1
    print("BAR repeat ",count," seed pairs, ",names.size()," different badges, ",failed," mismatches")
    quit(int(failed>0))
