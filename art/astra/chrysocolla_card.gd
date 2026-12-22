## Run the actual game reveal, then feed the same card more seeds in one
## short session. Optionally start with a normal reveal= command-line shot.
## -- ... save=astra_chry_... quiet area=1 card_h=186
##    dest=... cards=14,28,28_78,28_58,28_27,life8 [callouts=1]
extends SceneTree

var stone: Node3D
var dest := ""
var keys := PackedStringArray()
var life: GDScript
var angles := PackedStringArray()
var shots := 0
var main_reveal := false
var callouts := false
var moments := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="moments": moments = true
        if arg.begins_with("reveal="): main_reveal = true
        if arg.begins_with("callouts="): callouts = true
        if arg.begins_with("dest="): dest = arg.trim_prefix("dest=")
        if arg.begins_with("cards="): keys = arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("angles="): angles = arg.trim_prefix("angles=").split(",",false)
    node_added.connect(observe)
    play.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.name=="Chrysocolla" and node.has_meta("astra_genes"):
        stone = node

func pack(key: String) -> void:
    life.set("forced",true)
    life.set("kinds",["moss","lichen","fern","flowers","fungi","flies"] if key.begins_with("life") else [])

func play() -> void:
    life = load("res://scripts/astra/our_life.gd")
    pack(keys[0])
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var adapter: GDScript
    if not main_reveal:
        await create_timer(2.4).timeout
        adapter = load(get_script().resource_path.get_base_dir().path_join("chrysocolla_reveal.gd"))
        adapter.call("setup",callouts)
    for i in keys.size():
        var key := keys[i]
        if i>0:
            adapter.call("close")
            await create_timer(0.82).timeout
            stone = null
            pack(key)
        if i>0 or not main_reveal:
            var sd := int(key.trim_prefix("life").get_slice("_",0))
            var integ := int(key.get_slice("_",1)) if key.contains("_") else 100
            adapter.call("show_card",sd,integ)
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone):
            if Time.get_ticks_msec()-start>120000:
                push_error("No specimen for "+key)
                quit(2)
                return
            await process_frame
        if not adapter:
            adapter = load(get_script().resource_path.get_base_dir().path_join("chrysocolla_reveal.gd"))
        print("CARD ",key," ",stone.get_meta("composition")," ",stone.get_meta("astra_genes"))
        await create_timer(7.5 if i==0 else 2.4).timeout
        if i==0:
            # At fixed fps the game can still be warming its shaders.
            for attempt in 75:
                await RenderingServer.frame_post_draw
                var check := root.get_texture().get_image()
                var lit := 0
                for y in range(110,206,2):
                    for x in range(42,233,3):
                        if check.get_pixel(x,y).r>0.72: lit+=1
                if lit>60: break
                await create_timer(0.72).timeout
            await create_timer(5.8).timeout # let any initial achievement toast finish
        for pilot in stone.get_children():
            if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
            pilot.set_process(false)
            var landing := 0
            for j in pilot.sites.size():
                var site: Array = pilot.sites[j]
                if site[2]!="crystal" and site[0].z>pilot.sites[landing][0].z: landing = j
            var seated := 0
            for tick in 600*(pilot.sites.size()+1):
                pilot.update_pose(1.0/60)
                if pilot.current==landing and pilot.fly.state==pilot.fly.SIT:
                    seated+=1
                    if seated>=28: break
            print("LAND ",pilot.fly.spot[2])
        # Only turn the same pivot as a finger does. Never move a mesh or
        # change the lamps. The game's own callouts follow this transform.
        var pivot := stone.get_parent() as Node3D
        if moments:
            await sequence(pivot,key)
            continue
        var yaw := float(angles[i]) if angles.size()>i else 0.0
        for tick in 7:
            await process_frame
            pivot.rotation = Vector3(0.097,deg_to_rad(yaw),0)
        await RenderingServer.frame_post_draw
        var pic := root.get_texture().get_image()
        var path := dest.path_join(key+".png")
        var result := pic.save_png(path)
        print("CAPTURE ",key," ",pic.get_size()," ",error_string(result))
        if result==OK: shots+=1
    if adapter: adapter.call("close")
    await create_timer(0.82).timeout
    quit(int(shots!=keys.size()*(3 if moments else 1)))

# Test only. Give both versions exactly the same shader clock, even if the
# asynchronous warmup took different numbers of frames on their first card.
func sequence(pivot: Node3D,key: String) -> void:
    var crust := stone.get_node("Chrysocolla") as MeshInstance3D
    var mat := crust.get_active_material(0) as ShaderMaterial
    var frozen := Shader.new()
    frozen.code = mat.shader.code.replace("TIME","capture_time").replace(
        "uniform float phase;","uniform float phase;\nuniform float capture_time;")
    mat.shader = frozen
    for j in 3:
        mat.set_shader_parameter("capture_time",2.0+j*1.1)
        for tick in 9:
            await process_frame
            pivot.rotation = Vector3(0.097,deg_to_rad((j-1)*23.0),0)
        await RenderingServer.frame_post_draw
        var path := dest.path_join("%s_%d.png"%[key,j])
        var result := root.get_texture().get_image().save_png(path)
        print("CAPTURE ",path," ",error_string(result))
        if result==OK: shots+=1
