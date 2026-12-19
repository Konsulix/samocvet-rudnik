## Vulkan diagnostic. Keep the real shader paths and materials, replace the
## final output on temporary shader copies with a binary non-finite mask.
## --path godot --resolution 320x300 --script <abs path> -- 1 48
extends SceneTree

const Quartz := preload("res://scripts/astra/quartz.gd")
const SIZE := 448
const TURNS := [Vector2(0,12),Vector2(-37,24),Vector2(86,5),Vector2(168,-17)]
var cache := {}
var stage: SubViewport
var camera: Camera3D
var views := 0
var bad := 0

func _init() -> void:
    run.call_deferred()

func instrument(node: MeshInstance3D) -> void:
    var mat := node.mesh.surface_get_material(0) as ShaderMaterial
    var path := mat.shader.resource_path
    if not cache.has(path):
        var suffix := """
    bool invalid = any(isnan(ALBEDO)) || any(isinf(ALBEDO));
"""
        if node.name==&"Points": suffix += "    invalid = invalid || isnan(ALPHA) || isinf(ALPHA); ALPHA = 1.0;\n"
        if node.name in [&"Stilbite",&"Lode"]:
            suffix += "    invalid = invalid || any(isnan(NORMAL)) || any(isinf(NORMAL)); EMISSION = vec3(0);\n"
        suffix += "    ALBEDO = invalid ? vec3(1,0,0) : vec3(0);\n}"
        var program := mat.shader.code
        if not "unshaded" in program:
            program = program.replace("render_mode ","render_mode unshaded, ")
        var copy := Shader.new()
        copy.code = program.left(program.rfind("}"))+suffix
        cache[path] = copy
    var params := {}
    for prop in mat.shader.get_shader_uniform_list():
        params[prop.name] = mat.get_shader_parameter(prop.name)
    mat.shader = cache[path]
    for key in params: mat.set_shader_parameter(key,params[key])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var start := int(args[0]) if args.size() else 1
    var end := int(args[1]) if args.size()>1 else 48
    stage = SubViewport.new()
    stage.own_world_3d = true
    stage.size = Vector2i(SIZE,SIZE)
    stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(stage)
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_COLOR
    world.environment.background_color = Color.BLACK
    stage.add_child(world)
    camera = Camera3D.new()
    camera.fov = 22.0
    stage.add_child(camera)
    var pivot := Node3D.new()
    stage.add_child(pivot)
    for sd in range(start,end+1):
        var sample := Quartz.build(sd)
        var box := AABB()
        for part in sample.get_children():
            if not part is MeshInstance3D: continue
            var bounds: AABB = part.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
            instrument(part)
        pivot.add_child(sample)
        sample.position = -box.get_center()
        var distance := box.get_longest_axis_size()*3.04
        for pose in TURNS:
            pivot.rotation.y = deg_to_rad(pose.x)
            var angle := deg_to_rad(pose.y)
            camera.look_at_from_position(Vector3(0,sin(angle),cos(angle))*distance,Vector3.ZERO)
            for i in 3: await RenderingServer.frame_post_draw
            var frame := stage.get_texture().get_image()
            frame.convert(Image.FORMAT_RGB8)
            var bytes := frame.get_data()
            var count := bytes.size()-bytes.count(0)
            if count>0:
                if bad<12: print("INVALID ",sd," ",pose," ",count)
                bad += 1
            views += 1
        sample.free()
    print("FINITE ",views," views, ",bad," invalid frames, ",cache.size()," materials")
    quit(1 if bad>0 else 0)
