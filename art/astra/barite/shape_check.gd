## Headless mechanical check on the primary tables, before lighting.
extends SceneTree

const Plan := preload("res://scripts/astra/barite_plan.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 24
    var tallest := 0.0
    var slow := 0
    var n := 0
    var bad := 0
    for sd in range(1,total+1):
        var t := Time.get_ticks_usec()
        var recipe := Plan.new(sd)
        var group := Habit.new(recipe)
        var dst := Batch.new()
        for i in group.plates.size():
            var p := group.plates[i]
            p.emit(dst,i)
            bad += int(p.outline.faces.size()<6 or not p.axes.is_conformal())
        var elapsed := Time.get_ticks_usec()-t
        slow = maxi(slow,elapsed)
        n += group.plates.size()
        var box := AABB(dst.positions[0],Vector3.ZERO)
        for v in dst.positions:
            if not v.is_finite():
                bad += 1
            box = box.expand(v)
        tallest = maxf(tallest,box.size.y)
        if sd <= 12:
            print("BAR ",sd," ",recipe.badges.keys()," ",group.plates.size()," crystals · ",
                dst.positions.size()/3," tris · ",elapsed/1000," ms · ",box.size)
    print("BAR #",n," tables · bad ",bad," · max y ",tallest," · max ",slow/1000," ms")
    quit(int(bad>0))
