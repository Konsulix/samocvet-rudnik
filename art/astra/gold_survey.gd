## Seed-only distribution. Run --headless --path godot --script <absolute path>
## Add -- 512 to print individual records for the first 512 seeds.
extends SceneTree

const Generator := preload("res://scripts/astra/gold.gd")
const Metal := preload("res://scripts/astra/gold_smith.gd")
const SAMPLES := 4096

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var limit := int(args[0]) if not args.is_empty() else 0
    var stats := {}
    for i in range(1,SAMPLES+1):
        var share := Generator.rock_share(i)
        var picks := Generator.traits(i)
        var keys := [Generator.Habit.keys()[picks.habit],share.kind,"stone%d"%picks.palette]
        if picks.hopper: keys.append("hopper")
        if picks.eye: keys.append("eye")
        if picks.alloy: keys.append("electrum")
        if picks.has("companion") and picks.companion!="":
            keys.append(picks.companion)
        for key in keys:
            stats[key] = stats.get(key,0)+1
        if i<=limit:
            print("GOLD ",i," "," ".join(keys))
            if args.has("assay"):
                var metal := Metal.new(i,null)
                print("ASSAY %d %s wear %.4f tint %.4f oxide %.4f"%[
                        i, "fresh" if metal.age<0.14 else "worn",metal.age,metal.tint,metal.iron])
    for key in stats:
        print("ROLL %s %d / %d (%.2f%%)"%[key,stats[key],SAMPLES,100.0*stats[key]/SAMPLES])
    quit()
