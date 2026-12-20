## --path godot --script <absolute path> -- 34,42,17_207 output.png 480
## Left: ordinary. Centre: extraordinary. Right: game mixture.
## Only the relative weight changes. The worker and art shader are untouched.
extends SceneTree

const Calcite := preload("res://scripts/astra/calcite.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds := args[0].split(",")
    var size := int(args[2])
    var output := Image.create(size*3,size*seeds.size(),false,Image.FORMAT_RGB8)
    var stage := SubViewport.new()
    stage.size = Vector2i(size,size)
    stage.own_world_3d = true
    stage.msaa_3d = Viewport.MSAA_4X
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("192333")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("b4c9ee")
    env.ambient_light_energy = 0.6
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    var camera := Camera3D.new()
    stage.add_child(camera)
    camera.environment = env
    camera.fov = 22
    var lamp := DirectionalLight3D.new()
    stage.add_child(lamp)
    lamp.light_energy = 1.53
    lamp.look_at_from_position(Vector3(-3.2,4.9,3.8),Vector3.ZERO)
    var rect := Rect2i(0,0,size,size)
    var reference := load("res://shaders/astra/calcite.gdshader") as Shader
    var study := Shader.new()
    var code := reference.code.replace("uniform float calcite_density;","uniform float calcite_density;\nuniform float study_mix;")
    if not code.contains("mix(glass,second,0.445)") or not code.contains("uniform float study_mix;"):
        quit(2)
        return
    study.code = code.replace("mix(glass,second,0.445)","mix(glass,second,study_mix)")
    for row in seeds.size():
        var specimen := Calcite.new()
        var view_id := seeds[row].split("_")
        var node := specimen._make(int(view_id[0]))
        if view_id.size()>1:
            node.rotation.y = deg_to_rad(float(view_id[1]))
        var crystal := node.get_node("Spar") as MeshInstance3D
        var mat := crystal.mesh.surface_get_material(0) as ShaderMaterial
        var override_material := ShaderMaterial.new()
        override_material.shader = study
        for property in reference.get_shader_uniform_list():
            var name_v: String = property.name
            var value: Variant = mat.get_shader_parameter(name_v)
            if value!=null:
                override_material.set_shader_parameter(name_v,value)
        var hero := specimen.seam.gems[0]
        stage.add_child(node)
        var at := hero.center
        if specimen.seam.deposit==Calcite.Seam.Deposit.OXIDE:
            at = hero.to_root(specimen.labels.focus).lerp(at,0.44)
        at = node.to_global(at)
        var distance := 4.65*hero.radius
        var view := Vector3(0,0.205,1).normalized()
        camera.look_at_from_position(at+view*distance,at)
        for column in 3:
            # The right-hand column always renders the real game material.
            if column<2:
                override_material.set_shader_parameter("study_mix",float(column))
                crystal.material_override = override_material
            else:
                crystal.material_override = null
            for i in 4:
                await RenderingServer.frame_post_draw
            var image := stage.get_texture().get_image()
            image.convert(Image.FORMAT_RGB8)
            output.blit_rect(image,rect,Vector2i(column,row)*size)
        print("CALCITE modes ",seeds[row])
        node.free()
    var error := output.save_png(args[1])
    print("CALCITE modes ",args[1]," ",error_string(error))
    quit(error)
