## Capture two poses of one live fluorite in the ordinary reward card.
## Use --script <absolute path> plus the Astra card arguments, after=39
## and turn_path=<absolute prefix> axis=pitch|roll|yaw start=-17 roll=17.
## Set drag=1 to exercise mouse input (start/roll in pixels), or absolute=1
## to keep a repeatable pair of angles while the card idles without labels.
extends SceneTree

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
var sample: Node3D
var path := ""
var axis := Vector3.BACK
var first := 0.0
var angle := 68.0
var drag := false
var absolute := false

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("turn_path="): path = arg.trim_prefix("turn_path=")
        if arg.begins_with("roll="): angle = float(arg.trim_prefix("roll="))
        if arg.begins_with("start="): first = float(arg.trim_prefix("start="))
        if arg == "axis=pitch": axis = Vector3.RIGHT
        if arg == "axis=yaw": axis = Vector3.UP
        if arg == "drag=1": drag = true
        if arg == "absolute=1": absolute = true
    node_added.connect(_observe)
    play.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name == "Fluorite" and node.has_meta("astra_genes"):
        sample = node

func save_frame(suffix: String) -> void:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var err := image.save_png(path+"_"+suffix+".png")
    var bubble: Vector3 = sample.offset if sample is Enhydro else Vector3.ZERO
    print("TURN ",suffix," ",error_string(err)," ",image.get_size()," ",bubble,
            " pose ",sample.global_transform.basis.orthonormalized())
    if err != OK: quit(2)

func mouse_move(distance: Vector2) -> void:
    # Feed the viewport only. The cursor on the desktop stays untouched.
    var p := Vector2(192,369) - distance*0.5
    var press := InputEventMouseButton.new()
    press.position = p
    press.global_position = p
    press.button_index = MOUSE_BUTTON_LEFT
    press.pressed = true
    press.button_mask = MOUSE_BUTTON_MASK_LEFT
    root.push_input(press,true)
    for i in 12:
        var motion := InputEventMouseMotion.new()
        motion.relative = distance/12.0
        motion.velocity = distance*2.7
        p += motion.relative
        motion.position = p
        motion.global_position = p
        motion.button_mask = MOUSE_BUTTON_MASK_LEFT
        root.push_input(motion,true)
        await create_timer(0.026).timeout
    var release := InputEventMouseButton.new()
    release.position = p
    release.global_position = p
    release.button_index = MOUSE_BUTTON_LEFT
    release.pressed = false
    root.push_input(release,true)
    await create_timer(0.28).timeout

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
            print("TURN no Fluorite")
            quit(2)
            return
        await process_frame
    await create_timer(9.0).timeout
    if not is_instance_valid(sample): return
    var box := AABB()
    for item in sample.get_children():
        if item is MeshInstance3D:
            var bounds: AABB = item.transform*item.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
    var pivot := box.get_center()
    var initial := sample.transform
    var direction := Vector2.RIGHT if axis==Vector3.UP else Vector2.DOWN
    var before := Vector3.ZERO
    for i in 2:
        var step := first if i==0 else angle
        if drag:
            await mouse_move(direction*step)
        else:
            var turn := Basis(axis,deg_to_rad(step))
            if absolute:
                # The card keeps spinning the parent while callouts are
                # hidden. Express each requested pose in that moving frame.
                var finish := Time.get_ticks_msec()+1100
                while Time.get_ticks_msec()<finish:
                    await process_frame
                    sample.transform = initial
                    var local := sample.global_transform.basis.orthonormalized().transposed()*turn
                    sample.transform = initial*Transform3D(local,pivot-local*pivot)
            else:
                sample.transform = initial*Transform3D(turn,pivot-turn*pivot)
                await create_timer(1.13).timeout
        await save_frame("a" if i==0 else "b")
        if i==0 and sample is Enhydro: before = sample.offset
    if sample is Enhydro:
        var travel := before.distance_to(sample.offset)
        print("TURN movement ",travel)
        if axis!=Vector3.UP and travel<0.08:
            quit(1)
            return
    quit(0)
