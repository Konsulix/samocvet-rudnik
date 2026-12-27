## Capture consecutive normal game reveals in a single short window.
## --resolution 390x844 --fixed-fps 30 --disable-vsync --script <this path>
## -- save=astra_realgar quiet area=0 astra=realgar reveal=46 more=21,3,17,44,5 dest=<folder>
extends SceneTree

var stone: Node3D
var dest := ""
var first := ""
var others := PackedStringArray()
var angles := PackedStringArray()
var sequence := 0
var study := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="study": study = true
        if arg.begins_with("reveal="): first = arg.trim_prefix("reveal=")
        if arg.begins_with("more="): others = arg.trim_prefix("more=").split(",",false)
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("angles="): angles = arg.trim_prefix("angles=").split(",",false)
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.has_meta("astra_genes") and node.name=="Realgar":
        stone = node

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var ready := await _shot(first)
    if not ready:
        quit(2)
        return
    var folder: String = get_script().resource_path.get_base_dir()
    var game := load(folder.path_join("realgar_reveal.gd")) as GDScript
    for sd in others:
        game.call("close")
        await create_timer(0.74).timeout
        stone = null
        var parts := sd.trim_prefix("life").split("_")
        var condition := int(parts[1]) if parts.size()>1 else 100
        game.call("show_card",int(parts[0]),condition,not study or sd.begins_with("life"))
        ready = await _shot(sd)
        if not ready:
            quit(2)
            return
    quit()

func _shot(key: String) -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>45000:
            push_error("No Realgar root in reveal "+key)
            return false
        await process_frame
    print("CARD ",key," ",stone.get_meta("astra_genes")," ",stone.get_meta("mass"),
            " sites=",stone.get_meta("life_area",[]).size())
    await create_timer(4.5).timeout
    # Wait until the game has removed its boot curtain and set the
    # name in the heading, even when compilation took several frames.
    for attempt in 50:
        await RenderingServer.frame_post_draw
        var check := root.get_texture().get_image()
        var lit := 0
        # Without a badge row the card is shorter and its title sits lower.
        for y in range(132,232,2):
            for x in range(42,172,3):
                if check.get_pixel(x,y).r>0.72:
                    lit+=1
        if lit>42:
            var target := deg_to_rad(float(angles[sequence])) if sequence<angles.size() else 0.0
            sequence += 1
            var sprout := stone.has_meta("sprout")
            if sprout: target -= 5.6*0.45
            # Only time the shutter. Let the card rotate normally.
            for frame in 870:
                await process_frame
                var axis := stone.global_basis.orthonormalized().z
                var yaw := atan2(axis.x,axis.z)
                if frame%90 == 0:
                    print("YAW ",key," ",frame," ",rad_to_deg(yaw))
                if absf(angle_difference(target,yaw))<maxf(0.011,0.24*stone.get_process_delta_time()):
                    print("FRONT ",key," ",frame," ",rad_to_deg(yaw))
                    break
            if sprout:
                for down: bool in [true,false]:
                    var press := InputEventMouseButton.new()
                    press.pressed = down
                    press.button_index = MOUSE_BUTTON_LEFT
                    press.position = Vector2(192,363)
                    press.global_position = press.position
                    root.push_input(press,true)
                await create_timer(5.6).timeout
                for bud in stone.get_children():
                    if bud.has_meta("sprout"):
                        print("BUD ",key," ",bud.material_override.get_shader_parameter("grow_h"),
                                " heat=",bud.material_override.get_shader_parameter("grow_heat"))
            await RenderingServer.frame_post_draw
            var pic := root.get_texture().get_image()
            var path := dest.path_join(key+".png")
            var error := pic.save_png(path)
            print("REVEAL ",key," ",pic.get_size()," ",error_string(error))
            return error == OK
        await create_timer(0.54).timeout
    root.get_texture().get_image().save_png(dest.path_join(key+"_unready.png"))
    push_error("No lit title in reveal "+key)
    return false
