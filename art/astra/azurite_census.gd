## godot --headless --path godot -s <absolute path> -- <csv file>
extends SceneTree

func _init() -> void:
    var az := load("res://scripts/astra/azurite.gd") as GDScript
    var out := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
    out.store_csv_line(["seed","composition","rock","count","keys"])
    var counts := {}
    var start := Time.get_ticks_usec()
    for sd in range(1,2001):
        var genes: Dictionary = az.genes(sd)
        var habit: String = az.HABITS[az.habit(sd)]
        var slab: String = az.rock_share(sd).kind
        for key in [habit,slab,genes.size()] + genes.keys():
            counts[key] = counts.get(key,0)+1
        out.store_csv_line([str(sd),habit,slab,str(genes.size())," ".join(genes.keys())])
    out.close()
    print("CENSUS ",counts," in ",Time.get_ticks_usec()-start," us including CSV")
    quit()
