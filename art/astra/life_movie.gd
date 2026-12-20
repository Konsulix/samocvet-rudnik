## --path godot --fixed-fps 30 --disable-vsync -s <absolute path> -- seed,seed <folder> 800 300
extends "studio.gd"

func go() -> void:
    resolution=int(options[2])
    var frames := int(options[3])
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    var quartz = load("res://scripts/astra/quartz.gd")
    stage = SubViewport.new()
    stage.own_world_3d = true
    stage.size = Vector2i(resolution,resolution)
    stage.msaa_3d = Viewport.MSAA_4X
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var studio := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("101123")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c2cef3")
    env.ambient_light_energy = 0.53
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_horizon_color = Color("d0c8e8")
    sky_mat.ground_horizon_color = Color("939bb5")
    sky_mat.sky_top_color = Color("858daa")
    sky_mat.ground_bottom_color = Color("161522")
    sky.sky_material = sky_mat
    env.sky = sky
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    studio.environment = env
    stage.add_child(studio)
    lamp(Vector3(-3.2,4.9,3.8),Color(1.0,0.92,0.86),1.65)
    lamp(Vector3(4.0,1.2,2.5),Color(0.71,0.83,1.0),0.82)
    lamp(Vector3(2.0,3.0,-4.1),Color(0.96,0.82,1.0),2.0)
    spin = Node3D.new()
    stage.add_child(spin)
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.fov = 22
    for sd in options[0].split(","):
        var obj: Node3D = quartz.build(int(sd))
        bridge.grow(obj,int(sd))
        spin.add_child(obj)
        var pilot = obj.get_child(-1)
        pilot.set_process(false)
        var box := AABB()
        for child in obj.get_children():
            if child is MeshInstance3D:
                var b: AABB = child.get_aabb()
                box=box.merge(b) if box.has_volume() else b
        var width := box.get_longest_axis_size()
        var pitch := deg_to_rad(15.0)
        var view := maxf(width,box.size.y+width*0.215)
        var distance := view*3.13
        obj.position = -box.get_center()-Vector3.UP*width*0.048
        camera.look_at_from_position(Vector3(0,sin(pitch),cos(pitch))*distance,Vector3.ZERO)
        set_backdrop(obj.get_meta("glow"),distance)
        spin.basis=Basis.IDENTITY
        for i in 4: await RenderingServer.frame_post_draw
        var stream: FileAccess
        if frames>1:
            stream=FileAccess.open(options[1].path_join(sd+".rgb"),FileAccess.WRITE)
        else:
            for j in 87: pilot.update_pose(1.0/30.0)
        for i in frames:
            if frames>1: spin.basis=Basis(Vector3.UP,0.34*sin(TAU*i/frames))
            pilot.update_pose(1.0/30.0)
            await RenderingServer.frame_post_draw
            var snap := stage.get_texture().get_image()
            snap.convert(Image.FORMAT_RGB8)
            if frames>1: stream.store_buffer(snap.get_data())
            if i%30==0: snap.save_png(options[1].path_join(sd+"_"+str(i)+".png"))
        if stream: stream.close()
        obj.free()
        print("TAKE ",sd," ",frames)
    quit()
