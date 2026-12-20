## Game viewport, same pose for the full specimen and its detail crop.
## --resolution 390x844 --path godot -s <absolute path> -- folder px 1,2,3
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    var px := int(args[1])
    for label in args[2].split(","):
        var sd := int(label.trim_prefix("L"))
        bridge.kinds = ["moss","fern","flowers","fungi","lichen","flies"] if label.begins_with("L") else []
        var v = view.new(px,false)
        v.size = Vector2(px,px)
        v.still = true
        root.add_child(v)
        await v.show_spec({astra="amethyst2",seed=sd,sid="amethyst",kind="crystal",gi=2,traits=[]})
        v.studio.vp.size = Vector2i(px,px)
        for i in 5: await RenderingServer.frame_post_draw
        print("VIEW ",label," ",v.live.get_meta("astra_genes")," ",v.studio.vp.size)
        var path := args[0].path_join(label+".png")
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        if err!=OK:
            quit(1)
            return
        v.free()
    quit()
