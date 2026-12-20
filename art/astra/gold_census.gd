extends SceneTree

const Gold := preload("res://scripts/astra/gold.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var failed := 0
    var count := 0
    for sd in range(int(args[0]),int(args[1])+1):
        var picks := Gold.traits(sd)
        if picks.growth in ["comb","silk"]: count+=1
        if args.has("traits"):
            if sd<=60: print(sd," ",picks)
            continue
        if args.has("floaters") and picks.habit!=Gold.Habit.PLACER: continue
        var root := Gold.build(sd)
        var genes: Dictionary = root.get_meta("astra_genes")
        var grown: Dictionary = root.get_meta("grown")
        var area: float = root.get_meta("irid_area")
        var ok := genes.size()<=5 and genes.size()==grown.size()
        var river: bool = picks.habit==Gold.Habit.PLACER
        if genes.has("floater")!=river or (river and genes.floater!="Floater"): ok=false
        if (root.get_meta("rock_share").kind=="none")!=river: ok=false
        if genes.has("nugget") or genes.has("eye"): ok=false
        for key in genes:
            if not grown.has(key) or grown[key].is_empty(): ok=false
        if Gold.rock_share(sd)!=root.get_meta("rock_share"): ok=false
        if root.get_meta("rock_share").kind=="none":
            if root.get_meta("mass").rock!=0 or root.get_meta("mass").units<=0: ok=false
            if not root.get_meta("life_area").is_empty() or not root.get_meta("life_spots").is_empty(): ok=false
            if not root.get_meta("companion_slot",{}).is_empty(): ok=false
        if genes.has("irid")!=(area>0.0) or area>1: ok=false
        if not ok:
            print("INVALID ",sd," ",genes," ",grown)
            failed+=1
        print("ROW %d,%s,%s,%s,%.8f,%d,%s" % [sd,root.get_meta("composition"),root.get_meta("rock_share").kind,picks.growth,area,genes.size(),"|".join(genes.keys())])
        root.free()
    print("CENSUS atypical=",count," failures=",failed)
    quit(int(failed>0))
