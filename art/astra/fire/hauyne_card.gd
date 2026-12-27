## Open several real game reward cards in one short-lived window. The first
## reveal uses the normal game launcher. Subsequent cards use its UI as in
## art/astra/rollout_card.gd. The camera, user interface and poses are live.
extends SceneTree

var stone: Node3D
var target: String
var series: PackedStringArray
var first: int
var sample := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="sample": sample = true
        if arg.begins_with("reveal="): first = int(arg.trim_prefix("reveal="))
        if arg.begins_with("dest="): target = arg.trim_prefix("dest=")
        if arg.begins_with("more="): series = arg.trim_prefix("more=").split(",",false)
    node_added.connect(_notice)
    _run.call_deferred()

func _notice(node: Node) -> void:
    if node is Node3D and node.name=="Haüyne" and node.has_meta("astra_genes"):
        stone = node

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var result := await _capture(first)
    if not result:
        quit(1)
        return
    var folder: String = get_script().resource_path.get_base_dir()
    var bridge := load(folder.path_join("hauyne_reveal.gd")) as GDScript
    for sd in series:
        bridge.call("close")
        stone = null
        await create_timer(0.74).timeout
        bridge.call("show_card",int(sd))
        if not await _capture(int(sd)):
            quit(2)
            return
    quit()

func _capture(sd: int) -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>60000:
            push_error("No haüyne for %d"%sd)
            return false
        await process_frame
    if sample:
        for i in 26:
            await create_timer(0.73).timeout
            await RenderingServer.frame_post_draw
            print("HAUYNE POSE ",i," ",_angle())
            if i in [3,5,7,9,12,15,19,23]:
                root.get_texture().get_image().save_png(target.replace("@",str(sd)+"_"+str(i)))
        return true
    await create_timer(6.6).timeout
    # Avoid recording the boot overlay if the shader cache was cold.
    for attempt in 100:
        await RenderingServer.frame_post_draw
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(158,191,2):
            for x in range(41,181,2):
                if check.get_pixel(x,y).r>0.72: lit += 1
        if lit>46: break
        if attempt==99:
            push_error("Card did not appear for %d"%sd)
            return false
        await create_timer(0.66).timeout
    await create_timer(4.5).timeout
    await RenderingServer.frame_post_draw
    var shot := root.get_texture().get_image()
    var path := target.replace("@",str(sd))
    var err := shot.save_png(path)
    print("HAUYNE CARD ",sd," ",stone.get_meta("astra_genes")," ",shot.get_size()," ",error_string(err)," ",_angle())
    return err==OK

func _angle() -> Vector2:
    var camera := stone.get_viewport().get_camera_3d()
    if not camera: return Vector2.ZERO
    var v := stone.global_basis.orthonormalized().transposed()*camera.global_basis.z
    return Vector2(rad_to_deg(atan2(v.x,v.z)),rad_to_deg(asin(v.y))).snapped(Vector2.ONE*0.1)
