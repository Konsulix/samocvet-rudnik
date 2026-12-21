## --headless --path godot -s <absolute script path> -- <output dir> <before|after> <species...>
extends SceneTree

func _init() -> void:
    run.call_deferred()

func chips(stone: Node3D) -> Array:
    var labels: Dictionary = stone.get_meta("astra_genes")
    var pins: Dictionary = stone.get_meta("grown")
    var counts := []
    for key in pins:
        counts.append([key,pins[key].size()])
    return [labels.keys(),labels.values(),counts]

func valid(stone: Node3D, meta: Dictionary) -> bool:
    var has_rock: bool = meta.rock>0
    if has_rock!=meta.has("rock_mineral"): return false
    if meta.has("skull_genes") and has_rock!=(meta.skull_genes.show=="rock"): return false
    if meta.has("rock_kind") and meta.rock_kind!=meta.get("rock_mineral","none"): return false
    if stone.has_meta("matrix") and stone.get_meta("matrix").to_lower()!=meta.rock_mineral: return false
    var tuft := stone.get_node_or_null("Tufts")
    if (tuft!=null)!=meta.has("tuft_forms") or meta.has("tuft_forms")!=meta.astra_genes.has("tufts"): return false
    if tuft:
        if not tuft is MeshInstance3D or tuft.mesh.get_surface_count()==0: return false
        if meta.tuft_forms!=[meta.tuft_style.get_slice("-",0)]: return false
    return true

func run() -> void:
    paused = true
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var after := args[1]=="after"
    var errors := 0
    for species in args.slice(2):
        var gen := load("res://scripts/astra/"+species+".gd") as GDScript
        var path := args[0].path_join(species)
        var baseline := FileAccess.open(path+".before",FileAccess.READ if after else FileAccess.WRITE)
        var rows := FileAccess.open(path+".jsonl",FileAccess.WRITE) if after else null
        for sd in range(1,201 if after else 41):
            var stone: Node3D = gen.build(sd)
            var snap := []
            if sd<=40:
                snap = [gen.genes(sd) if gen.has_method("genes") else null,chips(stone)]
            life.grow_rolled(stone,sd)
            if sd<=40:
                snap.append(chips(stone))
                var line := JSON.stringify(snap,"",false,true)
                if after:
                    if baseline.get_line()!=line:
                        print("DIFF ",species," ",sd," ",line)
                        errors+=1
                else:
                    baseline.store_line(line)
            if after:
                var meta := {}
                for key in ["tuft_forms","tuft_style","rock_mineral","rock_kind","gold_perched","gold_after_pyrite","composition","skull_genes","astra_genes"]:
                    if stone.has_meta(key): meta[key]=stone.get_meta(key)
                meta.seed=sd
                meta.rock=stone.get_meta("mass").rock
                if not valid(stone,meta):
                    print("INVALID ",species," ",sd," ",meta)
                    errors+=1
                rows.store_line(JSON.stringify(meta))
            stone.free()
        baseline.close()
        if rows: rows.close()
        print("CHECKED ",species," errors ",errors)
    quit(1 if errors else 0)
