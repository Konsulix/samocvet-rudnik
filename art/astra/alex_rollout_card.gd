## Run the game's actual main scene and photograph one live specimen twice.
## See alex_rollout.py. The generator alone never reads a viewport.
extends SceneTree

var sample: Node3D
var output := ""
var delay := 10.0
var fixed_pose: Transform3D
var lock_pose := false
var turn := 0.0

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("alex_out="): output = arg.trim_prefix("alex_out=")
        if arg.begins_with("settle="): delay = float(arg.trim_prefix("settle="))
        if arg.begins_with("turn="): turn = float(arg.trim_prefix("turn="))
    node_added.connect(_observe)
    RenderingServer.frame_pre_draw.connect(_pose)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.has_meta("alex_glass"):
        sample = node

func _pose() -> void:
    if lock_pose and is_instance_valid(sample):
        sample.global_transform = fixed_pose

func _take(suffix: String) -> void:
    for i in 5:
        await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var err := image.save_png(output+"_"+suffix+".png")
    print("ALEX_CARD ",suffix," ",error_string(err)," ",image.get_size()," pose ",sample.global_transform.basis.orthonormalized())
    if err!=OK:
        quit(2)

# Graphics preparation can finish later on a cold boot. Check the cream
# card title in the real frame instead of relying on a fixed timeout alone.
func _ready_card() -> bool:
    var image := root.get_texture().get_image()
    if image.get_size()!=Vector2i(390,844):
        return false
    var letters := 0
    for y in range(160,188,2):
        for x in range(44,220,2):
            var c := image.get_pixel(x,y)
            if c.r>0.88 and c.g>0.83 and c.b>0.65:
                letters += 1
    if letters<100:
        return false
    # The occasional award ribbon spans the width of the value bar.
    # Its gilt horizontal edge crosses both the left and right buttons.
    for y in range(580,636):
        var edge := 0
        for x in range(58,335,3):
            var pixel := image.get_pixel(x,y)
            if pixel.r>0.56 and pixel.g>0.40 and pixel.b<0.56 and pixel.r>pixel.b*1.25:
                edge += 1
        if edge>86:
            return false
    return true

func _run() -> void:
    var scene: String = ProjectSettings.get_setting("application/run/main_scene")
    if change_scene_to_file(scene)!=OK or output.is_empty():
        quit(2)
        return
    var start := Time.get_ticks_msec()
    while not is_instance_valid(sample):
        if Time.get_ticks_msec()-start>240000:
            print("ALEX_CARD missing live specimen")
            quit(2)
            return
        await process_frame
    Engine.time_scale = 2.5
    await create_timer(delay).timeout
    if not is_instance_valid(sample):
        quit(2)
        return
    await RenderingServer.frame_post_draw
    while not _ready_card():
        if Time.get_ticks_msec()-start>285000:
            root.get_texture().get_image().save_png(output+"_timeout.png")
            print("ALEX_CARD title still covered")
            quit(2)
            return
        await create_timer(0.35).timeout
        await RenderingServer.frame_post_draw
    Engine.time_scale = 1.0
    await create_timer(0.79).timeout
    var bounds := AABB()
    for part in sample.get_children():
        if part is MeshInstance3D and not part.has_meta("sprout"):
            var box: AABB = part.transform*part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var center := bounds.get_center()
    var local := sample.global_basis.orthonormalized().transposed()*Basis(Vector3.UP,deg_to_rad(turn))
    fixed_pose = sample.global_transform*Transform3D(local,center-local*center)
    lock_pose = true
    print("GENES ",sample.get_meta("astra_genes"))
    var glass: ShaderMaterial = sample.get_meta("alex_glass")
    await _take("day")
    _tap()
    if sample.has_meta("sprout"):
        await create_timer(2.85).timeout
        await _take("pulse")
        await create_timer(2.15).timeout
    else:
        await create_timer(2.2).timeout
    print("TAP ",glass.get_shader_parameter("lamp"))
    for part in sample.get_children():
        if part.has_meta("sprout"):
            print("BUD ",part.material_override.get_shader_parameter("grow_h")," ",part.material_override.get_shader_parameter("lamp"))
    await _take("lamp")
    _tap()
    await create_timer(2.5).timeout
    print("RETURN ",glass.get_shader_parameter("lamp"))
    quit()

func _tap() -> void:
    for down: bool in [true,false]:
        var tap := InputEventMouseButton.new()
        tap.button_index=MOUSE_BUTTON_LEFT
        tap.pressed=down
        tap.position=Vector2(193,361)
        tap.global_position=tap.position
        root.push_input(tap,true)
