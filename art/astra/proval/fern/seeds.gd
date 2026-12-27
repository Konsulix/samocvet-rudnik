## Print the unbuilt census and keep the seed index beside the working proofs.
extends SceneTree

func _init() -> void:
    var script := load("res://scripts/astra/fern.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() > 0 else 2000
    var groups := {}
    var rows := []
    var start := Time.get_ticks_usec()
    for i in range(1,total+1):
        var spec: Dictionary = script.recipe(i)
        var plan: Vector4i = spec.plan
        var genes: Dictionary = script.genes(i)
        var share: Dictionary = script.rock_share(i)
        var habit: String = script.HABITS[plan.x]
        rows.append([i,habit,plan.y,plan.z,genes.keys(),spec.rich,share.kind])
        var tags := genes.keys()+[habit,share.kind]
        if spec.rich: tags.append("ammolite")
        if genes.is_empty(): tags.append("plain")
        if plan.y==1: tags.append("carbon")
        if genes.size()>=3: tags.append("many")
        for key in tags: groups.get_or_add(key,[]).append(i)
    print("CENSUS ",total," seeds in ",(Time.get_ticks_usec()-start)*0.001," ms")
    var keys := groups.keys()
    keys.sort()
    for k in keys:
        var members: Array = groups[k]
        print("ROLL %-19s %4d %5.2f%%  " % [k,members.size(),100.0*members.size()/total],members.slice(0,8))
    var folder: String = get_script().resource_path.get_base_dir()
    var file := FileAccess.open(folder.path_join("tmp/seeds.json"),FileAccess.WRITE)
    file.store_string(JSON.stringify(rows))
    quit()
