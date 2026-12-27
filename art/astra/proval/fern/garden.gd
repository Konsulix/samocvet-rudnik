## Exercise the same post-build life pass as the reward card. Run from
## this folder with the game's project path. Nothing here ships.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func _faces(mesh: Mesh) -> int:
    var count := 0
    if mesh is ArrayMesh:
        for i in mesh.get_surface_count():
            var n: int = mesh.surface_get_array_index_len(i)
            count += (n if n else mesh.surface_get_array_len(i))/3
    return count

func _cost(root_node: Node3D) -> int:
    var count := 0
    for part in root_node.find_children("*","MeshInstance3D",true,false):
        if part.mesh: count += _faces(part.mesh)
    for part in root_node.find_children("*","MultiMeshInstance3D",true,false):
        if part.multimesh and part.multimesh.mesh:
            count += _faces(part.multimesh.mesh)*part.multimesh.instance_count
    return count

func run() -> void:
    var fern := load("res://scripts/astra/fern.gd") as GDScript
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    var richest := 0
    var total := {}
    var worst := 0.0
    var picked := 0
    var args := OS.get_cmdline_user_args()
    var limit := int(args[0]) if args.size() else 24
    var all := "all" in args
    life.kinds = life.ROLL.keys()
    for sd in range(1,1001):
        var pack: Array = life.ROLL.keys() if all else life.roll(sd)
        if not all and ("flies" not in pack or not ("flowers" in pack or "fern" in pack or "fungi" in pack)): continue
        var begin := Time.get_ticks_usec()
        var obj: Node3D = fern.build(sd)
        var seats: Array = obj.get_meta("life_area")
        var count := 0
        for part in obj.get_children():
            if part.has_meta("base"): count += _faces(part.mesh)
        var geometry: Array = obj.get_meta("life_geometry")
        if count*3!=geometry[1].size(): push_error("survey differs on %s" % sd)
        life.grow(obj,sd,pack)
        var elapsed := (Time.get_ticks_usec()-begin)*0.001
        worst = maxf(worst,elapsed)
        var cost := _cost(obj)
        if cost>=200000: push_error("triangle budget exceeded on %s" % sd)
        richest = maxi(richest,cost)
        var genes: Dictionary = obj.get_meta("astra_genes")
        for key in genes:
            if key.begins_with("life_"): total[key] = int(total.get(key,0))+1
            if (obj.get_meta("grown").get(key,[]) as Array).is_empty(): push_error("missing %s" % key)
        print("GARDEN ",sd," ",obj.get_meta("composition")," ",seats.size()," sites ",cost," ",int(elapsed)," ms ",genes.keys())
        obj.free()
        picked += 1
        if picked>=limit: break
        await process_frame
    print("GARDEN checked ",picked," finds, peak ",richest," triangles, ",int(worst)," ms, ",total)
    quit()
