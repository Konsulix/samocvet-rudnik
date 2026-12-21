## One window for a batch of full, unmodified game cards.
## -s <absolute path> -- save=... quiet area=1 dest=... cards=7,life25,43_65,grow22
extends SceneTree

var stone: Node3D
var dest := ""
var cards := PackedStringArray()

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
        if arg.begins_with("cards="): cards=arg.trim_prefix("cards=").split(",",false)
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Emerald" and node.has_meta("astra_genes"):
        stone=node

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    await create_timer(2.4).timeout
    var path_script: String=get_script().resource_path.get_base_dir().path_join("emerald_reveal.gd")
    var adapter := load(path_script) as GDScript
    for job in cards:
        var key := job.trim_prefix("life").trim_prefix("pins").trim_prefix("grow")
        var sd := int(key.get_slice("_",0))
        var integrity := int(key.get_slice("_",1)) if "_" in key else 100
        stone=null
        adapter.call("show_card",sd,integrity,job.begins_with("life"),job.begins_with("pins"))
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone):
            if Time.get_ticks_msec()-start>45000:
                push_error("No model for "+job)
                quit(2)
                return
            await process_frame
        await create_timer(2.72).timeout
        for i in 45:
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            var lit := 0
            for y in range(133,215,2):
                for x in range(36,180,3):
                    if img.get_pixel(x,y).r>0.72: lit+=1
            if lit>42: break
            if i==44:
                push_error("No visible card for "+job)
                quit(2)
                return
            await create_timer(0.42).timeout
        await create_timer(0.92).timeout
        if stone.has_meta("sprout"):
            for pressed: bool in [true,false]:
                var event := InputEventMouseButton.new()
                event.button_index=MOUSE_BUTTON_LEFT
                event.pressed=pressed
                event.position=Vector2(193,361)
                event.global_position=event.position
                root.push_input(event,true)
            await create_timer(5.58 if job.begins_with("grow") else 9.16).timeout
            for part in stone.get_children():
                if part.has_meta("sprout"):
                    print("BUD ",part.material_override.get_shader_parameter("grow_h"))
        for pilot in stone.get_children():
            if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
            pilot.set_process(false)
            for i in 2400:
                if pilot.fly.state==pilot.fly.SIT and pilot.fly.spot[0].z>0: break
                pilot.update_pose(1.0/60)
        await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        var path := dest.path_join(job+".png")
        print("CARD ",job," ",stone.get_meta("composition")," ",stone.get_meta("astra_genes"),
                " ",image.get_size()," ",error_string(image.save_png(path)))
        adapter.call("close")
        await create_timer(0.37).timeout
    quit()
