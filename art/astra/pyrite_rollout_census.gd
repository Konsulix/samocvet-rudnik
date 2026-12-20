## --resolution 240x180 --max-fps 30 --path godot -s <absolute script path> -- first last file.csv
extends SceneTree

const Pyrite := preload("res://scripts/astra/pyrite.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const MAG := 256.0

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
    Survey.enabled=true
    Survey.ground=true
    paused=true
    var group := WorkerThreadPool.add_group_task(check.bind(int(args[0])),count,1 if DisplayServer.get_name()=="headless" else 6)
    while not WorkerThreadPool.is_group_task_completed(group):
        await process_frame
    WorkerThreadPool.wait_for_group_task_completion(group)
    var output := FileAccess.open(args[2],FileAccess.WRITE)
    output.store_line("seed,composition,rock,genes,irid_area,buds,tufts,fibres,cubes,detached,triangles,intersections")
    var failures := 0
    for row in results:
        if row==null: failures+=1
        else: output.store_csv_line(row)
    output.close()
    print("FAILURES ",failures)
    quit(int(failures>0))

# The final batch is a common tuft mesh or a carpet of closed cubes.
# Check contact against the same bed triangles the life bridge received.
func audit(obj: Node3D, style: String) -> Vector4i:
    var parts: Array = obj.get_meta("life_geometry")
    var top: Array = obj.get_meta("life_top")
    var surface: TriangleMesh = top[0]
    var blockers := PackedVector3Array()
    for i in parts.size()-1:
        if i!=1: blockers.append_array(parts[i])
    var solids := TriangleMesh.new()
    solids.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*blockers)
    var slot: Dictionary = obj.get_meta("companion_slot")
    var axis: Vector3 = slot.normal
    var reach: float = slot.size*(1.0+2.1*Vector2(axis.x,axis.z).length())
    var vertices: PackedVector3Array = parts[-1]
    var stride := 36 if style.is_empty() else (27 if style.begins_with("needles") else 45)
    var result := Vector4i(0,0,vertices.size()/3,0)
    for i in range(0,vertices.size(),stride):
        result.x+=1
        if style.is_empty():
            var center := Vector3.ZERO
            for j in 36: center+=vertices[i+j]/36.0
            var radius := center.distance_to(vertices[i])/sqrt(3.0)
            var up := Vector3.UP*radius
            if surface.intersect_segment((center+up)*top[1],(center-up)*top[1]).is_empty(): result.y+=1
        else:
            var foot: Vector3 = (vertices[i]+vertices[i+6]+vertices[i+12])*float(top[1])/3.0
            if surface.intersect_segment(foot+Vector3.UP*5*float(top[1]),foot).is_empty(): result.y+=1
    for i in range(0,vertices.size(),3):
        var a := vertices[i]*MAG
        var b := vertices[i+1]*MAG
        var c := vertices[i+2]*MAG
        var collision := not solids.intersect_segment(a,a+Vector3.UP*10*MAG).is_empty() or not solids.intersect_segment(a,b).is_empty() or not solids.intersect_segment(b,c).is_empty() or not solids.intersect_segment(c,a).is_empty()
        for j in 3:
            var delta: Vector3 = vertices[i+j]-slot.pos
            if Vector2(delta.x,delta.z).length()<reach: collision=true
        if collision: result.w+=1
    return result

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
        if key in ["","phantom","chlorite","enhydro","inkspots","iris_veil","hematite","hopper","octahedra","pyritohedron"] or not pins.has(key) or pins[key].is_empty(): valid=false
        for pin: Array in pins[key]:
            if not pin[0].is_finite() or not pin[1].is_normalized(): valid=false
    if share!=obj.get_meta("rock_share") or mass.units<=0: valid=false
    if share.kind=="none":
        if mass.rock!=0 or share.open!=0 or not genes.has("floater") or obj.get_child_count()!=1: valid=false
        for key in ["life_spots","life_area","companion_slot"]:
            if not obj.get_meta(key).is_empty(): valid=false
    elif mass.rock<=0 or genes.has("floater"): valid=false
    if genes.has("atypical")!=(obj.get_meta("composition")=="frame"): valid=false
    if genes.get("sun","")!=("Pyrite sun" if obj.get_meta("composition")=="sun" else ""): valid=false
    if sd==1 and not genes.is_empty(): valid=false
    if genes.get("irid","")!=("Rainbow film %d%%" % roundi(area*100) if area>0 else ""): valid=false
    var buds := 0
    for child in obj.get_children():
        if child.has_meta("sprout"): buds+=1
    if genes.has("sprout")!=(buds>0): valid=false
    if genes.has("bubbles") and obj.get_child(-1).multimesh.instance_count!=40: valid=false
    var style: String = obj.get_meta("tuft_style","")
    var stats := Vector4i()
    if genes.has("tufts") or genes.has("crust"):
        if genes.has("tufts"):
            if style not in ["fan-rust","fan-dark","needles-rust","needles-dark"] or genes.tufts!="Tufts": valid=false
        elif not style.is_empty() or genes.crust!="Crystal crust": valid=false
        stats=audit(obj,style)
        if stats.x<=0 or stats.y or stats.w or share.kind=="none": valid=false
    var line := PackedStringArray([str(sd),obj.get_meta("composition"),share.kind," ".join(genes.keys()),"%.9f"%area,str(buds),style,
        str(stats.x if genes.has("tufts") else 0),str(stats.x if genes.has("crust") else 0),str(stats.y),str(stats.z),str(stats.w)])
    if not valid: print("INVALID ",sd)
    else: results[index]=line
    print("BUILT ",",".join(line))
    obj.free()
