## Start the real reward card. On living druses tap the viewport and
## verify the game has cooled and hidden all crystals after the show.
extends SceneTree

var stone: Node3D
var dest := ""

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
    node_added.connect(observe)
    play.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.has_meta("astra_genes") and node.name=="Amethyst":
        stone=node

func play() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>180000:
            quit(2)
            return
        await process_frame
    print("CARD ",stone.get_meta("astra_genes"))
    # Shader warmup may still be covering the already-built stone.
    await create_timer(9.0).timeout
    for attempt in 150:
        await RenderingServer.frame_post_draw
        var preview := root.get_texture().get_image()
        if maxf(preview.get_pixel(300,675).g,preview.get_pixel(300,642).g)>0.21:
            await create_timer(7.0).timeout
            break
        await create_timer(0.5).timeout
    var live := stone.has_meta("sprout")
    var buds := []
    if live:
        for part in stone.get_children():
            if part.has_meta("sprout"): buds.append(part.material_override)
        for down: bool in [true,false]:
            var tap := InputEventMouseButton.new()
            tap.button_index=MOUSE_BUTTON_LEFT
            tap.pressed=down
            tap.position=Vector2(193,361)
            tap.global_position=tap.position
            root.push_input(tap,true)
        await create_timer(5.65).timeout
        for mat in buds: print("PULSE ",mat.get_shader_parameter("grow_h")," ",mat.get_shader_parameter("grow_heat"))
    # Stop on the nearest landing of the actual flight, without moving
    # either the model or the perch off its trajectory.
    for pilot in stone.get_children():
        if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
        pilot.set_process(false)
        var landing := 0
        for i in pilot.sites.size():
            if pilot.sites[i][0].z>pilot.sites[landing][0].z: landing=i
        for frame in 600*(pilot.sites.size()+1):
            pilot.update_pose(1.0/60)
            if pilot.next==landing and pilot.clock>pilot.duration+0.6: break
        print("LAND ",pilot.fly.spot[2])
    # Centre the front of the card at a repeatable camera angle.
    if is_instance_valid(stone):
        var bounds := AABB()
        for item in stone.get_children():
            if item is MeshInstance3D and not item.has_meta("sprout"):
                var box: AABB = item.transform*item.get_aabb()
                bounds = bounds.merge(box) if bounds.has_volume() else box
        var center := bounds.get_center()
        var local := stone.global_basis.orthonormalized().transposed()*Basis(Vector3.RIGHT,0.18)*Basis(Vector3.UP,0.13)
        stone.transform *= Transform3D(local,center-local*center)
        await process_frame
    await RenderingServer.frame_post_draw
    var shot := root.get_texture().get_image()
    print("CAPTURE ",dest," ",shot.get_size()," ",error_string(shot.save_png(dest)))
    if stone.get_meta("astra_genes").has("anomaly") and stone.get_meta("composition","")=="sceptre":
        # Hold the view still to check the motion in both parts.
        var pose := stone.global_transform
        for i in 12:
            await process_frame
            stone.global_transform = pose
            await RenderingServer.frame_post_draw
        var second := root.get_texture().get_image()
        second.save_png(dest.get_basename()+"_later.png")
    if live:
        await create_timer(10.0).timeout
        for mat in buds: print("RETURN ",mat.get_shader_parameter("grow_h"))
    quit()
