## Prepare imported scan arrays in headless Godot. This tiny CPU-only
## resource keeps mesh downloads and OBJ parsing out of the card worker.
## --headless --path godot --script <absolute path to art/astra/bake_scans.gd>
extends SceneTree

func _init() -> void:
    var source := ["fern3d/frond_a","fern3d/frond_b"]
    source.append_array(["fungi/agaric_gold_a", "fungi/agaric_gold_b", "fungi/agaric_red",
            "fungi/bolete_wine", "fungi/bolete_suede",
            "fungi/panther_0", "fungi/panther_1", "fungi/panther_2"])
    for entry: String in source:
        var path := "res://assets/specimen/"+entry+".obj"
        var original := load(path) as Mesh
        if not original or original.get_surface_count()!=1:
            quit(1)
            return
        var arrays := original.surface_get_arrays(0)
        var data := Resource.new()
        data.set_meta("shape",arrays)
        var err := ResourceSaver.save(data,"res://assets/astra/"+entry.get_file()+"_scan.res",ResourceSaver.FLAG_COMPRESS)
        print("BAKE ",entry," ",original.get_aabb()," ",error_string(err))
        if err:
            quit(err)
            return
    quit()
