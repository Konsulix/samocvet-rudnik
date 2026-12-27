## -- <csv file> [number of seeds]. A catalogue without building meshes.
extends SceneTree

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var script = load("res://scripts/astra/agate.gd")
    var output := FileAccess.open(args[0], FileAccess.WRITE)
    output.store_csv_line(["seed", "form", "palette", "host", "genes", "rock_share", "waterline", "eyes", "film"])
    var rows := int(args[1]) if args.size() > 1 else 1000
    var census := {}
    var start := Time.get_ticks_usec()
    for sd in range(1,rows+1):
        script.genes(sd)
    print("FAST GENES ", rows, " draws in ", Time.get_ticks_usec()-start, " us")
    for sd in range(1, rows + 1):
        var plan: Dictionary = script.traits(sd)
        if plan.chips != script.genes(sd) or plan.chips.size() > 5:
            push_error("Census mismatch at " + str(sd))
            quit(2)
            return
        for key in plan.chips:
            census[key] = census.get(key, 0) + 1
        output.store_csv_line([str(sd), plan.shape, script.Bands.PALETTE_NAMES[plan.palette],
                "" if plan.loose else script.ROCKS[plan.rock], " ".join(plan.chips.keys()),
                script.rock_share(sd).kind, str(plan.water), str(plan.eyes), str(plan.film)])
    output.close()
    print("CENSUS ", rows, " ", census)
    quit()
