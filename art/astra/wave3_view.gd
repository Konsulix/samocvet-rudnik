## --resolution 390x844 --path godot -s <absolute path> -- folder resolution mode seed,seed,...
## Use the same game viewport for both generators. Reference accents are
## requested explicitly so we can inspect all three with no extra flora.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var px := int(args[1])
    var mode := args[2]
    var reference := mode in ["straw","needles","pompom"]
    var bridge = load("res://scripts/astra/our_life.gd")
    if mode=="life": bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    var looks = load("res://scripts/specimen/spec_looks.gd")
    var stones = load("res://scripts/core/stones.gd")
    for value in args[3].split(","):
        var sd := int(value)
        var v = view.new(px,false)
        v.size=Vector2(px,px)
        v.still=true
        root.add_child(v)
        var spec := {astra="quartz",seed=sd,sid="quartz",kind="crystal",gi=2,traits=[]}
        if reference:
            spec={seed=sd,sid="quartz",kind=stones.pick_w(looks.kinds("quartz"),Rng32.new(40*977)),gi=2,traits=[],accents=[mode]}
        await v.show_spec(spec)
        # SpecView normally caps rendering at 800. Increase just the offscreen
        # target for genuine detail crops, keeping the camera and framing.
        v.studio.vp.size=Vector2i(px,px)
        for i in 5: await RenderingServer.frame_post_draw
        var counts := []
        for m in v.live.find_children("*","MultiMeshInstance3D",true,false):
            if m.has_meta("ibuf"): counts.append(m.multimesh.instance_count)
        var path := args[0].path_join("%s_%d.png" % [mode,sd])
        print("VIEW ",sd," ",mode," ",spec.kind," ",v.live.get_meta("astra_genes",{})," ",v.studio.vp.size," ",counts)
        assert(v.studio.vp.size==Vector2i(px,px))
        var err: int = v.studio.vp.get_texture().get_image().save_png(path)
        assert(err==OK)
        v.free()
    quit()
