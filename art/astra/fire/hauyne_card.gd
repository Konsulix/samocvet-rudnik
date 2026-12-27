## Open several real game reward cards in one short-lived window. The first
## reveal uses the normal game launcher. Subsequent cards use its UI as in
## art/astra/rollout_card.gd. The camera, user interface and poses are live.
extends SceneTree

var stone: Node3D
var target: String
var series: PackedStringArray
var first: int
var sample := false
var moment := 0.0

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="sample": sample = true
        if arg.begins_with("moment="): moment = float(arg.trim_prefix("moment="))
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
    var result := await _capture(str(first))
    if not result:
        quit(1)
        return
    var folder: String = get_script().resource_path.get_base_dir()
    var bridge := load(folder.path_join("hauyne_reveal.gd")) as GDScript
    for sd in series:
        bridge.call("close")
        stone = null
        await create_timer(0.74).timeout
        var level := int(sd.get_slice("_",1)) if sd.contains("_") else 100
        bridge.call("show_card",int(sd.get_slice("_",0)),level)
        if not await _capture(sd):
            quit(2)
            return
    quit()

func _capture(sd: String) -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>60000:
            push_error("No haüyne for %s"%sd)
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
    await create_timer(4.5).timeout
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
            push_error("Card did not appear for %s"%sd)
            return false
        await create_timer(0.66).timeout
    if stone.has_meta("sprout"):
        # The same tap as a player. Keep the card animation in control of
        # the buds, pulse along the rock and final growing tip.
        for down: bool in [true,false]:
            var tap := InputEventMouseButton.new()
            tap.button_index = MOUSE_BUTTON_LEFT
            tap.pressed = down
            tap.position = Vector2(193,361)
            tap.global_position = tap.position
            root.push_input(tap,true)
        await create_timer(5.65).timeout
        for bud in stone.get_children():
            if bud.has_meta("sprout"):
                print("PULSE ",sd," ",bud.material_override.get_shader_parameter("grow_h"))
    else:
        await create_timer(1.0+moment).timeout
    await RenderingServer.frame_post_draw
    var shot := root.get_texture().get_image()
    var path := target.replace("@",str(sd))
    var err := shot.save_png(path)
    if stone.get_meta("astra_genes").has("hauyne_rain") or stone.get_meta("astra_genes").keys().any(func(k): return String(k).begins_with("life_fly_")):
        for i in 8:
            await create_timer(0.35).timeout
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(path.get_basename()+"_f"+str(i)+".png")
    print("HAUYNE CARD ",sd," ",stone.get_meta("astra_genes")," ",shot.get_size()," ",error_string(err)," ",_angle())
    return err==OK

func _angle() -> Vector2:
    var camera := stone.get_viewport().get_camera_3d()
    if not camera: return Vector2.ZERO
    var v := stone.global_basis.orthonormalized().transposed()*camera.global_basis.z
    return Vector2(rad_to_deg(atan2(v.x,v.z)),rad_to_deg(asin(v.y))).snapped(Vector2.ONE*0.1)
