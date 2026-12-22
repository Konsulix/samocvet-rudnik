## Batch sampler for the actual reward card. Run at 390 x 844 on a
## separate test save. Keys are [life][seed][_integrity]. Prefix + for
## callouts. Optional phases=N takes successive unmodified frames
## of the moving patina, forge heat and swaying reflection.
## Pass matched for paired comparisons at 0, 1.1 and 2.2 seconds.
## Only the mirage series turns between those samples.
extends SceneTree

var stone: Node3D
var dest := ""
var phases := 1
var queue := PackedStringArray()
var matched := false
var yaw := 0.0
var clock_shader: Shader

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="matched": matched=true
        if arg.begins_with("cards="): queue=arg.trim_prefix("cards=").split(",",false)
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
        if arg.begins_with("phases="): phases=maxi(1,int(arg.trim_prefix("phases=")))
    node_added.connect(observe)
    play.call_deferred()

# Reproducible A/B captures. Override only the card pivot and the clock
# input of an in-memory copy of the copper shader.
func lock_pose() -> void:
    if is_instance_valid(stone) and stone.is_inside_tree():
        stone.get_parent().transform=Transform3D(Basis.from_euler(Vector3(0.06,yaw,0)),Vector3.UP*0.026)

func sample_time(seconds: float) -> void:
    var mesh := stone.get_node("Copper") as MeshInstance3D
    var mat := mesh.get_active_material(0) as ShaderMaterial
    if not clock_shader:
        clock_shader=Shader.new()
        clock_shader.code=mat.shader.code.replace("TIME","sample_seconds").replace(
            "uniform int magic;","uniform int magic;\nuniform float sample_seconds;")
    mat.shader=clock_shader
    mat.set_shader_parameter("sample_seconds",seconds)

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
        if not adapter.call("check_card",sd,stone.get_meta("astra_genes")):
            push_error("Missing native copper pair or price for %d" % sd)
            quit(4)
            return
        var frames := phases
        var turn := false
        if matched:
            var genes: Dictionary = stone.get_meta("astra_genes")
            turn=genes.has("nativecu_mirage") or genes.has("malachite_mirage")
            if turn or genes.has("nativecu_tide") or genes.has("living_tide") or genes.has("nativecu_forge") or genes.has("irid") or genes.has("zoned"):
                frames=3
        for phase in frames:
            if matched:
                yaw=0.16
                if turn: yaw=[-0.28,0.0,0.28][phase]
                sample_time(phase*1.1)
                # Set the pivot after the studio update, before transforms
                # are flushed to the renderer. Keep its viewport drawing.
                for i in 3:
                    await create_timer(0.0).timeout
                    lock_pose()
            elif phase: await create_timer(0.55).timeout
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            var name := cmd if phase==0 else cmd+"@"+str(phase)
            var code := img.save_png(dest.path_join(name+".png"))
            print("CAPTURE ",name," ",img.get_size()," ",stone.get_meta("astra_genes")," ",error_string(code))
            if code!=OK or img.get_size()!=Vector2i(390,844):
                quit(3)
                return
    quit()
