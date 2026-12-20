## Six independent takes in the same lamps and lens as the macro photos.
## --fixed-fps 30 --path godot --script <absolute path> -- 1,2,... <folder> 480 [frames]
## Encode with quartz_turn.py. No postprocessing of the specimen.
extends "studio.gd"

func pose(frame: int, frames: int) -> Basis:
    var phase := TAU*frame/frames
    return Basis(Vector3.UP,0.53*sin(phase))*Basis(Vector3.RIGHT,0.112*sin(2*phase))

# One fixed lens distance for the complete take. Bound the perspective
# projection of the actual vertices at every pose, leaving a 5% margin.
func fit(specimen: Node3D, frames: int, pitch: float) -> float:
    var unique := {}
    for child in specimen.get_children():
        if child is MeshInstance3D:
            var points: PackedVector3Array = child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            for p in points: unique[p] = true
    var source := PackedVector3Array(unique.keys())
    for i in source.size(): source[i] += specimen.position
    var scale2 := 1.0/(0.90*tan(0.5*deg_to_rad(camera.fov)))
    var distance := 0.0
    for i in frames:
        var view := Transform3D(Basis(Vector3.RIGHT,pitch)*pose(i,frames),Vector3.ZERO)
        var projected := view*source
        for p: Vector3 in projected:
            distance = maxf(distance,p.z+scale2*maxf(absf(p.x),absf(p.y)))
    return distance

func go() -> void:
    if options.size()<3:
        push_error("Specify seed list, output directory and size")
        quit(2)
        return
    resolution = int(options[2])
    var frames := int(options[3]) if options.size()>3 else 240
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
    var quartz := load("res://scripts/astra/quartz.gd") as GDScript
    for sd in options[0].split(","):
        var specimen := quartz.call("build",int(sd)) as Node3D
        spin.add_child(specimen)
        var box := AABB()
        for child in specimen.get_children():
            if child is MeshInstance3D:
                var b: AABB = child.get_aabb()
                box = box.merge(b) if box.has_volume() else b
        specimen.position = -box.get_center()
        var pitch := deg_to_rad(13.0)
        var distance := fit(specimen,frames,pitch)
        camera.look_at_from_position(Vector3(0,sin(pitch),cos(pitch))*distance,Vector3.ZERO)
        set_backdrop(specimen.get_meta("glow"),distance)
        var path: String = options[1].path_join(sd+".rgb")
        var stream := FileAccess.open(path,FileAccess.WRITE)
        if not stream:
            push_error("Could not open "+path)
            quit(2)
            return
        spin.basis = Basis.IDENTITY
        for i in 5: await RenderingServer.frame_post_draw
        for i in frames:
            spin.basis = pose(i,frames)
            await RenderingServer.frame_post_draw
            var snap := stage.get_texture().get_image()
            snap.convert(Image.FORMAT_RGB8)
            stream.store_buffer(snap.get_data())
            if i==0 or i*4==frames or i*4==3*frames:
                snap.save_png(options[1].path_join(sd+"_"+str(i)+".png"))
        stream.close()
        specimen.free()
        print("TAKE ",sd," ",frames," frames")
    quit()
