## --resolution 390x844 --path godot -s <absolute script path> -- folder px seed,seed,...
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var px := int(args[1])
    var view = load("res://scripts/specimen/spec_view.gd")
    for token in args[2].split(","):
        var sd := int(token)
        var card = view.new(px,false)
        card.size = Vector2(px,px)
        card.still = true
        root.add_child(card)
        await card.show_spec({astra="calcite",seed=sd,sid="calcite",kind="crystal",gi=2,traits=[],integ=100})
        card.studio.vp.size = Vector2i(px,px)
        for i in 5: await RenderingServer.frame_post_draw
        var path := args[0].path_join("%d.png"%sd)
        var result: int = card.studio.vp.get_texture().get_image().save_png(path)
        print("VIEW ",sd," ",card.live.get_meta("astra_genes")," ",card.studio.vp.size," ",error_string(result))
        card.free()
        if result!=OK:
            quit(result)
            return
    quit()
