## Fast deterministic census. --headless --path godot -s <absolute path> -- 2000 [csv_path]
extends SceneTree

const Stone = preload("res://scripts/astra/rhodochrosite.gd")
const Plan = preload("res://scripts/astra/rhodo_plan.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var dst: FileAccess
    if args.size()>1:
        dst = FileAccess.open(args[1],FileAccess.WRITE)
        dst.store_line("seed,form,zones,grade,hand,rock,share,genes,n")
    var r := RandomNumberGenerator.new()
    var groups := {}
    var counts := {}
    for sd in range(1,int(args[0])+1):
        var plan := Plan.new(sd)
        r.seed = plan.site_seed
        var vote := r.randf()
        var kind := 0 if vote<0.44 else (1 if vote<0.71 else 2)
        var key: String = Plan.Form.keys()[plan.form]
        var zone: String = Plan.Record.keys()[plan.zoning]
        var genes := Stone.genes(sd)
        for id: String in genes: counts[id]=counts.get(id,0)+1
        var row := "%d,%s,%s,%.3f,%d,%d,%s,%s,%d" % [sd,key,zone,plan.grade,int(plan.hand),
                kind,plan.share.kind," ".join(genes.keys()),genes.size()]
        if dst: dst.store_line(row)
        if not groups.has(key): groups[key]=[]
        if groups[key].size()<6: groups[key].append(sd)
    if dst: dst.close()
    print("SAMPLE ",groups)
    print("FREQUENCY ",counts)
    quit()
