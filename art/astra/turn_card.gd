## Capture two views of one running Enhydro reward without changing the
## adapter. Launch in place of the ordinary main scene with --script.
## Use the normal Astra card arguments plus turn_path=<absolute prefix>
## and roll=<degrees>. Give the game's after= timeout at least 26 seconds.
extends SceneTree

const Enhydro := preload("res://scripts/astra/fluorite_water.gd")
var sample: Enhydro
var path := ""
var angle := 68.0

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("turn_path="): path = arg.trim_prefix("turn_path=")
        if arg.begins_with("roll="): angle = float(arg.trim_prefix("roll="))
    node_added.connect(_observe)
    play.call_deferred()

func _observe(node: Node) -> void:
    if node is Enhydro: sample = node

func save_frame(suffix: String) -> void:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var err := image.save_png(path+"_"+suffix+".png")
    print("TURN ",suffix," ",error_string(err)," ",image.get_size()," ",
            sample.glass.get_shader_parameter("bubble"))

func play() -> void:
    var main_path: String = ProjectSettings.get_setting("application/run/main_scene")
    var err := change_scene_to_file(main_path)
    if err != OK:
        print("TURN cannot start scene ",error_string(err))
        quit(2)
        return
    var start := Time.get_ticks_msec()
    while not is_instance_valid(sample):
        if Time.get_ticks_msec()-start > 80000:
            print("TURN no Enhydro")
            quit(2)
            return
        await process_frame
    await create_timer(12.0).timeout
    if not is_instance_valid(sample): return
    var box := AABB()
    for item in sample.get_children():
        if item is MeshInstance3D:
            var bounds: AABB = item.transform*item.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
    var pivot := box.get_center()
    var initial := sample.transform
    var before := sample.offset
    await save_frame("a")
    var turn := Basis(Vector3.BACK,deg_to_rad(angle))
    sample.transform = initial*Transform3D(turn,pivot-turn*pivot)
    await create_timer(1.45).timeout
    await save_frame("b")
    print("TURN movement ",sample.offset.distance_to(before))
    quit(0 if sample.offset.distance_to(before)>0.08 else 1)
