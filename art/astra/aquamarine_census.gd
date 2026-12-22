## Run with --headless --path godot -s <absolute path> -- <output.csv> [roll]
## The shipping seed-only hook is checked against the recipe on every row.
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var roll := load("res://scripts/astra/aquamarine_roll.gd") as GDScript
    var species: GDScript
    if not args.has("roll"):
        species = load("res://scripts/astra/aquamarine.gd")
    var output := FileAccess.open(args[0],FileAccess.WRITE)
    output.store_csv_line(["seed","composition","rock","matrix","genes"])
    var stats := {}
    var start := Time.get_ticks_usec()
    for sd in range(1,2001):
        var recipe = roll.new(sd)
        var genes: Dictionary = species.genes(sd) if species else recipe.badges
        assert(genes==recipe.badges and genes.size()<=5)
        if species: assert(recipe.share==species.rock_share(sd))
        var name: String = roll.LAYOUT[recipe.form]
        output.store_csv_line([str(sd),name,recipe.share.kind,str(recipe.matrix) if recipe.form!=roll.Form.FREE else "", " ".join(genes.keys())])
        for key in ["form/"+name,"rock/"+recipe.share.kind,"count/"+str(genes.size())]+genes.keys():
            if not stats.has(key): stats[key]=[]
            stats[key].append(sd)
    output.close()
    print("CENSUS 2000 %.2f ms" % ((Time.get_ticks_usec()-start)*0.001))
    var keys := stats.keys()
    keys.sort()
    for key in keys:
        print("%-31s %4d %5.2f%%  %s"%[key,stats[key].size(),0.05*stats[key].size(),stats[key].slice(0,8)])
    quit()
