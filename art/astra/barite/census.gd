## A light-weight catalogue from the same recipe used by build().
## --script <absolute path> -- 2000 [absolute output path]
extends SceneTree

const Plan := preload("res://scripts/astra/barite_plan.gd")


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 2000
    var rows := PackedStringArray(["seed,rock,share,form,colour,zone,haze,genes"])
    var found := {}
    for sd in range(1,total+1):
        var plan := Plan.new(sd)
        for k in plan.badges:
            if not found.has(k):
                found[k] = []
            found[k].append(sd)
        var free: bool = plan.share.kind=="none"
        var host: String = "-" if free else Plan.Rock.keys()[plan.rock]
        rows.append("%d,%s,%s,%s,%s,%s,%.3f,%s" % [sd,host,plan.share.kind,
            Plan.HABITS[plan.form],Plan.COLORS[plan.color],Plan.Zone.keys()[plan.zone],plan.haze,
            " ".join(plan.badges.keys())])
    if args.size()>1:
        var file := FileAccess.open(args[1],FileAccess.WRITE)
        file.store_line("\n".join(rows))
        file.close()
    for k: String in found:
        print("BAR ",k," ",found[k].size()," / ",total, " ",found[k].slice(0,12))
    quit()
