## Run as --headless --path godot --script <absolute path> -- 4096 <out.csv>
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var plan := load("res://scripts/astra/hauyne_plan.gd") as GDScript
    var table := FileAccess.open(args[1],FileAccess.WRITE)
    table.store_line("seed,form,heart,rock,guest,eroded,hand,density,clarity,cut,second")
    for sd in range(1,int(args[0])+1):
        var p = plan.new(sd)
        table.store_line("%d,%s,%s,%d,%d,%d,%d,%.3f,%.3f,%.3f,%d"%[
            sd,p.FORMS[p.form],p.HUES[p.heart],p.palette,p.guest,int(p.eroded),
            int(p.hand),p.opacity,p.purity,p.cut,int(p.overgrown)])
    table.close()
    quit()
