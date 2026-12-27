## Sample several ordinary reward cards in a single short Godot session.
## Use --resolution 390x844 --fixed-fps 12 --disable-vsync -s <this file>
## -- save=astra_galena quiet area=0 reveal=FIRST astra=galena
## shot=user://astra_galena.png after=3600 cards=FIRST,SECOND,... dest=FOLDER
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
            helper.call("reveal",int(key.trim_prefix("+")),key.begins_with("+"))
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
    if helper:
        helper.call("close")
        node_added.disconnect(_observe)
        stone = null
        await create_timer(.61).timeout
    quit()
