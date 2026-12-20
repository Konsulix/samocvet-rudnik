## Game studio, still pose. Arguments after -- are directory, pixels and comma-separated seeds.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var px := int(args[1])
    var bridge = load("res://scripts/astra/our_life.gd")
    for key in args[2].split(","):
        var sd := int(key.trim_prefix("life"))
        bridge.kinds = ["moss","fern","flowers","fungi","lichen","flies"] if key.begins_with("life") else []
        var v = view.new(px,false)
        v.size = Vector2(px,px)
        v.still = true
        root.add_child(v)
        await v.show_spec({astra="smoky",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[],integ=100})
        v.studio.vp.size = Vector2i(px,px)
        for i in 5: await RenderingServer.frame_post_draw
        var path := args[0].path_join(key+".png")
        print("VIEW ",key," ",v.live.get_meta("astra_genes")," ",v.studio.vp.size)
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        v.free()
    quit()
