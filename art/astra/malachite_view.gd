## Reuse the game's own studio for detail, turn and integrity studies.
## -s <absolute path> -- <output directory> pixels seed[:integrity[:yaw[:pitch]]],... [motion]
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var spec = load("res://scripts/astra/malachite.gd")
    var studio = load("res://scripts/specimen/spec_studio.gd")
    var camera = studio.make(int(args[1]))
    root.add_child(camera.vp)
    var first := true
    for key in args[2].split(","):
        var p := key.split(":")
        var sd := int(p[0].trim_prefix("life").trim_prefix("small"))
        var integ := int(p[1]) if p.size()>1 else 100
        var start := Time.get_ticks_usec()
        var obj: Node3D
        if key.begins_with("small"):
            obj=spec.companion_piece(sd,0.2)
        else:
            obj=spec.build(sd,{integ=integ})
        if key.begins_with("life"):
            var bridge = load("res://scripts/astra/our_life.gd")
            bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
            bridge.grow(obj,sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        obj.set_meta("astra_frame",true)
        var pivot: Node3D = studio.seat(obj)
        camera.stage.add_child(pivot)
        camera.set_glow(pivot.get_meta("glow"))
        pivot.rotation=Vector3(float(p[3]) if p.size()>3 else 0.075,float(p[2]) if p.size()>2 else 0.09,0)
        for i in (8 if first else 3): await RenderingServer.frame_post_draw
        var path := args[0].path_join(key.replace(":","_")+".png")
        print("VIEW ",key," ",obj.get_meta("composition","companion")," ",obj.get_meta("rock_share",{}),
            " ",obj.get_meta("astra_genes",{})," ",obj.get_meta("life_spots",[]).size()," ",ms," ms")
        var error: int = camera.vp.get_texture().get_image().save_png(path)
        if error!=OK: push_error(error_string(error))
        if args.has("motion"):
            # Compare actual TIME and viewing-angle responses without
            # setting shader parameters or changing the studio lights.
            for j in 2:
                if obj.get_meta("astra_genes",{}).has("malachite_gaze"):
                    pivot.rotation.y+=0.36
                for frame in 44: await RenderingServer.frame_post_draw
                var sample := path.get_basename()+"_t"+str(j+1)+".png"
                error=camera.vp.get_texture().get_image().save_png(sample)
                if error!=OK: push_error(error_string(error))
        first=false
        pivot.free()
    quit()
