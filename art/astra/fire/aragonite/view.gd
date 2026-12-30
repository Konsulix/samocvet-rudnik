## Inspect a batch in the game's own studio, in one small window.
## Arguments: destination, pixels, seed[:yaw[:pitch[:zoom[:seconds[:ref]]]]],...
## For :ref, place the earlier glass shader with ray routines inlined
## in work/reference.txt. The rotation and shader clock both stay fixed.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    create_timer(90.0).timeout.connect(func(): quit(2))
    var args := OS.get_cmdline_user_args()
    var gen := load("res://scripts/astra/aragonite.gd") as GDScript
    if not gen or not gen.can_instantiate():
        quit(2)
        return
    var studio = load("res://scripts/specimen/spec_studio.gd").make(int(args[1]),Viewport.MSAA_4X,false)
    root.add_child(studio.vp)
    DirAccess.make_dir_recursive_absolute(args[0])
    var first := true
    for key in args[2].split(",",false):
        var fields := key.split(":")
        var start := Time.get_ticks_usec()
        var stone: Node3D
        if key.begins_with("b"):
            var bed = load("res://scripts/astra/aragonite_bed.gd")
            if not bed or not bed.can_instantiate():
                quit(2)
                return
            var sd := int(fields[0].trim_prefix("b"))
            var host = bed.new(sd,Basis(Vector3.RIGHT,0.12),Vector3(1.0,0.65,0.73))
            stone=Node3D.new()
            stone.set_meta("glow",Color("829bad"))
            host.finish(stone)
        else:
            var sample := fields[0].split("@")
            var condition := int(sample[1]) if sample.size()>1 else 100
            stone=gen.build(int(sample[0]),{integ=condition})

        var ms := (Time.get_ticks_usec()-start)*0.001
        if not is_instance_valid(stone):
            quit(2)
            return
        # Reproduce selected instants in a private shader copy for studies.
        var compare: Array[Shader] = []
        if fields.size()>4:
            stone.process_mode=Node.PROCESS_MODE_DISABLED
            if stone.has_method("satellite"): stone.call("_process",float(fields[4]))
            for part in stone.get_children():
                if not part is MeshInstance3D: continue
                var mat := part.get_active_material(0) as ShaderMaterial
                var code := mat.shader.code
                var common := "res://shaders/astra/aragonite_glass.gdshaderinc"
                if code.contains(common):
                    code=code.replace('#include "'+common+'"',FileAccess.get_file_as_string(common))
                if code.contains("TIME"):
                    var test := Shader.new()
                    if fields.size()>5 and fields[5]=="ref" and mat.shader.resource_path.ends_with("/aragonite.gdshader"):
                        compare.append(test)
                    code=code.replace("TIME","sample_clock")
                    test.code=code.insert(code.find("uniform "),"uniform float sample_clock;\n")
                    mat.shader=test
                    mat.set_shader_parameter("sample_clock",float(fields[4]))
        stone.set_meta("astra_frame",true)
        var pivot: Node3D = studio.seat(stone)
        studio.stage.add_child(pivot)
        if fields.size()>4: stone.set_process(false)
        studio.set_glow(pivot.get_meta("glow"))
        var yaw := deg_to_rad(float(fields[1])) if fields.size()>1 else 0.06
        var pitch := deg_to_rad(float(fields[2])) if fields.size()>2 else 0.12
        pivot.rotation = Vector3(pitch,yaw,0)
        studio.cam.fov = 28.0/(float(fields[3]) if fields.size()>3 else 1.0)
        for i in (8 if first else 4): await RenderingServer.frame_post_draw
        var path := args[0].path_join(key.replace(":","_")+".png")
        var current: Image = studio.vp.get_texture().get_image()
        var err: int = current.save_png(path)
        if not compare.is_empty():
            # Keep mesh RIDs, draw order, lights and the clock unchanged.
            var old := FileAccess.get_file_as_string(args[0].get_base_dir().path_join("reference.txt"))
            old=old.replace("TIME","sample_clock")
            for test in compare:
                test.code=old.insert(old.find("uniform "),"uniform float sample_clock;\n")
            for i in 6: await RenderingServer.frame_post_draw
            var reference: Image = studio.vp.get_texture().get_image()
            print("PAIR ",key," ",compare.size()," materials equal ",reference.get_data()==current.get_data())
            if reference.save_png(path.trim_suffix(".png")+"_original.png")!=OK: err=FAILED
        print("VIEW ",key," ",stone.get_meta("composition","")," ",stone.get_meta("rock_mineral","free"),
            " ",stone.get_meta("astra_genes",{})," ",snappedf(ms,0.1)," ms ",error_string(err),
            " ",stone.get_meta("mass",{}).get("units",0))
        if err:
            quit(2)
            return
        first = false
        pivot.free()
    quit()
