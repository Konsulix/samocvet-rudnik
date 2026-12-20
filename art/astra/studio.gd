## Off-card macro lens and turntable. Run as --script <absolute path> -- name seed path [size] [yaw] [pitch] [scale] [portrait] [growth|pyrite|rock]
## Fluorite studies: "96_100,96_80,96_60,96_30" with condition study,
## or a list of seeds with hooks study [overhead]. Use roll to tilt a live stone.
## Use portrait motion with --fixed-fps 30 for a fluorite motion study.
extends SceneTree

var options := OS.get_cmdline_user_args()
var stage: SubViewport
var spin: Node3D
var camera: Camera3D
var resolution := 880
var backdrop: MeshInstance3D

func _init() -> void:
    go.call_deferred()

func lamp(at: Vector3, tint: Color, strength: float) -> void:
    var light := DirectionalLight3D.new()
    stage.add_child(light)
    light.light_color = tint
    light.light_energy = strength
    light.look_at_from_position(at, Vector3.ZERO)

func set_backdrop(color: Color, distance: float) -> void:
    if is_instance_valid(backdrop):
        backdrop.free()
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0,0.22,0.55,0.8,1.0])
    var middle := Color("17182d").lerp(color,0.29)
    gradient.colors = PackedColorArray([middle,middle.darkened(0.10),Color("18182e"),Color("0c0d1d"),Color("070811")])
    for i in gradient.get_point_count():
        gradient.set_color(i,gradient.get_color(i).srgb_to_linear())
    gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
    var radial := GradientTexture2D.new()
    radial.width = 768
    radial.height = 768
    radial.use_hdr = true
    radial.gradient = gradient
    radial.fill = GradientTexture2D.FILL_RADIAL
    radial.fill_from = Vector2(0.49,0.53)
    radial.fill_to = Vector2(0.98,0.89)
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = radial
    var plane := QuadMesh.new()
    plane.size = Vector2.ONE * (distance * 4.1 * tan(0.5 * deg_to_rad(camera.fov)))
    plane.material = mat
    backdrop = MeshInstance3D.new()
    backdrop.mesh = plane
    backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    camera.add_child(backdrop)
    backdrop.position.z = -distance * 2

func go() -> void:
    if options.size() >= 4:
        resolution = int(options[3])
    stage = SubViewport.new()
    stage.size = Vector2i(resolution, resolution)
    stage.own_world_3d = true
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
    lamp(Vector3(-3.2, 4.9, 3.8), Color(1.0, 0.92, 0.86), 1.65)
    lamp(Vector3(4.0, 1.2, 2.5), Color(0.71, 0.83, 1.0), 0.82)
    lamp(Vector3(2.0, 3.0, -4.1), Color(0.96, 0.82, 1.0), 2.0)
    spin = Node3D.new()
    stage.add_child(spin)
    camera = Camera3D.new()
    stage.add_child(camera)
    camera.fov = 22.0
    var scr := load("res://scripts/astra/%s.gd" % options[0]) as GDScript
    if not scr:
        quit(1)
        return
    var seeds := options[1].split(",")
    var yaws := (options[4] if options.size() >= 5 else "0").split(",")
    var tilt := float(options[5]) if options.size() >= 6 else 12.0
    var zoom := float(options[6]) if options.size() >= 7 else 1.0
    var path: String = options[2]
    var registration := {}
    for sd in seeds:
        var specimen: Node3D
        if options.has("condition"):
            var parts := sd.split("_")
            specimen = scr.call("build",int(parts[0]),{"integ":int(parts[1])})
        else:
            specimen = scr.call("build", int(sd))
        if not specimen:
            quit(2)
            return
        spin.add_child(specimen)
        var box := AABB()
        var empty := true
        for child in specimen.find_children("*", "MeshInstance3D", true, false):
            var mesh := child as MeshInstance3D
            if mesh.mesh:
                var b := specimen.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
                box = b if empty else box.merge(b)
                empty = false
        if options.has("condition"):
            # Keep the original framing and pivot as the stone loses mass.
            var group := sd.get_slice("_",0)
            if not registration.has(group): registration[group] = box
            box = registration[group]
        specimen.position = -box.get_center()
        if options.has("rock") and specimen.has_node("Lode"):
            # Centre the lens on the exposed wall. Measure zoom from the
            # base only, so a tall arch cannot push the texture out of view.
            var lode := specimen.get_node("Lode") as MeshInstance3D
            box = lode.transform * lode.get_aabb()
            specimen.position = -box.get_center() + Vector3(0, -0.02, -0.24) * box.size
        if options.has("growth") and specimen.has_node("Garden"):
            var crown := specimen.get_node("Garden") as MeshInstance3D
            var focus := crown.get_aabb().get_center()
            if specimen.has_node("Understory"):
                var moss := specimen.get_node("Understory") as MeshInstance3D
                focus = focus.lerp(moss.get_aabb().get_center(),0.38)
            specimen.position = -focus
        if options.has("pyrite") and specimen.get_meta("grown",{}).has("pyrite"):
            var pin: Vector3 = specimen.get_meta("grown")["pyrite"][0][0]
            specimen.position = -pin+Vector3.UP*0.045
        var dist := box.size[box.size.max_axis_index()] * 2.96 / zoom
        if options.has("phantom"):
            # Centre the lens on the ghost. Pitch zero is perpendicular to
            # the prism axis, where the old shader switched chord endpoints.
            var mat: ShaderMaterial = specimen.get_node("Points").mesh.surface_get_material(0)
            var core: Vector4 = mat.get_shader_parameter("cores")[0]
            var q: Vector4 = mat.get_shader_parameter("spins")[0]
            var axis := Quaternion(q.x,q.y,q.z,q.w).inverse()*Vector3.UP
            var h: Vector4 = mat.get_shader_parameter("traits")[0]
            specimen.position = -Vector3(core.x,core.y,core.z)-axis*h.x*core.w*0.585
            dist = 7.5*core.w/zoom
            tilt = rad_to_deg(atan2(-axis.z,axis.y))
        if options.has("coral"):
            var pin: Vector3 = specimen.get_meta("grown").coral[0][0]
            # Measure the first fan independently of the size of its host.
            var verts: PackedVector3Array = specimen.get_node("Coral").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            var root_tip := verts[0]
            var extent := pin.distance_to(root_tip)
            specimen.position = -(root_tip.lerp(pin,0.32)+Vector3.UP*extent*0.26)
            dist = 5.6*extent/zoom
        camera.look_at_from_position(Vector3(0, sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt))) * dist, Vector3.ZERO)
        if options.has("overhead"):
            camera.transform = Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3.UP*dist)
            camera.projection = Camera3D.PROJECTION_ORTHOGONAL
            camera.size = maxf(box.size.x,box.size.z)*1.12/zoom
        if options.has("portrait"):
            set_backdrop(specimen.get_meta("glow",Color("3b3261")),dist)
        if options.has("motion"):
            var folder: String = get_script().resource_path.get_base_dir()
            var movie := load(folder.path_join("fluorite_motion.gd")) as GDScript
            await movie.call("capture",self,stage,spin,camera,specimen,sd,path.replace("@",sd))
            specimen.free()
            continue
        var guide: Control
        if options.has("study"):
            var directory: String = get_script().resource_path.get_base_dir()
            var script := load(directory.path_join("fluorite_guide.gd")) as GDScript
            guide = script.new()
            stage.add_child(guide)
            guide.call("setup",camera,specimen,sd,options)
        print("STUDIO ", sd, " ", specimen.get_meta("astra_genes", {}), " ", box)
        for degrees in yaws:
            if options.has("phantom"):
                spin.rotation.x = deg_to_rad(float(degrees))
            elif options.has("roll"):
                spin.rotation.z = deg_to_rad(float(degrees))
                # Keep the same specimen alive while rolling it and
                # allowing the suspended bubble to rise in real time.
                var finish := Time.get_ticks_msec()+1200
                while Time.get_ticks_msec() < finish:
                    await RenderingServer.frame_post_draw
            else:
                spin.rotation.y = deg_to_rad(float(degrees))
            if guide: guide.queue_redraw()
            for frame in 4:
                await RenderingServer.frame_post_draw
            var pic := stage.get_texture().get_image()
            var output := path.replace("@", sd).replace("%", degrees)
            var err := pic.save_png(output)
            print("STUDIO ", output, " ", error_string(err))
        if guide: guide.free()
        specimen.free()
    quit()
