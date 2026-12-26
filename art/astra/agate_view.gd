## Render specimen studies in the same studio as the card, in a single run.
## -- <absolute folder> <px> <seeds,> [yaw,...] [pitch] [zoom]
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
    studio.cam.fov = 28.0 / zoom
    for key in args[2].split(","):
        var start := Time.get_ticks_usec()
        var piece: Node3D = generator.build(int(key))
        var ms := (Time.get_ticks_usec() - start) * 0.001
        piece.set_meta("astra_frame", true)
        var pivot: Node3D = studio.seat(piece)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        print("AGATE ", key, " ", piece.get_meta("composition"), " ", piece.get_meta("astra_palette"),
                " ", piece.get_meta("rock_mineral"), " ", piece.get_meta("astra_genes"), " ", ms, " ms")
        for yaw in turns:
            pivot.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(float(yaw)), 0.0)
            for i in 4:
                await RenderingServer.frame_post_draw
            var pic: Image = studio.vp.get_texture().get_image()
            var path := args[0].path_join(key + ("_" + yaw if turns.size() > 1 else "") + ".png")
            if pic.save_png(path) != OK:
                quit(1)
                return
        pivot.free()
    studio.vp.free()
    quit()
