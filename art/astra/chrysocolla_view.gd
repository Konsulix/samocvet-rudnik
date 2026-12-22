## Inspect many finds in a single short-lived game studio.
## -- folder px seed[_integrity],... [yaw,...] [pitch] [zoom]
extends SceneTree

func _init() -> void:
    inspect.call_deferred()

func inspect() -> void:
    var args := OS.get_cmdline_user_args()
    var script = load("res://scripts/astra/chrysocolla.gd")
    var studio = load("res://scripts/specimen/spec_studio.gd").make(int(args[1]))
    var life = load("res://scripts/astra/our_life.gd")
    root.add_child(studio.vp)
    studio.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    var turns := (args[3] if args.size()>3 else "0").split(",")
    var pitch := float(args[4]) if args.size()>4 else 8.0
    var zoom := float(args[5]) if args.size()>5 else 1.0
    studio.cam.fov = 28.0/zoom
    for key in args[2].split(","):
        var sd := int(key.trim_prefix("life").trim_prefix("guest").get_slice("_",0))
        var condition := int(key.get_slice("_",1)) if key.contains("_") else 100
        var piece: Node3D
        if key.begins_with("guest"):
            piece = script.companion_piece(sd,0.31)
        else:
            piece = script.build(sd,{integ=condition})
            if key.begins_with("life"):
                life.kinds = ["moss","lichen","flowers","fern","fungi","flies"]
                life.grow(piece,sd)
        piece.set_meta("astra_frame",true)
        var pivot: Node3D = studio.seat(piece)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        print("VIEW ",key," ",piece.get_meta("composition","guest")," ",
            piece.get_meta("rock_share",{})," ",piece.get_meta("astra_genes",{}))
        for yaw in turns:
            pivot.rotation = Vector3(deg_to_rad(pitch),deg_to_rad(float(yaw)),0)
            for i in 5: await RenderingServer.frame_post_draw
            var pic: Image = studio.vp.get_texture().get_image()
            var path := args[0].path_join(key+("_"+yaw if turns.size()>1 else "")+".png")
            assert(pic.save_png(path)==OK)
        pivot.free()
    studio.vp.free()
    quit()
