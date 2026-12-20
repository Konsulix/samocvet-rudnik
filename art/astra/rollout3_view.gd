## --resolution 390x844 --path godot -s <absolute path> -- folder species px seed,seed,...
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var species := args[1]
    var px := int(args[2])
    for value in args[3].split(","):
        var sd := int(value)
        var v = view.new(px,false)
        v.size=Vector2(px,px)
        v.still=true
        root.add_child(v)
        var spec := {astra=species,seed=sd,sid=species,integ=100,kind="crystal",gi=2,traits=[]}
        await v.show_spec(spec)
        v.studio.vp.size=Vector2i(px,px)
        for i in 5: await RenderingServer.frame_post_draw
        var path := args[0].path_join("%s_%d.png" % [species,sd])
        print("VIEW ",sd," ",v.live.get_meta("astra_genes",{})," ",v.studio.vp.size)
        var shot: Image = v.studio.vp.get_texture().get_image()
        if shot.get_width()!=px or shot.save_png(path)!=OK:
            quit(2)
            return
        v.free()
    quit()
