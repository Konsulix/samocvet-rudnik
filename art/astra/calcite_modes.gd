## --path godot --script <absolute path> -- 9,39 output.png 480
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
    var code := reference.code.replace("uniform float density;","uniform float density;\nuniform float weight;")
    assert(code.contains("mix(glass,second,0.445)"))
    study.code = code.replace("mix(glass,second,0.445)","mix(glass,second,weight)")
    for row in seeds.size():
        var specimen := Calcite.new()
        var node := specimen._make(int(seeds[row]))
        var crystal := node.get_node("Spar") as MeshInstance3D
        var mat := crystal.mesh.surface_get_material(0) as ShaderMaterial
        var override_material := ShaderMaterial.new()
        override_material.shader = study
        for property in reference.get_shader_uniform_list():
            var name_v: String = property.name
            var value: Variant = mat.get_shader_parameter(name_v)
            if value!=null:
                override_material.set_shader_parameter(name_v,value)
        crystal.material_override = override_material
        var hero := specimen.seam.gems[0]
        stage.add_child(node)
        var at := hero.center
        if specimen.seam.deposit==Calcite.Seam.Deposit.OXIDE:
            at = hero.to_root(specimen.labels.focus).lerp(at,0.44)
        var distance := 4.65*hero.radius
        var view := Vector3(0,0.205,1).normalized()
        camera.look_at_from_position(at+view*distance,at)
        for column in 3:
            override_material.set_shader_parameter("weight",[0.0,1.0,0.445][column])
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
