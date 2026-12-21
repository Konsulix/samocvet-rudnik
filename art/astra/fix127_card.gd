## Photograph the game reveal, including real press/release and the return to idle.
extends SceneTree

const Planet := preload("res://scripts/astra/common/planet.gd")

var stone: Node3D
var dest := ""
var fixed: Transform3D
var locked := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="): dest=arg.trim_prefix("dest=")
    node_added.connect(observe)
    RenderingServer.frame_pre_draw.connect(pose)
    run.call_deferred()

func observe(node: Node) -> void:
    if node is Node3D and node.has_meta("astra_genes"):
        stone=node
        print("LIVE ",node.name," ",node.get_meta("astra_genes")," ",node.get_meta_list())

func pose() -> void:
    if locked and is_instance_valid(stone): stone.global_transform=fixed

func tap() -> void:
    for down: bool in [true,false]:
        var event := InputEventMouseButton.new()
        event.button_index=MOUSE_BUTTON_LEFT
        event.pressed=down
        event.position=Vector2(193,361)
        event.global_position=event.position
        root.push_input(event,true)
        await process_frame

func shot(suffix: String) -> void:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var path := dest+suffix+".png"
    print("SHOT ",path," ",error_string(image.save_png(path)))

func run() -> void:
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    for i in 1200:
        if is_instance_valid(stone): break
        await process_frame
    if not is_instance_valid(stone):
        quit(2)
        return
    # Freeze the initial longitude for side-by-side inspection. This
    # only pauses animation, like the identical orientation below.
    for node in stone.get_children():
        if node is Planet.Spin:
            node.set_process(false)
    for i in 900:
        await RenderingServer.frame_post_draw
        var check := root.get_texture().get_image()
        var lit := 0
        for y in range(150,195,2):
            for x in range(40,222,2):
                if check.get_pixel(x,y).r>0.8: lit+=1
        if lit>60: break
    await create_timer(9.0).timeout
    fixed=stone.global_transform
    locked=true
    var bounds := AABB()
    for part in stone.get_children():
        if part is MeshInstance3D and not part.has_meta("sprout"):
            var box: AABB = part.transform*part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var center := bounds.get_center()
    var local := fixed.basis.orthonormalized().transposed()*Basis(Vector3.RIGHT,0.18)*Basis(Vector3.UP,0.08)
    fixed *= Transform3D(local,center-local*center)
    for i in 4: await process_frame
    await shot("")
    if not stone.has_meta("planet") and (stone.has_meta("sprout") or stone.has_meta("alex_glass")):
        await tap()
        for i in 161:
            if i%4==0:
                var state := []
                if stone.has_meta("alex_glass"): state.append(stone.get_meta("alex_glass").get_shader_parameter("lamp"))
                for part in stone.get_children():
                    if part.has_meta("sprout"):
                        var m: ShaderMaterial = part.material_override
                        state.append([snappedf(m.get_shader_parameter("grow_h"),0.01),m.get_shader_parameter("grow_heat")])
                print("TAP ",i," ",state)
            if i in [4,12,24,36,48,60,72,84,96,108,120,152]: await shot("_"+str(i))
            await process_frame
        if stone.has_meta("alex_glass"):
            await tap()
            await create_timer(2.0).timeout
            print("SECOND ",stone.get_meta("alex_glass").get_shader_parameter("lamp"))
    quit()
