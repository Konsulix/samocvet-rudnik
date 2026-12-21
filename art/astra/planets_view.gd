## --path godot --resolution 256x256 -s <absolute path> -- <output dir> <species:seed[:yaw:pitch:start:span:frames:step]> ...
## Advance the actual Spin node with the stone still and the camera aimed at its inclusion.
## Append "compile" to also run the project's shader scene in this rendering session.
extends SceneTree

const Planet := preload("res://scripts/astra/common/planet.gd")

func _init() -> void:
    shoot.call_deferred()

func shoot() -> void:
    var args := OS.get_cmdline_user_args()
    var stage := SubViewport.new()
    stage.size=Vector2i(640,640)
    stage.own_world_3d=true
    stage.msaa_3d=Viewport.MSAA_4X
    stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var env := Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("151428")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c2cef3")
    env.ambient_light_energy=0.53
    env.tonemap_mode=Environment.TONE_MAPPER_ACES
    var sky := Sky.new()
    sky.sky_material=ProceduralSkyMaterial.new()
    env.sky=sky
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    stage.find_world_3d().environment=env
    for data in [[Vector3(-3.2,4.9,3.8),1.65],[Vector3(4,1.2,2.5),0.82],[Vector3(2,3,-4.1),2.0]]:
        var lamp := DirectionalLight3D.new()
        stage.add_child(lamp)
        lamp.light_energy=data[1]
        lamp.look_at_from_position(data[0],Vector3.ZERO)
    var camera := Camera3D.new()
    camera.fov=3.0
    stage.add_child(camera)
    for spec in args.slice(1):
        if spec=="compile":
            change_scene_to_file("res://tests/shader_compile.tscn")
            return
        var fields := spec.split(":")
        var generator := load("res://scripts/astra/"+fields[0]+".gd") as GDScript
        var stone: Node3D = generator.build(int(fields[1]))
        var clock: Planet.Spin
        for node in stone.get_children():
            if node is Planet.Spin: clock=node
        if not clock:
            print("NO PLANET ",spec)
            quit(2)
            return
        stage.add_child(stone)
        clock.set_process(false)
        var sphere: Vector4 = clock.material.get_shader_parameter("orbit")
        var aim := Vector3(sphere.x,sphere.y,sphere.z)
        var yaw := float(fields[2]) if fields.size()>2 else 0.0
        var pitch := float(fields[3]) if fields.size()>3 else 12.0
        var start := float(fields[4]) if fields.size()>4 else 0.0
        if fields.size()>4 and fields[4]=="peak":
            clock._process(-clock.primary.age)
            start=0.68/clock.primary.speed
        var span := float(fields[5]) if fields.size()>5 else 3.65
        var frames := int(fields[6]) if fields.size()>6 else 2
        var step := float(fields[7]) if fields.size()>7 else 2.0
        var distance := sphere.w*span/(2.0*tan(deg_to_rad(camera.fov)*0.5))
        var eye := Vector3.BACK.rotated(Vector3.LEFT,deg_to_rad(pitch)).rotated(Vector3.UP,deg_to_rad(yaw))
        camera.look_at_from_position(aim+eye*distance,aim)
        for i in frames:
            clock._process(start if i==0 else step)
            for frame in 5: await RenderingServer.frame_post_draw
            var path := args[0].path_join("%s_%s_%d.png" % [fields[0],fields[1],i])
            var err := stage.get_texture().get_image().save_png(path)
            print("PHOTO ",spec," ",stone.get_meta("astra_genes").planet," ",sphere," ",clock.angle," ",error_string(err))
        stone.free()
    quit()
