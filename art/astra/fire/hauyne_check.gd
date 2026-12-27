## --headless --path godot -s <absolute path> -- 2000 <out.csv>
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var species := load("res://scripts/astra/hauyne.gd") as GDScript
    var plan := load("res://scripts/astra/hauyne_plan.gd") as GDScript
    var table := FileAccess.open(args[1],FileAccess.WRITE)
    var counts := {}
    var start := Time.get_ticks_usec()
    table.store_line("seed,form,rock,bed,genes")
    for sd in range(1,int(args[0])+1):
        var p = plan.new(sd)
        var keys: Array = species.genes(sd).keys()
        var layout: String = "Resorbed" if p.eroded else p.FORMS[p.form]
        for k in keys: counts[k] = counts.get(k,0)+1
        table.store_line("%d,%s,%d,%s,%s"%[sd,layout,p.palette,p.share.kind," ".join(keys)])
    table.close()
    print("COUNTS ",counts," in ",Time.get_ticks_usec()-start," us including CSV and two plans")
    quit()
