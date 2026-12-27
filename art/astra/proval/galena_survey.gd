## Seed finder. Run headless in the game project with an optional count.
extends SceneTree

const Galena := preload("res://scripts/astra/galena.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if not args.is_empty() else 200
    var g := Galena.new()
    var plans := {}
    for sd in range(1,total+1):
        g.roll_find(sd)
        var label: String = Galena.Layout[g.layout]
        if g.floating: label = "floater "+label
        if g.blue: label += " irid"
        if g.split: label += " split"
        if g.badges.has("druzy"): label += " druzy"
        if g.badges.has("sprout"): label += " sprout"
        if g.guest>0: label += " "+Galena.Company.TYPES[g.guest]
        if args.has("qualities"):
            print("FIND ",sd,"  ",label,"  age=%.3f  tone=%.3f"%[g.age,g.temper])
        if not plans.has(label): plans[label] = []
        plans[label].append(sd)
    for key in plans: print("PLAN ",key," ",plans[key].size()," ",plans[key].slice(0,20))
    quit()
