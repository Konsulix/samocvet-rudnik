## --path godot --fixed-fps 30 --disable-vsync -s <absolute script> -- output_dir astra8 game8 trilobite14 [movie]
extends SceneTree

const DT := 1.0 / 30.0
const PX := 640

func _init() -> void:
    run.call_deferred()

func gesture(v, frame: int) -> void:
    if frame in [9, 48]:
        var touch := InputEventScreenTouch.new()
        touch.position = Vector2(180, 180)
        touch.pressed = frame == 9
        v._gui_input(touch)
    if frame in range(10, 18) or frame in range(38, 48):
        var drag := InputEventScreenDrag.new()
        drag.relative = Vector2(8, 2) if frame < 20 else Vector2(-9, -1.5)
        v._gui_input(drag)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced = true
    bridge.kinds = ["fern", "flowers", "fungi"]
    if args.has("ground"): bridge.kinds = ["fern", "flowers", "fungi", "moss", "lichen"]
    for tag in args:
        if not tag.begins_with("astra") and not tag.begins_with("game") and not tag.begins_with("ammonite") and not tag.begins_with("trilobite"): continue
        var sd := tag.to_int()
        var spec := {seed=sd, sid="quartz", kind="crystal", gi=2, traits=[]}
        if tag.begins_with("astra"):
            spec.astra = "quartz"
        elif tag.begins_with("game"):
            spec.merge({accents=["fronds", "flowers", "mushrooms"], flora=1, shroom=1})
            spec.kind = "druse"
        else:
            spec.sid = tag.trim_suffix(str(sd))
        var views := []
        for j in 2:
            var v = view.new(PX, false)
            v.size = Vector2(390, 390)
            root.add_child(v)
            v.set_process(false)
            await v.show_spec(spec.duplicate(true))
            # Keep the independent bubbles and animals on the same frame
            # while the second card builds. Shader TIME stays live.
            if args.has("movie"): v.live.process_mode = Node.PROCESS_MODE_DISABLED
            v.studio.vp.size = Vector2i(PX, PX)
            v.studio.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
            views.append(v)
            if j == 0: v._life_sway = null
        var test = views[1]
        print("STONE ", tag, " ", test.live.get_meta("grown", {}).keys())
        if not test._life_sway:
            push_error("No flexible materials on " + tag)
            quit(2)
            return
        var mats: Array = test._life_sway._materials
        for mat in mats: print("BATCH ", mat.shader.resource_path, " ", mat.get_shader_parameter("sway"))
        for n in test.live.find_children("*", "MultiMeshInstance3D", true, false):
            var group: String = n.get_meta("gene", "")
            if group in ["mushrooms", "lichen"]: assert(n.material_override not in mats)
            if n.multimesh.instance_count == 0: continue
            var pack: String = n.multimesh.mesh.resource_path.get_file()
            if pack.begins_with("fern_") or group == "flowers": assert(n.material_override in mats)
            if pack.begins_with("moss_"): assert(n.material_override not in mats)
        if args.has("movie"):
            for v in views: v.live.process_mode = Node.PROCESS_MODE_INHERIT
        for j in 5: await RenderingServer.frame_post_draw
        var stream: FileAccess
        if args.has("movie"):
            stream = FileAccess.open(args[0].path_join(tag + ".rgb"), FileAccess.WRITE)
        for i in 132:
            for v in views:
                gesture(v, i)
                v._process(DT)
                v.studio.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
            await RenderingServer.frame_post_draw
            assert(views[0].live.transform.is_equal_approx(test.live.transform))
            if i in [8, 13, 17, 22, 37, 43, 48, 57, 72, 100, 131]:
                print("TURN ", tag, " ", i, " ", test.spin_v, " ", mats[0].get_shader_parameter("hand_turn"), " fish ", mats[0].get_shader_parameter("push0"))
                assert(test._life_sway._moving == (i > 8 and i < 131))
            if stream or i in [8, 13, 22, 43, 57, 131]:
                for j in 2:
                    var snap: Image = views[j].studio.vp.get_texture().get_image()
                    snap.convert(Image.FORMAT_RGB8)
                    assert(snap.get_size() == Vector2i(PX, PX))
                    if stream: stream.store_buffer(snap.get_data())
                    if i in [8, 13, 22, 43, 57, 131]:
                        assert(snap.save_png(args[0].path_join("%s_%d_%d.png" % [tag, i, j])) == OK)
        if stream: stream.close()
        for v in views: v.free()
        await process_frame
    quit()
