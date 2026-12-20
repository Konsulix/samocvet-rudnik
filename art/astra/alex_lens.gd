## Controlled macro study. Run --script <absolute path> -- 11,12
## <absolute directory> 600 [yaw list] [pitch] [zoom] [lamp levels].
## Each group of poses uses one specimen and one set of materials.
extends "studio.gd"

const Alex := preload("res://scripts/astra/alexandrite.gd")

func _stage() -> void:
    stage = SubViewport.new()
    stage.own_world_3d = true
    stage.size = Vector2i.ONE*resolution
    stage.msaa_3d = Viewport.MSAA_4X
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var studio := WorldEnvironment.new()
    var env := Environment.new()
    studio.environment = env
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
    stage.add_child(studio)
    lamp(Vector3(-3.2,4.9,3.8),Color(1.0,0.92,0.86),1.65)
    lamp(Vector3(4.0,1.2,2.5),Color(0.71,0.83,1.0),0.82)
    lamp(Vector3(2.0,3.0,-4.1),Color(0.96,0.82,1.0),2.0)
    spin = Node3D.new()
    stage.add_child(spin)
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.fov = 22.0

func go() -> void:
    resolution = int(options[2])
    var angles := (options[3] if options.size()>3 else "0").split(",")
    var tilt := deg_to_rad(float(options[4]) if options.size()>4 else 12.0)
    var zoom := float(options[5]) if options.size()>5 else 1.0
    var levels := (options[6] if options.size()>6 else "0,1").split(",")
    _stage()
    var lights := stage.find_children("*","Light3D",true,false)
    var env := (stage.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment).environment
    var cold := [Color(1.0,0.92,0.86),Color(0.71,0.83,1.0),Color(0.96,0.82,1.0)]
    var warm := [Color("ffbf7e"),Color("ffd4ac"),Color("ffa657")]
    for sd in options[0].split(","):
        var root_3d := Alex.build(int(sd))
        spin.add_child(root_3d)
        var box := AABB()
        for part in root_3d.get_children():
            if part is MeshInstance3D:
                var piece: AABB = part.get_aabb()
                box = box.merge(piece) if box.has_volume() else piece
        root_3d.position = -box.get_center()
        var distance := box.get_longest_axis_size()*2.96/zoom
        if options.has("heart"):
            var mat := root_3d.get_meta("alex_glass") as ShaderMaterial
            var point: Vector4 = mat.get_shader_parameter("centres")[0]
            root_3d.position = -Vector3(point.x,point.y,point.z)
            distance = point.w*4.86/zoom
        if options.has("stone"):
            var base := root_3d.get_node("Wallrock") as MeshInstance3D
            root_3d.position = -base.get_aabb().get_center()
        camera.look_at_from_position(Vector3(0,sin(tilt),cos(tilt))*distance,Vector3.ZERO)
        print("LENS ",sd," ",root_3d.get_meta("composition")," ",root_3d.get_meta("rock_share").kind,
            " ",root_3d.get_meta("matrix")," ",root_3d.get_meta("astra_genes"))
        for level in levels:
            var k := float(level)
            Alex.set_lamp(root_3d,k)
            for i in lights.size():
                lights[i].light_color = cold[i].lerp(warm[i],k)
            env.ambient_light_color = Color("c2cef3").lerp(Color("ffbe8e"),k)
            set_backdrop(root_3d.get_meta("glow").lerp(Color("713830"),k),distance)
            for angle in angles:
                spin.rotation.y = deg_to_rad(float(angle))
                for i in 3:
                    await RenderingServer.frame_post_draw
                var image := stage.get_texture().get_image()
                var file := options[1].path_join(sd+"_"+angle+"_"+level+".png")
                if image.save_png(file)!=OK:
                    quit(2)
                    return
        root_3d.free()
    quit()
