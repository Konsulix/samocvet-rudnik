## Initial game reveal and further cards in one window, against a separate save.
extends SceneTree

var dest := ""
var queue := PackedStringArray()
var stone: Node3D
var display: Control

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
        if arg.begins_with("list="): queue=arg.trim_prefix("list=").split(",",false)
    node_added.connect(_observe)
    play.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Aragonite" and node.has_meta("astra_genes"):
        stone=node
    if node is Control and node.get_script() and node.get_script().resource_path.ends_with("/spec_view.gd"):
        display=node

func ready_for_card(boot: bool) -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>45000:
            push_error("Aragonite did not appear")
            return false
        await process_frame
    await create_timer(6.5 if boot else 0.61).timeout
    for attempt in 42:
        await RenderingServer.frame_post_draw
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(140,193,2):
            for x in range(42,233,3):
                if check.get_pixel(x,y).r>0.72: lit+=1
        if lit>60: return true
        await create_timer(0.35).timeout
    push_error("Game card still covered")
    return false

func play() -> void:
    if not OS.get_cmdline_user_args().has("save=aragonite_gallery"):
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(dest)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await ready_for_card(true):
        quit(2)
        return
    var driver := load(get_script().resource_path.get_base_dir().path_join("reveal.gd")) as GDScript
    if not driver or not driver.can_instantiate():
        quit(2)
        return
    for key in queue:
        driver.call("close")
        await create_timer(0.48).timeout
        display=null
        stone=null
        var spec := key.trim_prefix("+").trim_prefix("life").split(":")
        var sample := spec[0].split("@")
        var sd := int(sample[0])
        var integ := int(sample[1]) if sample.size()>1 else 100
        var life := key.contains("life")
        driver.call("show_card",sd,key.begins_with("+"),integ,life)
        if not await ready_for_card(false):
            quit(2)
            return
        if not is_instance_valid(display) or not is_instance_valid(display.live):
            push_error("No specimen in the card")
            quit(2)
            return
        display.still=true
        var yaw := deg_to_rad(float(spec[1])) if spec.size()>1 else 0.06
        var pitch := deg_to_rad(float(spec[2])) if spec.size()>2 else 0.12
        display.live.rotation=Vector3(pitch,yaw,0)
        await create_timer(1.57 if key.begins_with("+") else 1.15).timeout
        if stone.has_meta("sprout"):
            for pressed: bool in [true,false]:
                var tap := InputEventMouseButton.new()
                tap.button_index=MOUSE_BUTTON_LEFT
                tap.pressed=pressed
                tap.position=Vector2(193,361)
                tap.global_position=tap.position
                root.push_input(tap,true)
            await create_timer(5.58).timeout
            for part in stone.get_children():
                if part.has_meta("sprout"):
                    print("BUD ",key," ",part.material_override.get_shader_parameter("grow_h"))
        if life:
            var living := []
            for part in stone.get_children():
                if part.has_meta("our_life"): living.append(part.get_meta("gene",""))
            print("LIFE ",key," ",living)
        await RenderingServer.frame_post_draw
        var frame := root.get_texture().get_image()
        var file := dest.path_join(key.replace(":","_")+".png")
        var err := frame.save_png(file)
        var used: int = stone.get_meta("aragonite_seed",-1)
        print("CARD ",key," ",used," ",frame.get_size()," ",stone.get_meta("astra_genes")," ",error_string(err)," ",stone.get_meta("integ"))
        if err or used!=sd or stone.get_meta("integ")!=integ or frame.get_size()!=Vector2i(390,844):
            quit(2)
            return
    quit()
