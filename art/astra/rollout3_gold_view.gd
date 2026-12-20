## Game studio, still pose. Pass the destination folder and a list of seeds.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    for arg in args.slice(1):
        var sd := int(arg)
        var v = view.new(800,false)
        v.size=Vector2(800,800)
        v.still=true
        root.add_child(v)
        await v.show_spec({astra="gold",seed=sd,sid="gold",kind="crystal",gi=2,traits=[]})
        v.studio.vp.size=Vector2i(1280,1280)
        for i in 5: await RenderingServer.frame_post_draw
        print("VIEW ",sd," ",v.live.get_meta("astra_genes"))
        var path := args[0].path_join("%d.png"%sd)
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        v.free()
    quit()
