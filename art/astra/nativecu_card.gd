## Batch sampler for the actual reward card. Run at 390 x 844 on a
## separate test save. Keys are [life][seed][_integrity]. Prefix + for
## callouts. Keep one window for the whole series.
extends SceneTree

var stone: Node3D
var dest := ""
var queue := PackedStringArray()

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("cards="): queue=arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
    node_added.connect(observe)
    play.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.name=="Native Copper" and node.has_meta("astra_genes"):
        stone=node

func ready_for_card() -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>120000:
            push_error("No Native Copper mesh")
            return false
        await process_frame
    return true

func play() -> void:
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced=true
    bridge.kinds=[]
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await ready_for_card():
        quit(2)
        return
    var script: String = get_script().resource_path.get_base_dir().path_join("nativecu_reveal.gd")
    var adapter := load(script) as GDScript
    while not root.find_children("*","Boot",true,false).is_empty():
        await process_frame
    await create_timer(6.4).timeout
    for cmd in queue:
        adapter.call("close")
        await create_timer(0.52).timeout
        stone=null
        var live := cmd.contains("life")
        var key := cmd.trim_prefix("+")
        var parts := key.trim_prefix("life").split("_")
        var sd := int(parts[0])
        var integ := int(parts[1]) if parts.size()>1 else 100
        bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"] if live else []
        adapter.call("show_card",sd,integ,cmd.begins_with("+"))
        if not await ready_for_card():
            quit(2)
            return
        await create_timer(3.21 if not live else 4.1).timeout
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        var path := dest.path_join(cmd+".png")
        var code := img.save_png(path)
        print("CAPTURE ",cmd," ",img.get_size()," ",stone.get_meta("astra_genes")," ",error_string(code))
        if code!=OK or img.get_size()!=Vector2i(390,844):
            quit(3)
            return
    quit()
