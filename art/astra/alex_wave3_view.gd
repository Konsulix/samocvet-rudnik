## --path godot -s <absolute path> -- folder pixels seed,seed,... [life]
extends SceneTree

const Alex := preload("res://scripts/astra/alexandrite.gd")
var specimen: Node3D

func _init() -> void:
    node_added.connect(_observe)
    run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.has_meta("alex_glass"):
        specimen=node

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var px := int(args[1])
    if "life" in args:
        var bridge = load("res://scripts/astra/our_life.gd")
        bridge.kinds = ["moss","fern","flowers","fungi","lichen","flies"]
    for token in args[2].split(","):
        var sd := int(token)
        var v = view.new(px,false)
        v.size = Vector2(px,px)
        v.still = true
        root.add_child(v)
        await v.show_spec({astra="alexandrite",astra_seed=sd,seed=sd,sid="alexandrite",
            kind="crystal",gi=2,traits=[],integ=100})
        v.studio.vp.size = Vector2i(px,px)
        print("VIEW ",sd," ",v.live.get_meta("astra_genes"))
        var pose: Transform3D = v.live.transform
        for label in ["day","lamp"]:
            Alex.set_lamp(specimen,0.0 if label=="day" else 1.0)
            for i in 5:
                v.live.transform = pose
                await RenderingServer.frame_post_draw
            var path := args[0].path_join("%d_%s.png"%[sd,label])
            var err: int = v.studio.vp.get_texture().get_image().save_png(path)
            if err!=OK:
                quit(2)
                return
        v.free()
    quit()
