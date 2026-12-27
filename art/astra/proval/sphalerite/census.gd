## Fast deterministic selection without instantiating any render resources.
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var model := load("res://scripts/astra/sphalerite.gd") as GDScript
    var g = model.new()
    var totals := PackedInt32Array()
    totals.resize(g.FORMS.size())
    var counts := {}
    var output := FileAccess.open(args[0],FileAccess.WRITE)
    output.store_line("seed,form,colour,rock,share,weather,side,genes")
    for s in range(1,int(args[1])+1):
        g.roll(s)
        totals[g.form]+=1
        for key in g.labels: counts[key]=counts.get(key,0)+1
        output.store_line("%s,%s,%s,%s,%s,%.2f,%s,%s" % [s,
                g.FORMS[g.form],g.COLOURS[g.colour],g.rock_kind if g.form!=7 else -1,
                g.share.kind,g.weather,int(g.hand)," ".join(g.labels.keys())])
    output.close()
    print("CENSUS ",totals," ",counts)
    quit()
