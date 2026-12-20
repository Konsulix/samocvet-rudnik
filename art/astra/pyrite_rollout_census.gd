## --resolution 240x180 --max-fps 30 --path godot -s <absolute script path> -- first last file.csv
extends SceneTree

const Pyrite := preload("res://scripts/astra/pyrite.gd")

func _init() -> void:
    run.call_deferred()

var results := []
func run() -> void:
    # The dummy renderer does not support concurrent uploads. On Mobile
    # keep the common scans resident and use the same path as card builds.
    var assets := []
    for path in ["res://assets/astra/pyrite_etch.png","res://assets/astra/garnet_growth.png",
            "res://assets/astra/inclusions.png","res://assets/astra/life/bubbles.res",
            "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg",
            "res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg",
            "res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"]:
        assets.append(load(path))
    var args := OS.get_cmdline_user_args()
    var count := int(args[1])-int(args[0])+1
    results.resize(count)
    var group := WorkerThreadPool.add_group_task(check.bind(int(args[0])),count,1 if DisplayServer.get_name()=="headless" else 6)
    while not WorkerThreadPool.is_group_task_completed(group):
        await process_frame
    WorkerThreadPool.wait_for_group_task_completion(group)
    var output := FileAccess.open(args[2],FileAccess.WRITE)
    output.store_line("seed,composition,rock,genes,irid_area,buds")
    var failures := 0
    for row in results:
        if row==null: failures+=1
        else: output.store_csv_line(row)
    output.close()
    print("FAILURES ",failures)
    quit(int(failures>0))

func check(index: int, first: int) -> void:
    var sd := index+first
    var obj := Pyrite.build(sd)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var pins: Dictionary = obj.get_meta("grown")
    var mass: Dictionary = obj.get_meta("mass")
    var share := Pyrite.rock_share(sd)
    var area: float = obj.get_meta("irid_area")
    var valid := genes.size()<=5 and genes.size()==pins.size() and area>=0 and area<=1
    for key in genes:
        if key in ["","phantom","chlorite","enhydro"] or not pins.has(key) or pins[key].is_empty(): valid=false
        for pin: Array in pins[key]:
            if not pin[0].is_finite() or not pin[1].is_normalized(): valid=false
    if share!=obj.get_meta("rock_share") or mass.units<=0: valid=false
    if share.kind=="none":
        if mass.rock!=0 or share.open!=0 or not genes.has("floater") or obj.get_child_count()!=1: valid=false
        for key in ["life_spots","life_area","companion_slot"]:
            if not obj.get_meta(key).is_empty(): valid=false
    elif mass.rock<=0 or genes.has("floater"): valid=false
    if genes.has("atypical")!=(obj.get_meta("composition")=="frame"): valid=false
    if genes.get("irid","")!=("Rainbow film %d%%" % roundi(area*100) if area>0 else ""): valid=false
    var buds := 0
    for child in obj.get_children():
        if child.has_meta("sprout"): buds+=1
    if genes.has("sprout")!=(buds>0): valid=false
    if genes.has("bubbles") and obj.get_child(-1).multimesh.instance_count!=40: valid=false
    var line := PackedStringArray([str(sd),obj.get_meta("composition"),share.kind," ".join(genes.keys()),"%.9f"%area,str(buds)])
    if not valid: print("INVALID ",sd)
    else: results[index]=line
    print("BUILT ",",".join(line))
    obj.free()
