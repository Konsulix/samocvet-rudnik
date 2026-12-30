## Seed index independent of the display driver or the layout preview.
extends SceneTree
const Growth := preload("res://scripts/astra/sulphur_growth.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size()>0 else 96
    var tally := {}
    for key in Growth.ID: tally[key] = []
    for i in range(1,total+1):
        var g := Growth.new(i)
        var key: String = Growth.ID[g.form]
        tally[key].append(i)
        print("ROLL ",i,",",key,",",g.palette,",",g.interior,",",g.guest,",",int(g.hopper),",",g.damage,",",g.honey,",",g.mist)
    for key in tally: print("INDEX ",key," ",tally[key])
    quit()
