## Capture the game's own reward viewport in one session, unedited.
## --resolution 390x844 -s <absolute path> -- save=astra_barite quiet area=0
## reveal=8 astra=barite cards=8,50,pins33,50_0_80 dest=<absolute path>
## A job is [pins|grow]seed[_yaw[_integrity]]. The first reveal is whole.
## For grow use the actual tap and the yaw at the time of the tap.
extends SceneTree

var stone: Node3D
var dest := ""
var cards := PackedStringArray()
var prefix := "card_"


func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): cards = arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("prefix="): prefix = arg.trim_prefix("prefix=")
    node_added.connect(_observe)
    _run.call_deferred()


func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Barite" and node.has_meta("astra_genes"):
        stone = node


func _visible() -> bool:
    var image := root.get_texture().get_image()
    var lit := 0
    for y in range(134,248,2):
        for x in range(36,180,3):
            if image.get_pixel(x,y).r>0.72: lit += 1
    return lit>30


func _angles() -> Vector2:
    var camera := stone.get_viewport().get_camera_3d()
    var axis := stone.global_basis.orthonormalized().transposed()*camera.global_basis.z
    return Vector2(rad_to_deg(atan2(-axis.x,axis.z)),rad_to_deg(asin(axis.y)))


func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var helper := load(get_script().resource_path.get_base_dir().path_join("reveal.gd")) as GDScript
    for i in cards.size():
        var job := cards[i]
        var sd := int(job.trim_prefix("pins").trim_prefix("grow").get_slice("_",0))
        var yaw := float(job.get_slice("_",1)) if "_" in job else 0.0
        var integ := int(job.get_slice("_",2)) if job.count("_")>=2 else 100
        if i>0:
            helper.call("close")
            await create_timer(0.52).timeout
            stone = null
            helper.call("show_card",sd,job.begins_with("pins"),integ)
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone):
            if Time.get_ticks_msec()-start>45000:
                push_error("No specimen for "+job)
                quit(2)
                return
            await process_frame
        await create_timer(2.94).timeout
        for attempt in 50:
            await RenderingServer.frame_post_draw
            if _visible(): break
            if attempt==49:
                root.get_texture().get_image().save_png(dest.path_join(prefix+job+"_timeout.png"))
                push_error("No card for "+job)
                quit(2)
                return
            await create_timer(0.34).timeout
        await create_timer(0.96).timeout
        if stone.has_meta("sprout") and job.begins_with("grow"):
            for step in 480:
                await RenderingServer.frame_post_draw
                if absf(_angles().x-yaw)<1.44: break
            print("WAKE ",sd," ",_angles())
            for down: bool in [true,false]:
                var tap := InputEventMouseButton.new()
                tap.position = Vector2(193,361)
                tap.pressed = down
                tap.button_index = MOUSE_BUTTON_LEFT
                root.push_input(tap,true)
            await create_timer(3.6).timeout
            await RenderingServer.frame_post_draw
            print("GROW ",sd," ",_angles()," ",error_string(root.get_texture().get_image().save_png(
                dest.path_join(prefix+job+"_growing.png"))))
            await create_timer(2.05).timeout
            for part in stone.get_children():
                if part.has_meta("sprout"):
                    print("BUD ",sd," ",part.material_override.get_shader_parameter("grow_h"))
            await RenderingServer.frame_post_draw
        elif job.begins_with("pins"):
            # Opening the callouts stops the automatic rotation.
            await create_timer(1.2).timeout
            await RenderingServer.frame_post_draw
        else:
            for j in 400:
                await RenderingServer.frame_post_draw
                if absf(_angles().x-yaw)<1.44: break
                if j==399:
                    push_error("Could not reach yaw for "+job)
                    quit(2)
                    return
        var image := root.get_texture().get_image()
        var path := dest.path_join(prefix+job+".png")
        print("CARD ",job," ",stone.get_meta("astra_genes")," ",_angles(),
                " ",stone.get_meta("mass")," ",image.get_size()," ",error_string(image.save_png(path)))
    quit()
