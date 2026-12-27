## Sample the real 390 x 844 game cards in a single short session.
## -- save=astra_sulphur quiet area=0 astra=sulphur reveal=<first>
##    dest=<absolute directory> cards=<same first>,seed[_integ],... [callouts=1]
extends SceneTree

var stone: Node3D
var dest := ""
var seeds := PackedStringArray()
var labels := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): seeds = arg.trim_prefix("cards=").split(",",false)
        if arg=="callouts=1": labels = true
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Sulphur" and node.has_meta("astra_genes"):
        stone = node

func _wait() -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>85000: return false
        await process_frame
    return true

func _bloom() -> void:
    # Tap the displayed crystal. Wait for the card's final pulse.
    var show := stone.get_node_or_null("GrowthLight")
    if not show: return
    for down in [true,false]:
        var event := InputEventMouseButton.new()
        event.position = root.get_visible_rect().get_center()-Vector2(0,39)
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        root.push_input(event,true)
        await process_frame
    var limit := Time.get_ticks_msec()+8500
    while show.finish<0.0 and Time.get_ticks_msec()<limit: await process_frame
    print("BLOOM ",show.buds.size()," ",show.elapsed," ",show.finish)
    if show.finish>=0.0: await create_timer(0.28).timeout

func _run() -> void:
    var adapter: GDScript
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var sheet := Image.create_empty(390*seeds.size(),844,false,Image.FORMAT_RGB8)
    for i in seeds.size():
        if i>0:
            if not adapter:
                adapter = load(get_script().resource_path.get_base_dir().path_join("sulphur_reveal.gd"))
            adapter.call("close")
            await create_timer(0.61).timeout
            stone = null
            var args := seeds[i].split("_")
            adapter.call("show_card",int(args[0]),labels,int(args[1]) if args.size()>1 else 100)
        if not await _wait():
            push_error("SULPHUR missing card "+seeds[i])
            quit(2)
            return
        if i==0:
            while not root.find_children("*","Boot",true,false).is_empty():
                await process_frame
        await create_timer(8.7 if i==0 else 3.78).timeout
        if stone.has_meta("sprout"): await _bloom()
        # On an empty card there is no label mode to arrest auto-spin.
        # Record the front view on that same game turntable.
        if OS.get_cmdline_user_args().has("front") and stone.get_parent() is Node3D:
            var pivot := stone.get_parent() as Node3D
            print("POSE ",seeds[i]," ",pivot.name," ",pivot.rotation," model ",stone.rotation)
            pivot.rotation = Vector3.ZERO
        await RenderingServer.frame_post_draw
        var pic := root.get_texture().get_image()
        if pic.get_size()!=Vector2i(390,844):
            push_error("SULPHUR unexpected card size")
            quit(3)
            return
        print("CARD MODEL ",seeds[i]," ",stone.get_meta("mass",{})," ",stone.get_meta("composition",""),
                " ",stone.get_meta("palette",""))
        var err := pic.save_png(dest.path_join("card"+seeds[i]+".png"))
        print("SULPHUR CARD ",seeds[i]," ",stone.get_meta("astra_genes")," ",error_string(err))
        pic.convert(Image.FORMAT_RGB8)
        sheet.blit_rect(pic,Rect2i(0,0,390,844),Vector2i(i*390,0))
    var result := sheet.save_png(dest.path_join("cards.png"))
    print("SULPHUR SHEET ",sheet.get_size()," ",error_string(result))
    quit(result)
