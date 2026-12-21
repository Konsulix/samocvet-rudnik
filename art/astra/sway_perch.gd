## --path godot --fixed-fps 30 --disable-vsync -s <absolute script> -- output_dir 15 16 20
extends SceneTree

const DT := 1.0 / 30.0

func _init() -> void:
    run.call_deferred()

# Independently find the occupied scan vertex in the uploaded MultiMesh.
func contact(pilot, point: Vector3) -> Array:
    var best := INF
    var result := []
    for n in pilot.get_parent().get_children():
        if n.get_meta("gene", "") != "flowers": continue
        var mm: MultiMesh = n.multimesh
        var vs: PackedVector3Array = mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for j in mm.instance_count:
            var xf: Transform3D = n.transform * mm.get_instance_transform(j)
            for vertex in vs:
                var dist := (xf * vertex).distance_to(point)
                if dist < best:
                    best = dist
                    result = [xf, vertex, n.material_override, mm.get_instance_color(j).a]
    print("SCAN gap ", best)
    assert(best < 0.00005)
    return result

func shifted(pilot, scan: Array) -> Vector3:
    var xf: Transform3D = scan[0]
    var v: Vector3 = scan[1]
    var mat: ShaderMaterial = scan[2]
    var turn: Vector4 = mat.get_shader_parameter("hand_turn") if pilot._turn != Vector4.ZERO else Vector4.ZERO
    var world: Transform3D = pilot.global_transform * xf
    var r := world * v - Vector3.UP * turn.w
    var b := world.basis
    var lag := r.cross(Vector3(turn.x, turn.y, turn.z)) / sqrt(0.36 + r.length_squared())
    var local := b.transposed() * lag / b.y.length()
    local.y = 0.0
    var flex := smoothstep(0.10, 1.0, v.y) * (0.16 + float(mat.get_shader_parameter("sway")))
    var t: float = mat.get_shader_parameter("perch_time")
    var ph: float = scan[3] * 40.0
    var ambient := Vector3(sin(t * 1.15 + ph) + 0.4 * sin(t * 2.7 + ph * 1.7), 0, cos(t * 0.9 + ph * 1.3) * 0.7)
    return xf * (v + local * flex + ambient * v.y * v.y * float(mat.get_shader_parameter("sway")))

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var view = load("res://scripts/specimen/spec_view.gd")
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced = true
    bridge.kinds = ["fern", "flowers", "fungi", "flies"]
    for tag in args.slice(1):
        if not tag.is_valid_int(): continue
        var v = view.new(800, false)
        v.size = Vector2(390, 390)
        root.add_child(v)
        v.set_process(false)
        await v.show_spec({seed=int(tag), sid="quartz", kind="crystal", gi=2, traits=[], astra="quartz"})
        v.studio.vp.size = Vector2i(800, 800)
        var pilot = v.live.find_children("*", "Node3D", true, false).filter(func(n): return n.has_method("sway_perch"))[0]
        pilot.set_process(false)
        var fly = pilot.fly
        for j in 3000:
            pilot.update_pose(DT)
            if fly.state == fly.SIT and fly.spot[2] == "flowers": break
        assert(fly.state == fly.SIT and fly.spot[2] == "flowers")
        var point: Vector3 = fly.spot[0]
        var scan := contact(pilot, point)
        v.hold = true
        v.spin_v = 0.0
        v.live.rotation.y = atan2(-point.x, point.z)
        var cam: Camera3D = v.studio.cam
        cam.look_at(pilot.global_transform * (point + Vector3.UP * pilot.wings * 0.25))
        v.live.rotation.y -= 0.25
        v._process(DT)
        cam.fov = 13.0
        for j in 4:
            v.studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
            await RenderingServer.frame_post_draw
        var max_gap := 0.0
        var travel := 0.0
        var launch := -1
        var strip := Image.create_empty(1456, 480, false, Image.FORMAT_RGB8)
        strip.fill(Color("101923"))
        for i in 46:
            if i in [0, 27]:
                var touch := InputEventScreenTouch.new()
                touch.position = Vector2(195, 195)
                touch.pressed = i == 0
                v._gui_input(touch)
            if (i >= 3 and i <= 10) or (i >= 22 and i < 27):
                var drag := InputEventScreenDrag.new()
                drag.relative.x = 6.5 if i <= 10 else -16.0
                v._gui_input(drag)
            v._process(DT)
            pilot.update_pose(DT)
            if i < 22: assert(fly.state == fly.SIT)
            if fly.state == fly.SIT:
                var foot: Vector3 = fly.position - Vector3.UP * pilot.wings * pilot.FEET[fly.kind]
                max_gap = maxf(max_gap, foot.distance_to(shifted(pilot, scan)))
                travel = maxf(travel, foot.distance_to(point))
            if fly.state == fly.OFF and launch < 0: launch = i
            v.studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
            await RenderingServer.frame_post_draw
            var panel := [2, 6, 24].find(i)
            if panel >= 0:
                var snap: Image = v.studio.vp.get_texture().get_image()
                snap.convert(Image.FORMAT_RGB8)
                strip.blit_rect(snap, Rect2(125, 200, 480, 480), Vector2i(panel * 488, 0))
        print("PERCH ", tag, " ", fly.kind, " gap ", max_gap, " travel ", travel, " launch ", launch, " state ", fly.state)
        assert(travel > 0.001 and max_gap < 0.00005 and launch in range(22, 27))
        assert(fly.state == fly.FLY)
        assert(strip.save_png(args[0].path_join("perch_%s.png" % tag)) == OK)
        v.free()
        await process_frame
    quit()
