## Check the rock separately from the glass. Reconstruct the two
## successive break surfaces and test each attached flake against them.
extends SceneTree

const Group := preload("res://scripts/astra/realgar_group.gd")
const Bed := preload("res://scripts/astra/realgar_bed.gd")
const Relief := preload("res://scripts/astra/realgar_relief.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 48
    var failures := 0
    var tested := 0
    for sd in range(1,total+1):
        var plan := Group.new(sd)
        if plan.shape==Group.Form.FREE: continue
        var bed := Bed.new(plan)
        var pts := bed.batch.positions
        var ids := bed.batch.indices
        var grid := Bed.GRID
        var span := 12*(grid.x*grid.y+grid.y*grid.z+grid.z*grid.x)
        var block := 12*(14*7+7*9+9*14)
        var chip := 12*(4*4*3)
        var count := 3
        while (ids.size()-span-block*count)%chip != 0 and count<=7:
            count += 1
        if count>7:
            push_error("Update grid sizes to match realgar_bed.gd")
            quit(2)
            return
        var base := Relief.new(plan.spread)
        base.raster(pts,ids.slice(0,span))
        var shoulder := span+block*count
        for stage in 2:
            var size := block if stage==0 else chip
            var start := span if stage==0 else shoulder
            var stop := shoulder if stage==0 else ids.size()
            for k in range(start,stop,size):
                tested += 1
                var inside := false
                for j in range(k,k+size):
                    var p := pts[ids[j]]
                    if p.y>base.sample_y(p,true) and p.y<base.sample_y(p):
                        inside = true
                        break
                if not inside:
                    failures += 1
                    print("ISOLATED ",sd," ",stage," ",pts[ids[k]])
            if stage==0:
                base.raster(pts,ids.slice(start,stop))
    print("MATRIX ",total," pieces=",tested," isolated=",failures)
    quit(1 if failures else 0)
