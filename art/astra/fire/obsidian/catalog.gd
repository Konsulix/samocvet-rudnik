## Print specimen choices without building a mesh. Run with
## --headless --path godot -s <absolute path>/catalog.gd -- 512
extends SceneTree

func _init() -> void:
    var stone=load("res://scripts/astra/obsidian.gd")
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if not args.is_empty() else 512
    print("seed,form,body,host")
    for sd in range(1,total+1):
        var form: int=stone.Layout.choose(sd)
        var rng := RandomNumberGenerator.new()
        rng.seed=sd ^ 0x321CA5
        var host := -1 if form==stone.Layout.Form.FLAKE else rng.randi_range(0,2)
        print("%d,%s,%s,%d"%[sd,stone.Layout.FORMS[form],stone.Body.keys()[stone.variety(sd)],host])
    quit()
