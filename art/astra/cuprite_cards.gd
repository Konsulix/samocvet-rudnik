## Queue full reward cards in a single short game session.
## User arguments: dest=directory cards=seed[_condition][_off|roll|all][_badge][_yaw],...
## Use "1" for all callouts, "cuprite+halls" to focus that badge,
## or "clean" to keep them closed. Append
## "_series" after the yaw to also record the next 4 seconds at 2 fps.
extends SceneTree

var stone: Node3D
var dest := ""
var queue := PackedStringArray()
var adapter: GDScript
var locked := false
var yaw := 0.0

func _init() -> void:
    var isolated := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("save=astra_cuprite_"): isolated=true
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): queue = arg.trim_prefix("cards=").split(",",false)
    if not isolated or dest.is_empty() or queue.is_empty():
        push_error("Supply save=astra_cuprite_<test>, dest and cards.")
        quit(1)
        return
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_pose)
    _run.call_deferred()

func _observe(child: Node) -> void:
    if child is Node3D and child.name=="Cuprite" and child.has_meta("astra_genes"):
        stone = child

# Hold the pivot just as a finger does. Preserve the game's framing,
# materials, lighting, position of every callout and all animation.
func _pose() -> void:
    if not locked or not is_instance_valid(stone): return
    var pivot := stone.get_parent() as Node3D
    if pivot: pivot.rotation = Vector3(0,yaw,0)

func _ready_card() -> bool:
    var time := Time.get_ticks_msec()
    while Time.get_ticks_msec()-time<120000:
        await RenderingServer.frame_post_draw
        if not is_instance_valid(stone): continue
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(141,198,2):
            for x in range(38,163,2):
                if check.get_pixel(x,y).r>0.72: lit+=1
        if lit>60: return true
    return false

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await _ready_card():
        push_error("Could not open warm-up reward")
        quit(1)
        return
    adapter = load(get_script().resource_path.get_base_dir().path_join("cuprite_reveal.gd"))
    await create_timer(2.5).timeout
    for key in queue:
        locked = false
        adapter.call("close")
        await create_timer(0.73).timeout
        stone = null
        var spec := key.split("_")
        var sd := int(spec[0])
        var integ := int(spec[1]) if spec.size()>=2 else 100
        var life := spec[2] if spec.size()>=3 else "off"
        var labels := spec[3].replace("+","_") if spec.size()>=4 else "1"
        if labels=="clean": labels=""
        yaw = deg_to_rad(float(spec[4])) if spec.size()>=5 else 0.0
        locked = true
        var specimen: Dictionary = adapter.call("show",sd,integ,labels,life)
        if not await _ready_card():
            push_error("Missing reward for "+key)
            quit(2)
            return
        await create_timer(3.2).timeout
        if not adapter.call("verify",specimen,stone.get_meta("astra_genes")):
            push_error("Incorrect price, weight or pair on "+key)
            quit(2)
            return
        if life!="off":
            for child in stone.get_children():
                if not child.has_method("update_pose") or child.sites.is_empty(): continue
                child.set_process(false)
                var seat := 0
                for i in child.sites.size():
                    if child.sites[i][2]!="crystal" and child.sites[i][0].z>child.sites[seat][0].z: seat=i
                var seated := 0
                for frame in 7200:
                    child.update_pose(1.0/60)
                    if child.current==seat and child.fly.state==child.fly.SIT:
                        seated += 1
                        if seated==24: break
                print("PERCH ",key," ",child.fly.spot[2])
        for frame in 3: await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        var path := dest.path_join(key+".png")
        var err := image.save_png(path)
        print("CARD ",key," ",image.get_size()," ",stone.get_meta("astra_genes")," ",error_string(err))
        if err!=OK:
            quit(3)
            return
        if spec.size()>5 and spec[5]=="series":
            for step in range(1,9):
                for frame in 6: await RenderingServer.frame_post_draw
                var snap := root.get_texture().get_image()
                if snap.save_png(dest.path_join(key+"_"+str(step)+".png"))!=OK:
                    quit(3)
                    return
    quit()
