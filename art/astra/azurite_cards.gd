## Batch the real Reveal and SpecView in one window, with a separate test save.
## Run with --resolution 390x844 -s <path>/azurite_cards.gd --
## save=azurite_gallery quiet area=1 reveal=3 sid=azurite kind=crystal
## astra=azurite dest=<path> list=3,7:77,8:100:-10:12,l9,r11,+10
## l = all life, r = normal life roll, + = tap for callouts.
extends SceneTree

var dest := ""
var queue := PackedStringArray()
var stone: Node3D
var view: Control
var failed := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
        if arg.begins_with("list="): queue=arg.trim_prefix("list=").split(",",false)
    node_added.connect(_observe)
    play.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name=="Azurite" and node.has_meta("astra_genes"):
        stone=node
    if node is Control and node.get_script() and node.get_script().resource_path.ends_with("/spec_view.gd"):
        view=node

func wait_for_card(boot: bool) -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>45000:
            push_error("Could not build Azurite")
            return false
        await process_frame
    await create_timer(6.5 if boot else 0.53).timeout
    for attempt in 42:
        await RenderingServer.frame_post_draw
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(140,193,2):
            for x in range(42,233,3):
                if check.get_pixel(x,y).r>0.72: lit+=1
        if lit>60: return true
        await create_timer(0.35).timeout
    push_error("Reward card still covered")
    return false

func play() -> void:
    if not OS.get_cmdline_user_args().has("save=azurite_gallery"):
        push_error("Use the dedicated gallery save")
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(dest)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await wait_for_card(true):
        quit(2)
        return
    var adapter := load(get_script().resource_path.get_base_dir().path_join("azurite_reveal.gd")) as GDScript
    if not adapter or not adapter.can_instantiate():
        quit(2)
        return
    for tag in queue:
        adapter.call("close")
        await create_timer(0.45).timeout
        view=null
        stone=null
        var key := tag.trim_prefix("+")
        var spec := key.split(":")
        var sd := int(spec[0].trim_prefix("l").trim_prefix("r"))
        var integ := int(spec[1]) if spec.size()>1 else 100
        var st: Dictionary = adapter.call("show_card",sd,integ,key.left(1),key!=tag)
        if not await wait_for_card(false):
            failed=true
            break
        if is_instance_valid(view) and is_instance_valid(view.live):
            view.still=true
            var yaw := deg_to_rad(float(spec[2])) if spec.size()>2 else 0.06
            var pitch := deg_to_rad(float(spec[3])) if spec.size()>3 else 0.12
            view.live.rotation=Vector3(pitch,yaw,0)
        else:
            push_warning("No live SpecView")
        for pilot in stone.get_children():
            if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
            pilot.set_process(false)
            var landing := 0
            for i in pilot.sites.size():
                var priority := 0.0 if pilot.sites[i][2]=="crystal" else 0.43
                var current := 0.0 if pilot.sites[landing][2]=="crystal" else 0.43
                if pilot.sites[i][0].z+priority>pilot.sites[landing][0].z+current: landing=i
            var elapsed := 0
            for frame in 1200*(pilot.sites.size()+1):
                pilot.update_pose(1.0/60)
                if pilot.current==landing and pilot.fly.state==pilot.fly.SIT:
                    elapsed+=1
                    if elapsed>28: break
            print("LAND ",pilot.fly.spot[2])
        await create_timer(1.23).timeout
        await RenderingServer.frame_post_draw
        if not adapter.call("check_card",st,stone.get_meta("astra_genes")): failed=true
        var shot := root.get_texture().get_image()
        var name := tag.replace(":","_")+".png"
        var err := shot.save_png(dest.path_join(name))
        print("CARD ",tag," ",shot.get_size()," ",stone.get_meta("astra_genes")," ",error_string(err))
        if err!=OK: failed=true
    quit(2 if failed else 0)
