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
    if node is Node3D and node.has_meta("astra_genes") and node.name=="Rock Crystal":
        stone=node

func play() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>65000:
            quit(2)
            return
        await process_frame
    print("CARD ",stone.get_meta("astra_genes"))
    await create_timer(18.0).timeout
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
    # Show the arch in profile rather than looking down its long axis.
    if stone.get_meta("astra_genes").has("atypical"):
        var bounds := AABB()
        for item in stone.get_children():
            if item is MeshInstance3D and not item.has_meta("sprout"):
                var box: AABB = item.transform*item.get_aabb()
                bounds = bounds.merge(box) if bounds.has_volume() else box
        var center := bounds.get_center()
        var local := stone.global_basis.orthonormalized().transposed()
        stone.transform *= Transform3D(local,center-local*center)
        await process_frame
    await RenderingServer.frame_post_draw
    var shot := root.get_texture().get_image()
    print("CAPTURE ",dest," ",shot.get_size()," ",error_string(shot.save_png(dest)))
    if live:
        await create_timer(10.0).timeout
        for mat in buds: print("RETURN ",mat.get_shader_parameter("grow_h"))
    quit()
