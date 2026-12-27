## Render specimen studies in the same studio as the card, in a single run.
## -- <absolute folder> <px> <seeds,> [yaw,...] [pitch] [zoom] [cycle]
## For the same stone at different conditions use 17-100,17-80,17-60,17-30.
## With "life" grow the native game layer before seating the stone.
## With "cycle" the angles are growth phases of the main ice feather.
extends SceneTree

func _init() -> void:
    inspect.call_deferred()

func inspect() -> void:
    var args := OS.get_cmdline_user_args()
    var generator = load("res://scripts/astra/agate.gd")
    var studio = load("res://scripts/specimen/spec_studio.gd").make(int(args[1]))
    root.add_child(studio.vp)
    studio.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    var turns := (args[3] if args.size() > 3 else "0").split(",")
    var pitch := float(args[4]) if args.size() > 4 else 6.0
    var zoom := float(args[5]) if args.size() > 5 else 1.0
    var cycle := args.size() > 6 and args[6] == "cycle"
    var bridge: GDScript
    if args.size() > 6 and args[6] == "life":
        bridge = load("res://scripts/astra/our_life.gd")
        bridge.set("kinds", ["moss", "fern", "flowers", "fungi", "lichen", "flies"])
    var frozen: Shader
    studio.cam.fov = 28.0 / zoom
    for key in args[2].split(","):
        var start := Time.get_ticks_usec()
        var parts := key.split("-")
        var piece: Node3D = generator.build(int(parts[0]), {integ=int(parts[1])} if parts.size()>1 else {})
        var ms := (Time.get_ticks_usec() - start) * 0.001
        if args.size() > 6 and args[6] == "druse":
            for part in piece.get_children():
                if part.has_meta("sprout"):
                    part.material_override.set_shader_parameter("grow_h", 10.0)
        if bridge:
            bridge.call("grow", piece, int(parts[0]))
            var batches := 0
            var butterflies := 0
            for part in piece.get_children():
                if part is MultiMeshInstance3D:
                    batches += 1
                elif part.has_method("update_pose"):
                    butterflies += 1
            print("LIFE ", key, " ", batches, " batches, ", butterflies, " butterflies, ",
                    Time.get_ticks_msec()-int(start/1000.0), " ms")
        piece.set_meta("astra_frame", true)
        var pivot: Node3D = studio.seat(piece)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        print("AGATE ", key, " ", piece.get_meta("composition"), " ", piece.get_meta("astra_palette"),
                " ", piece.get_meta("rock_mineral"), " ", piece.get_meta("astra_genes"), " ", ms, " ms")
        var mat: ShaderMaterial = piece.get_node("Vesicle").get_active_material(0)
        if cycle:
            if not frozen:
                frozen = Shader.new()
                frozen.code = mat.shader.code.replace("TIME", "sample_time").replace(
                        "uniform float phase;", "uniform float phase;\nuniform float sample_time;")
            mat.shader = frozen
        for yaw in turns:
            var angle := deg_to_rad(float(yaw))
            if cycle:
                mat.set_shader_parameter("sample_time", (angle - float(mat.get_shader_parameter("phase"))) / 0.72)
                angle = 0.0
            pivot.rotation = Vector3(deg_to_rad(pitch), angle, 0.0)
            for i in 2:
                await RenderingServer.frame_post_draw
            var pic: Image = studio.vp.get_texture().get_image()
            var path := args[0].path_join(key + ("_" + yaw if turns.size() > 1 else "") + ".png")
            if pic.save_png(path) != OK:
                quit(1)
                return
        pivot.free()
    studio.vp.free()
    quit()
