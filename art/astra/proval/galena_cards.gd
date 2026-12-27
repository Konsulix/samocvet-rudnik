## Sample several ordinary reward cards in a single short Godot session.
## Use --resolution 390x844 --fixed-fps 12 --disable-vsync -s <this file>
## -- save=astra_galena quiet area=0 reveal=FIRST astra=galena
## shot=user://astra_galena.png after=3600 cards=FIRST,SECOND,... dest=FOLDER
## Append _79, _59, _27 etc. to later seeds to set the condition.
## Prefix later seeds with + for callouts. Optional phases=N takes successive
## frames of the studio's normal sway. No camera, lighting or pose overrides.
extends SceneTree

var stone: Node3D
var dest := ""
var cards := PackedStringArray()
var phases := 1

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("cards="): cards = arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("phases="): phases = maxi(1,int(arg.trim_prefix("phases=")))
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Galena" and node.has_meta("astra_genes"):
        stone = node

func _run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var helper: GDScript
    for i in cards.size():
        var key := cards[i]
        if i>0:
            helper.call("close")
            await create_timer(.61).timeout
            stone = null
            var args := key.trim_prefix("+").split("_")
            helper.call("reveal",int(args[0]),key.begins_with("+"),int(args[1]) if args.size()>1 else 100)
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone) or not root.find_children("*","Boot",true,false).is_empty():
            if Time.get_ticks_msec()-start>85000:
                push_error("No Galena reward for "+key)
                quit(1)
                return
            await process_frame
        if not helper:
            var path: String = get_script().resource_path.get_base_dir().path_join("galena_reveal.gd")
            helper = load(path) as GDScript
        await create_timer(5.42 if i==0 else 3.64).timeout
        var buds := []
        if stone.has_meta("sprout"):
            for part in stone.get_children():
                if part.has_meta("sprout"): buds.append(part.material_override)
            for pressed: bool in [true,false]:
                var tap := InputEventMouseButton.new()
                tap.position = Vector2(193,361)
                tap.global_position = tap.position
                tap.button_index = MOUSE_BUTTON_LEFT
                tap.pressed = pressed
                root.push_input(tap,true)
            await create_timer(5.65).timeout
            print("PULSE ",key," ",buds.map(func(m: ShaderMaterial): return m.get_shader_parameter("grow_h")))
        for phase in phases:
            if phase: await create_timer(.81).timeout
            await RenderingServer.frame_post_draw
            var pic := root.get_texture().get_image()
            var name := key if phase==0 else key+"_"+str(phase)
            var err := pic.save_png(dest.path_join(name+".png"))
            var pose := stone.global_basis.orthonormalized().get_euler()
            print("GALENA ",name," ",pic.get_size()," ",stone.get_meta("astra_genes")," ",error_string(err)," ",pose)
            if err!=OK or pic.get_size()!=Vector2i(390,844):
                quit(2)
                return
        if not buds.is_empty() and OS.get_cmdline_user_args().has("reset"):
            await create_timer(11.).timeout
            print("RETURN ",key," ",buds.map(func(m: ShaderMaterial): return m.get_shader_parameter("grow_h")))
    if helper:
        helper.call("close")
        node_added.disconnect(_observe)
        stone = null
        await create_timer(.61).timeout
    quit()
