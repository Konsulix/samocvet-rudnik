## Drive the real Copper Mountain reward in one small process.
## --resolution 390x844 -s <absolute path> -- save=astra_malachite quiet
## area=1 reveal=3 sid=malachite kind=crystal astra=malachite dest=<absolute>
## more=3,tag6,life10,3:77,27:100:0.19:0.29
## Each key is [tag|life]seed[:integrity[:yaw[:pitch]]].
## With --fixed-fps 15, triples=7,79,... synchronizes two runs to the
## same shader clock and takes two extra frames for the listed seeds.
extends SceneTree

var stone: Node3D
var dest := ""
var queue := PackedStringArray()
var adapter: GDScript
var errors := 0
var triples := PackedStringArray()
var target_frame := 600

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("more="): queue=arg.trim_prefix("more=").split(",",false)
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
        if arg.begins_with("triples="): triples=arg.trim_prefix("triples=").split(",",false)
    node_added.connect(observe)
    play.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.name=="Malachite" and node.has_meta("composition"):
        stone=node

func ready_card() -> bool:
    var start := Time.get_ticks_msec()
    while not is_instance_valid(stone):
        if Time.get_ticks_msec()-start>55000:
            push_error("No malachite in the reward")
            return false
        await process_frame
    return true

func play() -> void:
    adapter=load(get_script().resource_path.get_base_dir().path_join("malachite_reveal.gd"))
    adapter.call("set_life",false)
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    if not await ready_card():
        quit(2)
        return
    await create_timer(9.0).timeout
    for key in queue:
        adapter.call("close")
        await create_timer(0.73).timeout
        stone=null
        var live := key.begins_with("life")
        var label := key.begins_with("tag")
        var p := key.trim_prefix("tag").trim_prefix("life").split(":")
        var sd := int(p[0])
        var integ := int(p[1]) if p.size()>1 else 100
        adapter.call("show_card",sd,integ,live,label)
        if not await ready_card():
            quit(2)
            return
        var orientation := Vector3(float(p[3]) if p.size()>3 else 0.097,float(p[2]) if p.size()>2 else 0.075,0)
        await capture(key,orientation,live,str(sd) in triples)
        target_frame+=270
    print("RESULT ",queue.size()," captures, errors=",errors)
    quit(int(errors>0))

# Stop during a real landing at the front. The pilot controls the pose
# and contact with the actual perch on the rock, plant or mineral.
func visit() -> void:
    for pilot in stone.get_children():
        if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
        pilot.set_process(false)
        var landing := 0
        for i in pilot.sites.size():
            if pilot.sites[i][0].z>pilot.sites[landing][0].z: landing=i
        for frame in 900*(pilot.sites.size()+1):
            pilot.update_pose(1.0/60)
            if pilot.fly.state==pilot.fly.SIT and pilot.fly.spot[0]==pilot.sites[landing][0]:
                for j in 35: pilot.update_pose(1.0/60)
                print("LAND ",pilot.fly.spot[2])
                return
        push_error("No landing")
        errors+=1

func capture(key: String, pose: Vector3, live: bool, motion: bool) -> void:
    var pivot := stone.get_parent() as Node3D
    pivot.rotation=pose
    await create_timer(4.2).timeout
    if not adapter.call("verify",stone):
        push_error("Price or pair check failed for "+key)
        errors+=1
    if live: visit()
    if not triples.is_empty():
        # Stop the card's automatic sway while shader TIME keeps advancing.
        var viewport := stone.get_viewport() as SubViewport
        var view := viewport.get_parent()
        while view and not view.has_method("show_spec"):
            view=view.get_parent()
        if not view:
            push_error("No specimen view for "+key)
            errors+=1
            return
        view.set_process(false)
        pivot.rotation=pose
        viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    for moment in (3 if motion else 1):
        var frames := 7
        if not triples.is_empty():
            frames=target_frame+moment*22-Engine.get_frames_drawn()
            if frames<1:
                push_error("Missed capture frame for "+key)
                errors+=1
                return
        for i in frames:
            await RenderingServer.frame_pre_draw
            pivot.rotation=pose
            pivot.force_update_transform()
        await RenderingServer.frame_post_draw
        save_frame(key if moment==0 else key+"_t"+str(moment))

func save_frame(key: String) -> void:
    var image := root.get_texture().get_image()
    var path := dest.path_join(key.replace(":","_")+".png")
    var err := image.save_png(path)
    if err!=OK: errors+=1
    print("CARD ",key," frame ",Engine.get_frames_drawn()," ",image.get_size()," ",stone.get_meta("composition")," ",
        stone.get_meta("astra_genes")," ",error_string(err))
