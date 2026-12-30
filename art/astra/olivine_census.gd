## From the worktree root: --headless --path godot -s <this file> -- <csv> <count>
extends SceneTree

const Plan := preload("res://scripts/astra/olivine_plan.gd")

static func _static_init() -> void:
    var args := OS.get_cmdline_user_args()
    var f := FileAccess.open(args[0],FileAccess.WRITE)
    f.store_csv_line(["sd","form","palette","host","wear","hand","heart","guest","genes"])
    var kinds := {}
    var hosts := {}
    var genes := {}
    for sd in range(1,1+int(args[1])):
        var p := Plan.new(sd)
        var form: String=Plan.FORMS[p.form]
        kinds[form]=kinds.get(form,0)+1
        hosts[p.host]=hosts.get(p.host,0)+1
        for key in p.badges: genes[key]=genes.get(key,0)+1
        f.store_csv_line([str(sd),form,Plan.PALETTE[p.palette],str(p.host),"%.3f"%p.wear,
                str(p.hand),p.heart,p.guest," ".join(p.badges.keys())])
    f.close()
    print("FORMS ",kinds)
    print("HOST ",hosts)
    print("GENES ",genes)

func _init() -> void:
    quit()
