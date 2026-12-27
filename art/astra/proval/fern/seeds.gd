## Show seeded combinations without building any geometry.
extends SceneTree

func _init() -> void:
    var script := load("res://scripts/astra/fern.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() > 0 else 128
    var groups := {}
    for i in range(1, total + 1):
        var plan: Vector4i = script.plan(i)
        var key := str(plan.x, plan.y, plan.z, plan.w)
        if not groups.has(key):
            groups[key] = PackedInt32Array()
        groups[key].append(i)
    var keys := groups.keys()
    keys.sort()
    for key in keys:
        print("ROLL ", key, " ", groups[key])
    quit()
