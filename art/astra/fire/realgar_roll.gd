## Catalogue the rolls without rendering. Pass sample count and optional CSV path.
extends SceneTree

const Group := preload("res://scripts/astra/realgar_group.gd")

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    # The game's optional life library needs the autoloads in place.
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 48
    var file: FileAccess
    if args.size() > 1:
        file = FileAccess.open(args[1], FileAccess.WRITE)
        file.store_line("seed,form,tone,matrix,guest,mark,wear,hand,major,all,flies")
    var failures := 0
    var peak := 0
    var stats := {}
    for sd in range(1, total+1):
        var plan := Group.new(sd)
        var row := "%d,%s,%s,%d,%s,%s,%.3f,%d,%d,%d" % [sd, Group.FORM[plan.shape],
                Group.TONE[plan.palette], plan.matrix, Group.GUEST[plan.guest],
                Group.MARK[plan.mark], plan.wear, plan.hand, plan.major, plan.bodies.size()]
        row += ","+str(int("flies" in life.call("roll",sd)))
        if file:
            file.store_line(row)
        else:
            print("ROLL ", row)
        for t: String in [Group.FORM[plan.shape], Group.TONE[plan.palette],
                "rock"+str(plan.matrix), Group.GUEST[plan.guest], Group.MARK[plan.mark]]:
            if t:
                stats[t] = int(stats.get(t, 0)) + 1
        peak = maxi(peak, plan.bodies.size())
        for body in plan.bodies:
            if body.planes.size() != body.SLOTS or not body.origin.is_finite() or not body.axes.is_finite():
                failures += 1
    print("ROLL max=", peak, " failures=", failures, " ", stats)
    quit(1 if failures else 0)
