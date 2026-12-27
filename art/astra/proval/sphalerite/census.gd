## Fast deterministic selection without instantiating any render resources.
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var model := load("res://scripts/astra/sphalerite.gd") as GDScript
    var g = model.new()
    var totals := PackedInt32Array([0,0,0,0,0,0])
    var output := FileAccess.open(args[0],FileAccess.WRITE)
    output.store_line("seed,form,colour,rock,spar,lead,bands,ribs,wear,side")
    for s in range(1,int(args[1])+1):
        g.roll(s)
        totals[g.form]+=1
        output.store_line("%s,%s,%s,%s,%s,%s,%s,%s,%.2f,%s" % [s,
                g.FORMS[g.form],g.COLOURS[g.colour],g.rock_kind if g.form!=3 else -1,
                int(g.with_spar),int(g.with_lead),int(g.with_bands),int(g.with_ribs),
                g.weather,int(g.hand)])
    output.close()
    print("CENSUS ",totals)
    g.root.free()
    quit()
