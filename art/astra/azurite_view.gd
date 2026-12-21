## Inspect specimens at fixed angles in the actual game studio.
## -- <dir> <px> <seed>[:integrity[:yaw_deg[:pitch_deg[:zoom]]]],...
## Prefix a seed with c for a companion, l for life, r for a natural roll.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var px := int(args[1])
    var studio = load("res://scripts/specimen/spec_studio.gd").make(px,Viewport.MSAA_4X,false)
    var az := load("res://scripts/astra/azurite.gd") as GDScript
    if not az or not az.can_instantiate():
        quit(2)
        return
    var bridge = load("res://scripts/astra/our_life.gd")
    root.add_child(studio.vp)
    for key in args[2].split(","):
        var spec := key.split(":")
        var sd := int(spec[0].trim_prefix("c").trim_prefix("l").trim_prefix("r"))
        var integ := int(spec[1]) if spec.size()>1 else 100
        var node: Node3D
        if key.begins_with("c"):
            node = az.companion_piece(sd,0.18)
        else:
            node = az.build(sd,{"integ":integ})
            if key.begins_with("l"):
                bridge.kinds = ["moss","lichen","fern","flowers","fungi","flies"]
                bridge.grow(node,sd)
            if key.begins_with("r"): bridge.grow_rolled(node,sd)
        if not is_instance_valid(node):
            quit(2)
            return
        node.set_meta("astra_frame",true)
        var pivot: Node3D = studio.seat(node)
        studio.stage.add_child(pivot)
        studio.set_glow(pivot.get_meta("glow"))
        var yaw := deg_to_rad(float(spec[2])) if spec.size()>2 else 0.06
        var pitch := deg_to_rad(float(spec[3])) if spec.size()>3 else 0.12
        pivot.rotation = Vector3(pitch,yaw,0)
        studio.cam.fov = 28.0/(float(spec[4]) if spec.size()>4 else 1.0)
        for i in 5: await RenderingServer.frame_post_draw
        var path := args[0].path_join(key.replace(":","_")+".png")
        print("VIEW ",key," ",node.get_meta("composition","guest")," ",node.get_meta("astra_genes",{}))
        var err: int = studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        pivot.free()
    quit()
