## Show successive normal Astra rewards in one instance of the game.
## --resolution 390x844 --fixed-fps 12 --disable-vsync -s <absolute path>
## -- save=astra_rhodo_preview quiet area=0 reveal=N astra=rhodochrosite
## callouts=1 more=M,K,K_80,K_60,K_30 dest=<absolute path with @ for the seed>
extends SceneTree

var stone: Node3D
var dest := ""
var seeds := PackedStringArray()
var labels := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("reveal="): seeds.insert(0,arg.trim_prefix("reveal="))
        if arg.begins_with("more="): seeds.append_array(arg.trim_prefix("more=").split(",",false))
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg=="callouts=1": labels = true
    node_added.connect(identify)
    run.call_deferred()

func identify(node: Node) -> void:
    if node is Node3D and node.name=="Rhodochrosite" and node.has_meta("astra_genes"):
        stone = node

func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var helper: String = get_script().resource_path.get_base_dir().path_join("rhodo_reveal.gd")
    var cards := load(helper) as GDScript
    for i in seeds.size():
        if i>0:
            cards.call("close")
            await create_timer(0.61).timeout
            stone = null
            var parts := seeds[i].split("_")
            cards.call("show_card",int(parts[0]),labels,int(parts[1]) if parts.size()>1 else 100)
        var timeout := Time.get_ticks_msec()+90000
        var ready := false
        while Time.get_ticks_msec()<timeout:
            await process_frame
            if not is_instance_valid(stone): continue
            if not root.find_children("*","Boot",true,false).is_empty(): continue
            await RenderingServer.frame_post_draw
            var pic := root.get_texture().get_image()
            var count := 0
            for y in range(157,191,3):
                for x in range(43,251,3):
                    if pic.get_pixel(x,y).r>0.72: count += 1
            if count>57:
                ready = true
                break
        if not ready:
            push_error("Still no card for "+seeds[i])
            quit(2)
            return
        await create_timer(4.5).timeout
        if stone.has_meta("sprout"): await wake()
        # With no labels the automatic rotation continues. Bring the
        # specimen back to its presentation angle for a comparable shot.
        if stone.has_meta("sprout") or stone.get_meta("astra_genes").is_empty():
            face_camera()
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        var path := dest.replace("@",seeds[i])
        var result := img.save_png(path)
        print("CARD ",seeds[i]," ",img.get_size()," ",stone.get_meta("astra_genes"),
                " mass ",stone.get_meta("mass")," ",error_string(result))
        if result!=OK or img.get_size()!=Vector2i(390,844):
            quit(3)
            return
    quit()

# The in-game tap starts the shared growth sequence. Wait for the crown
# of the druse, keeping both the card and the actual time of flight live.
func wake() -> void:
    for pressed: bool in [true,false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = Vector2(193,361)
        event.global_position = event.position
        event.pressed = pressed
        root.push_input(event,true)
    await create_timer(5.33).timeout
    var visible := 0
    var total := 0
    for part in stone.get_children():
        if not part.has_meta("sprout"): continue
        total += 1
        if part.material_override.get_shader_parameter("grow_h")> -999.0: visible += 1
    print("BUDS ",visible,"/",total)

func face_camera() -> void:
    var bounds := AABB()
    for part in stone.get_children():
        if not part is MeshInstance3D or part.has_meta("sprout") or part.has_meta("our_life"): continue
        var box: AABB = part.transform*part.get_aabb()
        bounds = bounds.merge(box) if bounds.has_volume() else box
    var center := bounds.get_center()
    var turn := stone.global_basis.orthonormalized().transposed()*Basis.from_euler(Vector3(0.074,0.06,0.0))
    stone.transform *= Transform3D(turn,center-turn*center)
