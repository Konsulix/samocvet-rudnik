## One game studio for a whole proof sheet. Use an absolute directory,
## a square resolution, a comma-separated seed list and optional yaw angles.
extends SceneTree

const Copper := preload("res://scripts/astra/nativecu.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var px := int(args[1])
    var studio = load("res://scripts/specimen/spec_studio.gd").make(px)
    root.add_child(studio.vp)
    var life = load("res://scripts/astra/our_life.gd")
    var angles := (args[3] if args.size()>3 else "0").split(",")
    for key in args[2].split(","):
        var parts := key.trim_prefix("life").trim_prefix("guest").split("_")
        var sd := int(parts[0])
        var integ := int(parts[1]) if parts.size()>1 else 100
        var live := key.begins_with("life")
        life.forced=true
        life.kinds=["moss","fern","flowers","fungi","lichen","flies"] if live else []
        var start := Time.get_ticks_usec()
        var obj := Copper.companion_piece(sd,1.0) if key.begins_with("guest") else Copper.build(sd,{integ=integ})
        var built := Time.get_ticks_usec()
        obj.set_meta("astra_frame",true)
        if live: life.grow(obj,sd)
        var stone: Node3D = studio.seat(obj)
        studio.stage.add_child(stone)
        studio.set_glow(stone.get_meta("glow"))
        print("VIEW ",key," ",(built-start)*0.001," ms ",obj.get_meta("composition","guest")," ",obj.get_meta("astra_genes",{}))
        for yaw in angles:
            stone.rotation=Vector3(0.13,deg_to_rad(float(yaw)),0)
            if args.size()>4: stone.scale=Vector3.ONE*float(args[4])
            for i in 4: await RenderingServer.frame_post_draw
            var output := key if angles.size()==1 else key+"_"+yaw
            var path := args[0].path_join(output+".png")
            var err: int = studio.vp.get_texture().get_image().save_png(path)
            assert(err==OK)
        stone.free()
    studio.vp.free()
    quit()
