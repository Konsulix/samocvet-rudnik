## Batch the real Copper Mountain reward cards in a single short-lived game.
## --path godot --resolution 390x844 -s <absolute path> -- save=astra_aquamarine
## quiet area=1 reveal=9 sid=aquamarine kind=crystal astra=aquamarine
## dest=<directory> cards=9,16@-0.18@0.1,43-59,life55
## Each entry is [life|roll]seed[-condition][@yaw@pitch]. The first is pristine.
extends SceneTree

var directory: String
var cards:=PackedStringArray()
var stone: Node3D
var view: Variant
var life: GDScript
var bridge: GDScript
var moments:=PackedStringArray()
var glass: Shader

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): directory=arg.trim_prefix("dest=")
        if arg.begins_with("cards="): cards=arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("moments="): moments=arg.trim_prefix("moments=").split(",",false)
    node_added.connect(observe)
    run.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.name=="Aquamarine" and node.has_meta("astra_genes"):
        var parent:=node.get_parent()
        while parent and not parent.has_method("show_spec"): parent=parent.get_parent()
        if parent:
            view=parent
            stone=node

func run() -> void:
    if cards.is_empty() or directory.is_empty():
        quit(2)
        return
    life=load("res://scripts/astra/our_life.gd")
    if not moments.is_empty():
        # Freeze the inclusion clock for paired captures, in memory only.
        glass=load("res://shaders/astra/aquamarine.gdshader")
        glass.code=glass.code.replace("void fragment()", "uniform float capture_time;\nvoid fragment()").replace("TIME", "capture_time")
    bridge=load(get_script().resource_path.get_base_dir().path_join("aquamarine_reveal.gd"))
    DirAccess.make_dir_recursive_absolute(directory)
    var first:=true
    for card in cards:
        var spec:=card.split("@")
        var label:=spec[0]
        var numbers:=label.trim_prefix("life").trim_prefix("roll").split("-")
        var seed_v:=int(numbers[0])
        var condition:=int(numbers[1]) if numbers.size()>1 else 100
        stone=null
        view=null
        life.forced=not label.begins_with("roll")
        if life.forced:
            life.kinds=["moss","fern","flowers","fungi","lichen","flies"] if label.begins_with("life") else []
        else:
            life.kinds=life.ROLL.keys()
        if first:
            change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
        else:
            bridge.show_card(seed_v,condition)
        var ok:=await capture(spec,first)
        if not ok:
            push_error("Missing or incomplete reward card "+card)
            quit(2)
            return
        first=false
        bridge.close()
        await create_timer(0.39).timeout
    print("CARDS ",cards.size()," OK")
    quit()

func capture(spec: PackedStringArray, first: bool) -> bool:
    var start:=Time.get_ticks_msec()
    while not is_instance_valid(stone) or not is_instance_valid(view) or not is_instance_valid(view.live):
        if Time.get_ticks_msec()-start>120000: return false
        await process_frame
    var live: Node3D=view.live
    view.still=true
    var yaw:=float(spec[1]) if spec.size()>1 else float(live.get_meta("face_at",0.0))
    var pitch:=float(spec[2]) if spec.size()>2 else 0.13
    live.rotation=Vector3(pitch,yaw,0)
    live.position=Vector3.ZERO
    await create_timer(2.4 if first else 1.1).timeout
    for attempt in 100:
        await RenderingServer.frame_post_draw
        var check:=root.get_texture().get_image()
        if check.get_size()!=Vector2i(390,844): return false
        var lit:=0
        for y in range(120,195,2):
            for x in range(42,233,3):
                if check.get_pixel(x,y).r>0.72: lit+=1
        if lit>60: break
        if attempt==99: return false
        await create_timer(0.48).timeout
    if first: await create_timer(0.68).timeout
    for attempt in 60:
        if not bridge.award_visible(): break
        if attempt==59: return false
        await create_timer(0.23).timeout
    # Hold the animal at a real landing on the front side of the specimen.
    for pilot in stone.get_children():
        if not pilot.has_method("update_pose") or pilot.sites.is_empty(): continue
        pilot.set_process(false)
        var landing:=0
        var best:=-INF
        for i in pilot.sites.size():
            var spot: Array=pilot.sites[i]
            var point: Vector3=live.basis*spot[0]
            var score:=point.z+0.12*point.y
            if spot[2]=="crystal": score-=pilot.span
            if score>best:
                landing=i
                best=score
        var idle:=0
        for frame in 720*(pilot.sites.size()+1):
            pilot.update_pose(1.0/60)
            if pilot.current==landing and pilot.fly.state==pilot.fly.SIT:
                idle+=1
                if idle>=36: break
            else: idle=0
        print("LAND ",pilot.fly.spot[2]," settled=",idle>=36)
    for moment in moments if not moments.is_empty() else PackedStringArray([""]):
        if moment!="":
            var crystal: MeshInstance3D=stone.get_node("Beryl")
            assert(crystal.get_active_material(0).shader==glass)
            crystal.get_active_material(0).set_shader_parameter("capture_time",float(moment))
        for frame in 4: await RenderingServer.frame_post_draw
        var shot:=root.get_texture().get_image()
        var label:=spec[0]+("_"+moment if moment!="" else "")
        var error:=shot.save_png(directory.path_join(label+".png"))
        print("CARD ",label," ",stone.get_meta("composition")," ",stone.get_meta("astra_genes")," ",error_string(error))
        if error!=OK: return false
    return true
