## Batch capture of the actual reward card. Run at 390x844 with
## -- save=iter2_agate quiet area=0 reveal=17 astra=agate dest=<folder>
## keys=17,37,106,16,15,178,106-80,life15
extends SceneTree

var stone: Node3D
var dest: String
var keys: PackedStringArray

func _init() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("dest="):
            dest = arg.trim_prefix("dest=")
        if arg.begins_with("keys="):
            keys = arg.trim_prefix("keys=").split(",", false)
    node_added.connect(_observe)
    _run.call_deferred()

func _observe(node: Node) -> void:
    if node is Node3D and node.name == "Svalbard Agate" and node.has_meta("astra_genes"):
        stone = node

func _run() -> void:
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced = true
    bridge.kinds = []
    change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
    var path: String = get_script().resource_path.get_base_dir().path_join("agate_reveal.gd")
    var adapter := load(path) as GDScript
    for i in keys.size():
        var key := keys[i]
        var args := key.trim_prefix("life").split("-")
        if i:
            adapter.call("close")
            await create_timer(0.75).timeout
            stone = null
            adapter.call("open", int(args[0]), int(args[1]) if args.size() > 1 else 100, key.begins_with("life"))
        var start := Time.get_ticks_msec()
        while not is_instance_valid(stone):
            if Time.get_ticks_msec() - start > 45000:
                push_error("No game card for " + key)
                quit(2)
                return
            await process_frame
        # On a cold shader cache the loading cover can still be on top.
        await create_timer(3.0 if i else 12.0).timeout
        for attempt in 100:
            await RenderingServer.frame_post_draw
            var frame := root.get_texture().get_image()
            var lit := 0
            for y in range(139, 211, 2):
                for x in range(45, 237, 2):
                    if frame.get_pixel(x,y).r > 0.72:
                        lit += 1
            if lit > 110:
                break
            if attempt == 99:
                push_error("Title still hidden on " + key)
                quit(2)
                return
            await create_timer(0.7).timeout
        await create_timer(2.5).timeout
        var expected: Dictionary = load("res://scripts/astra/agate.gd").genes(int(args[0]))
        print("CARD ", key, " ", stone.get_meta("astra_genes"), " ", stone.get_meta("mass",{}))
        var badges: Dictionary = stone.get_meta("astra_genes").duplicate()
        for k in badges.keys():
            if k.begins_with("life_"):
                badges.erase(k)
        if badges != expected:
            push_error("Wrong seed or badges on " + key)
            quit(2)
            return
        if stone.has_meta("sprout"):
            for down: bool in [true, false]:
                var tap := InputEventMouseButton.new()
                tap.button_index = MOUSE_BUTTON_LEFT
                tap.pressed = down
                tap.position = Vector2(193, 361)
                tap.global_position = tap.position
                root.push_input(tap, true)
            await create_timer(7.7).timeout
        if key.begins_with("life"):
            _land()
        # Match the viewing angle across conditions. Rotate about the
        # specimen's centre, keeping the studio's own framing and lights.
        var bounds := AABB()
        for item in stone.get_children():
            if item is MeshInstance3D and (item.has_meta("base") or item.has_meta("crystal")):
                var box: AABB = item.transform * item.get_aabb()
                bounds = bounds.merge(box) if bounds.has_volume() else box
        var center := bounds.get_center()
        var local := stone.global_basis.orthonormalized().transposed()
        local *= Basis(Vector3.RIGHT, 0.11) * Basis(Vector3.UP, 0.035)
        stone.transform *= Transform3D(local, center-local*center)
        for part in stone.get_children():
            if part.has_meta("sprout"):
                print("PULSE ", key, " ", part.material_override.get_shader_parameter("grow_h"))
        await process_frame
        await RenderingServer.frame_post_draw
        var shot := root.get_texture().get_image()
        var err := shot.save_png(dest.path_join(key+".png"))
        if err != OK:
            push_error(error_string(err))
            quit(2)
            return
        if stone.has_meta("sprout"):
            await create_timer(9.0).timeout
            var cooled := 0
            var buds := 0
            for part in stone.get_children():
                if part.has_meta("sprout"):
                    buds += 1
                    if part.material_override.get_shader_parameter("grow_h") < -999.0:
                        cooled += 1
            print("RETURN ", key, " ", cooled, "/", buds)
    adapter.call("close")
    await create_timer(0.7).timeout
    quit()

# Stop on an actual landing, without moving the butterfly or its perch.
func _land() -> void:
    var pilots := []
    var flyers := 0
    for pilot in stone.get_children():
        if pilot.has_method("update_pose"):
            flyers += 1
            if not pilot.sites.is_empty():
                pilot.set_process(false)
                pilots.append(pilot)
    if pilots.is_empty():
        # A flock with no safe landing makes a high pass instead.
        print("FLIGHT ", flyers)
        return
    for frame in 3600:
        var settled := 0
        for pilot in pilots:
            pilot.update_pose(1.0/60)
            if pilot.fly.state == pilot.fly.SIT:
                settled += 1
        if settled >= mini(2, pilots.size()) or (settled and frame > 900):
            print("LAND ", settled, " of ", pilots.size(), " at frame ", frame)
            return
    print("FLIGHT ", pilots.size())
