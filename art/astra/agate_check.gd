## -- <csv file> [number of seeds]. A catalogue without building meshes.
extends SceneTree

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var script = load("res://scripts/astra/agate.gd")
    var output := FileAccess.open(args[0], FileAccess.WRITE)
    output.store_csv_line(["seed", "form", "palette", "host", "genes"])
    var rows := int(args[1]) if args.size() > 1 else 1000
    var census := {}
    for sd in range(1, rows + 1):
        var plan: Dictionary = script.traits(sd)
        for key in plan.chips:
            census[key] = census.get(key, 0) + 1
        output.store_csv_line([str(sd), plan.shape, script.Bands.PALETTE_NAMES[plan.palette],
                script.ROCKS[plan.rock], " ".join(plan.chips.keys())])
    output.close()
    print("CENSUS ", rows, " ", census)
    quit()
