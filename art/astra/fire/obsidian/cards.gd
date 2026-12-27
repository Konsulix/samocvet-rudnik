## Photograph real Reveal cards in a single short session. Each list item
## is seed[:yaw_degrees[:pitch_degrees[:condition[:life]]]]. Prefix + for callouts.
## Add frames=N to sample the animation every six frames from the first shot.
extends SceneTree

var _dest := ""
var _queue := PackedStringArray()
var _frames := 1
var _stone: Node3D
var _view: Control

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): _dest=arg.trim_prefix("dest=")
        if arg.begins_with("list="): _queue=arg.trim_prefix("list=").split(",",false)
        if arg.begins_with("frames="): _frames=maxi(1,int(arg.trim_prefix("frames=")))
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Obsidian" and node.has_meta("astra_genes"):
        _stone=node
    if node is Control and "studio" in node and "live" in node and "still" in node:
        _view=node

func _ready_card() -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(_stone) or not is_instance_valid(_view):
        if Time.get_ticks_msec()-start>33000:
            push_error("Could not display the Obsidian card")
            return false
        await process_frame
    return true

func _run() -> void:
    if not OS.get_cmdline_user_args().has("save=obsidian_gallery") or _dest.is_empty():
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(_dest)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await _ready_card():
        quit(2)
        return
    await create_timer(6.7).timeout
    var folder: String=get_script().resource_path.get_base_dir()
    var reveal=load(folder.path_join("reveal.gd"))
    var gen=load("res://scripts/astra/obsidian.gd")
    for tag in _queue:
        reveal.close()
        await create_timer(0.47).timeout
        _stone=null
        _view=null
        var item := tag.trim_prefix("+").split(":")
        var sd := int(item[0])
        var garden := item.size()>4 and item[4]=="life"
        var condition := int(item[3]) if item.size()>3 else 100
        reveal.show_card(sd,tag.begins_with("+"),condition,garden)
        if not await _ready_card():
            quit(2)
            return
        await create_timer(0.57).timeout
        var specimen: Dictionary=_stone.get_meta("astra_genes").duplicate()
        if garden:
            for k: String in specimen.keys():
                if k.begins_with("life_"): specimen.erase(k)
        if specimen!=gen.genes(sd) or not is_instance_valid(_view.live):
            print("OBSIDIAN CARD mismatch ",tag," ",_stone.get_meta("astra_genes")," expected ",gen.genes(sd)," ",_view.live)
            await create_timer(2.0).timeout
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(_dest.path_join("check.png"))
            push_error("Unexpected specimen for "+tag)
            quit(2)
            return
        _view.still=true
        var yaw := float(item[1]) if item.size()>1 else 3.4
        var pitch := float(item[2]) if item.size()>2 else 7.0
        _view.live.rotation=Vector3(deg_to_rad(pitch),deg_to_rad(yaw),0)
        await create_timer(1.43).timeout
        if _stone.has_meta("sprout"):
            for down: bool in [true,false]:
                var tap := InputEventMouseButton.new()
                tap.button_index=MOUSE_BUTTON_LEFT
                tap.pressed=down
                tap.position=_view.get_global_rect().get_center()
                tap.global_position=tap.position
                root.push_input(tap,true)
                await process_frame
            await create_timer(1.62).timeout
            print("GROW ",sd," ",_stone.get_node("GrowthLight").elapsed)
        # A series lets us select a phase without changing the shader
        # clock or rebuilding the stone. The original one-shot mode is
        # unchanged, including its filenames.
        for i in _frames:
            if i>0:
                for step in 6: await process_frame
            await RenderingServer.frame_post_draw
            var shot := root.get_texture().get_image()
            var suffix := "_%02d"%i if _frames>1 else ""
            var path := _dest.path_join(tag.replace(":","_")+suffix+".png")
            var err := shot.save_png(path)
            if err!=OK or shot.get_size()!=Vector2i(390,844):
                push_error("Could not save card "+path+" "+error_string(err))
                quit(2)
                return
            if i==0: print("OBSIDIAN CARD ",tag," ",shot.get_size()," ",_stone.get_meta("astra_genes")," ",_stone.get_meta("mass",{}).get("units",0)," OK")
    quit()
