## --path godot --resolution 390x390 -s <absolute script> -- output_dir 960 quartz-8-roll ...
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    var px := int(args[1])
    for key in args.slice(2):
        var parts := key.split("-")
        var sd := int(parts[1])
        var mode := parts[2]
        bridge.forced=mode!="roll"
        bridge.kinds=bridge.ROLL.keys() if mode in ["roll","all"] else Array(mode.split(","))
        var v = view.new(px,false)
        v.size=Vector2(390,390)
        v.still=true
        root.add_child(v)
        await v.show_spec({astra=parts[0],seed=sd,sid="quartz" if parts[0]=="smoky" else parts[0].trim_suffix("2"),
            kind="crystal",gi=2,traits=[],integ=100})
        v.studio.vp.size=Vector2i(px,px)
        v.studio.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
        v.set_process(false)
        var stone: Node3D = v.live
        for part in stone.find_children("*","MultiMeshInstance3D",true,false):
            if part.multimesh.mesh.resource_path.contains("fern_blades"):
                print("SWAY ",part.multimesh.mesh.resource_path," ",part.material_override.shader.resource_path)
                break
        stone.process_mode=Node.PROCESS_MODE_DISABLED
        var center := AABB()
        for item in stone.get_children():
            if item is MeshInstance3D and not item.has_meta("our_life") and not item.has_meta("sprout"):
                var box: AABB = item.transform*item.get_aabb()
                center=center.merge(box) if center.has_volume() else box
        var pivot := center.get_center()
        var angle := float(parts[3]) if parts.size()>3 else 8.0
        var local := stone.global_basis.orthonormalized().transposed()*Basis(Vector3.RIGHT,0.22)*Basis(Vector3.UP,deg_to_rad(angle))
        stone.transform *= Transform3D(local,pivot-local*pivot)
        for i in 6: await RenderingServer.frame_post_draw
        print("VIEW ",key," ",stone.get_meta("astra_genes")," ",v.studio.vp.size," draws ",
            v.studio.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
        var err: int = v.studio.vp.get_texture().get_image().save_png(args[0].path_join(key+".png"))
        assert(err==OK)
        v.free()
        await process_frame
    quit()
